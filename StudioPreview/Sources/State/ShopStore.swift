import Combine
import Foundation

/// Owns the Model Shop: the installed library, transfers, the Hugging Face
/// token and the bridge from a downloaded model to the chat route.
final class ShopStore: ObservableObject {
    static let shared = ShopStore()
    static let tokenAccount = "huggingface-token"

    @Published private(set) var installed: [InstalledModel] = []
    @Published var downloads: [ShopDownload] = []
    @Published var notice: ShopNotice?
    @Published var tokenPresent = false
    @Published private(set) var preparingProductID: String?

    let root: URL
    var transfer: ShopTransfer?
    var ollamaPull: OllamaPull?
    var activeDownloadID: UUID?
    var servers = ShopServers()
    let fileManager = FileManager.default

    init(root: URL = ShopPaths.modelsRoot) {
        self.root = root
        tokenPresent = Keychain.read(Self.tokenAccount) != nil
        loadInstalled()
    }

    // MARK: - Library queries

    var installedFile: URL { root.appendingPathComponent("installed.json") }

    func installedID(repo: String, engine: ShopEngine, label: String) -> String {
        "\(repo)::\(engine.rawValue)::\(label)"
    }

    func installedModel(for product: ShopProduct) -> InstalledModel? {
        installed.first { $0.repo == product.repo }
    }

    func isInstalled(_ product: ShopProduct) -> Bool {
        installedModel(for: product) != nil
    }

    func activeDownload(for product: ShopProduct) -> ShopDownload? {
        downloads.first { $0.productID == product.id && $0.state.isActive }
    }

    func isPreparing(_ product: ShopProduct) -> Bool {
        preparingProductID == product.repo
    }

    /// Installed models plus Ollama tags that were already on this Mac, so the
    /// library is the one place to pick a model.
    func library(ollamaModels: [OllamaModel]) -> [InstalledModel] {
        let extras = ollamaModels.filter { model in
            !installed.contains { $0.engine == .ollama && $0.ollamaTag == model.name }
        }.map { model in
            InstalledModel(
                id: "ollama-existing::\(model.name)", name: model.name, repo: "", engine: .ollama,
                variantLabel: "Ollama tag", path: "", bytes: model.size, ollamaTag: model.name,
                installedAt: .distantPast, owned: false
            )
        }
        return installed + extras
    }

    // MARK: - Starting a download

    /// One click on a card's Get button: read the file list, choose the default
    /// variant for this Mac, and start the transfer.
    func quickGet(_ product: ShopProduct, harness: HarnessStore, store: PreviewStore) {
        guard !product.gated else {
            notice = .error(
                "\(product.name) is gated",
                "Request access on Hugging Face first, then add a read token in the shop header."
            )
            return
        }
        if isInstalled(product) {
            notice = .info("\(product.name) is already installed", "Press Use in your library, or open the card to add another engine.")
            return
        }
        guard activeDownloadID == nil, preparingProductID == nil else {
            notice = .info("One download at a time", "Let the current download finish, or cancel it, before starting another.")
            return
        }
        preparingProductID = product.repo
        HuggingFaceClient.fetchModel(repo: product.repo, token: token()) { [weak self] result in
            guard let self else { return }
            self.preparingProductID = nil
            switch result {
            case .failure(let error):
                self.notice = .error("Could not read \(product.name)", error.localizedDescription)
            case .success(let detail):
                let variants = HuggingFaceCodec.variants(product: product, files: detail.files)
                guard let pick = HuggingFaceCodec.defaultVariant(
                    variants, ollamaReachable: self.ollamaReachable(harness)
                ) else {
                    self.notice = .error(
                        "Nothing to download for \(product.name)",
                        "This repository has no GGUF file, no safetensors snapshot and no Ollama tag. Open the model card to see its files."
                    )
                    return
                }
                self.begin(product: product, variant: pick, harness: harness, store: store)
            }
        }
    }

    func begin(product: ShopProduct, variant: ShopVariant, harness: HarnessStore, store: PreviewStore) {
        guard !product.gated else {
            notice = .error("\(product.name) is gated", "Request access on Hugging Face first.")
            return
        }
        guard preparingProductID == nil, activeDownloadID == nil else {
            notice = .info("One download at a time", "Let the current download finish, or cancel it, before starting another.")
            return
        }
        let key = installedID(repo: product.repo, engine: variant.engine, label: variant.label)
        if installed.contains(where: { $0.id == key }) {
            notice = .info("Already installed", "\(product.name) · \(variant.label) is already in your library.")
            return
        }
        if variant.engine == .ollama, let tag = variant.ollamaTag {
            startOllamaPull(product: product, tag: tag, variant: variant, harness: harness, store: store)
            return
        }
        let required = variant.bytes
        let available = ShopPaths.availableBytes(at: root)
        guard ShopPaths.fits(required: required, available: available) else {
            notice = .error(
                "Not enough disk space for \(product.name)",
                "\(variant.label) needs \(bytes(required)); this disk has \(bytes(available)) free. Free some space, then press Get again."
            )
            return
        }
        let destination = ShopPaths.folder(for: product.repo, root: root)
        do {
            try fileManager.createDirectory(at: destination, withIntermediateDirectories: true)
        } catch {
            notice = .error("Could not create the model folder", error.localizedDescription)
            return
        }
        let id = UUID()
        let download = ShopDownload(
            id: id, productID: product.id, name: product.name, repo: product.repo,
            engine: variant.engine, variant: variant, state: .running,
            received: 0, total: required, fraction: 0, speed: 0,
            status: "Starting download…", message: nil, startedAt: Date()
        )
        downloads.insert(download, at: 0)
        activeDownloadID = id
        store.log("shop · downloading \(product.repo) · \(variant.label)")
        let transfer = ShopTransfer(
            root: root, repo: product.repo, files: variant.files, token: token(),
            onProgress: { [weak self] received, total, speed in
                self?.updateProgress(id: id, received: received, total: total, speed: speed)
            },
            onStatus: { [weak self] text in self?.updateStatus(id: id, text) },
            onFinish: { [weak self] outcome in
                self?.finishTransfer(id: id, product: product, variant: variant, outcome: outcome, harness: harness, store: store)
            }
        )
        self.transfer = transfer
        transfer.start()
    }

    private func startOllamaPull(product: ShopProduct, tag: String, variant: ShopVariant, harness: HarnessStore, store: PreviewStore) {
        guard let executable = ShopServers.findExecutable("ollama") else {
            notice = .error(
                "Ollama is not installed",
                "Install Ollama from ollama.com/download (or brew install ollama), then press Get again. Or open the card and choose the MLX or GGUF option."
            )
            return
        }
        let id = UUID()
        let download = ShopDownload(
            id: id, productID: product.id, name: product.name, repo: product.repo,
            engine: .ollama, variant: variant, state: .installing,
            received: 0, total: 0, fraction: nil, speed: 0,
            status: "Pulling \(tag) with Ollama…", message: nil, startedAt: Date()
        )
        downloads.insert(download, at: 0)
        activeDownloadID = id
        store.log("shop · ollama pull \(tag)")
        let pull = OllamaPull(
            executable: executable, tag: tag,
            onProgress: { [weak self] fraction, label in
                guard let self, let index = self.downloads.firstIndex(where: { $0.id == id }) else { return }
                self.downloads[index].fraction = fraction
                self.downloads[index].status = label
            },
            onFinish: { [weak self] outcome in
                guard let self else { return }
                if outcome.success {
                    self.markDone(id: id, product: product, variant: variant, path: "", bytes: 0)
                } else if outcome.cancelled {
                    self.markCancelled(id: id)
                } else {
                    self.updateFailure(id: id, message: outcome.message ?? "Ollama could not pull \(tag).")
                }
                self.activeDownloadID = nil
                self.ollamaPull = nil
                harness.refreshOllama()
            }
        )
        self.ollamaPull = pull
        do {
            try pull.start()
        } catch {
            ollamaPull = nil
            activeDownloadID = nil
            updateFailure(id: id, message: "Could not start Ollama: \(error.localizedDescription)")
        }
    }

    // MARK: - Progress and completion

    private func updateProgress(id: UUID, received: Int64, total: Int64, speed: Double) {
        guard let index = downloads.firstIndex(where: { $0.id == id }), downloads[index].state.isActive else { return }
        downloads[index].received = received
        downloads[index].total = total
        downloads[index].speed = speed
        downloads[index].fraction = total > 0 ? min(1, Double(received) / Double(total)) : nil
    }

    private func updateStatus(id: UUID, _ text: String) {
        guard let index = downloads.firstIndex(where: { $0.id == id }), downloads[index].state.isActive else { return }
        downloads[index].status = text
    }

    private func finishTransfer(
        id: UUID, product: ShopProduct, variant: ShopVariant,
        outcome: ShopTransferOutcome, harness: HarnessStore, store: PreviewStore
    ) {
        activeDownloadID = nil
        transfer = nil
        if outcome.success {
            let folder = ShopPaths.folder(for: product.repo, root: root)
            let singleURL = variant.engine == .llama && !variant.files.isEmpty
                ? ShopPaths.fileURL(root: root, repo: product.repo, file: variant.files[0].path)
                : nil
            let path = singleURL?.path ?? folder.path
            let size = variant.files.reduce(Int64(0)) { partial, file in
                guard let url = ShopPaths.fileURL(root: root, repo: product.repo, file: file.path) else { return partial }
                let attributes = try? fileManager.attributesOfItem(atPath: url.path)
                return partial + ((attributes?[.size] as? NSNumber)?.int64Value ?? 0)
            }
            markDone(id: id, product: product, variant: variant, path: path, bytes: size > 0 ? size : variant.bytes)
        } else if outcome.cancelled {
            markCancelled(id: id)
            cleanup(destination: ShopPaths.folder(for: product.repo, root: root))
        } else {
            updateFailure(id: id, message: outcome.message ?? "The download failed. Press Get to try again.")
            cleanup(destination: ShopPaths.folder(for: product.repo, root: root))
            store.log("shop · download failed · \(product.repo)")
        }
    }

    private func markDone(id: UUID, product: ShopProduct, variant: ShopVariant, path: String, bytes: Int64) {
        if let index = downloads.firstIndex(where: { $0.id == id }) {
            downloads[index].state = .done
            downloads[index].fraction = 1
            downloads[index].status = "Installed"
            if downloads[index].total > 0 { downloads[index].received = downloads[index].total }
        }
        let key = installedID(repo: product.repo, engine: variant.engine, label: variant.label)
        if !installed.contains(where: { $0.id == key }) {
            let model = InstalledModel(
                id: key, name: product.name, repo: product.repo, engine: variant.engine,
                variantLabel: variant.label, path: path, bytes: bytes,
                ollamaTag: variant.ollamaTag, installedAt: Date(), owned: true
            )
            installed.insert(model, at: 0)
            saveInstalled()
        }
        notice = .info("\(product.name) is installed", "\(variant.label) is in your library. Press Use to chat with it.")
    }

    private func updateFailure(id: UUID, message: String) {
        guard let index = downloads.firstIndex(where: { $0.id == id }) else { return }
        downloads[index].state = .failed
        downloads[index].message = message
        downloads[index].status = "Download failed"
        notice = .error("Download failed", message)
    }

    private func markCancelled(id: UUID) {
        guard let index = downloads.firstIndex(where: { $0.id == id }) else { return }
        downloads[index].state = .cancelled
        downloads[index].status = "Cancelled"
        downloads[index].fraction = nil
    }

    func cancelDownload(_ download: ShopDownload) {
        guard download.state.isActive else { return }
        if download.engine == .ollama, let pull = ollamaPull {
            pull.cancel()
        } else if let transfer {
            transfer.cancel()
        }
    }

    func dismissDownload(_ download: ShopDownload) {
        guard !download.state.isActive else { return }
        downloads.removeAll { $0.id == download.id }
    }

    /// Removes a partial repo folder unless an installed model still lives there.
    private func cleanup(destination: URL) {
        let prefix = destination.standardizedFileURL.path
        if installed.contains(where: { !$0.path.isEmpty && $0.path.hasPrefix(prefix) }) { return }
        try? fileManager.removeItem(at: destination)
    }

    // MARK: - Removing and persistence

    func remove(_ model: InstalledModel, harness: HarnessStore) {
        guard model.owned else { return }
        if model.engine == .ollama, let tag = model.ollamaTag {
            guard let executable = ShopServers.findExecutable("ollama") else {
                forget(model)
                return
            }
            ShopServers.run(executable: executable, arguments: ["rm", tag]) { [weak self] status, output in
                guard let self else { return }
                if status == 0 {
                    self.forget(model)
                    harness.refreshOllama()
                    self.notice = .info("Removed \(model.name)", "\(tag) was deleted from Ollama.")
                } else {
                    let detail = output.trimmingCharacters(in: .whitespacesAndNewlines)
                    self.notice = .error(
                        "Could not remove \(tag)",
                        detail.isEmpty ? "ollama rm exited with status \(status)." : String(detail.suffix(300))
                    )
                }
            }
            return
        }
        if !model.path.isEmpty {
            let rootPath = root.standardizedFileURL.path
            let target = URL(fileURLWithPath: model.path).standardizedFileURL
            guard target.path.hasPrefix(rootPath) else {
                notice = .error("Refused to delete \(model.name)", "The file is outside the Quanti AI model folder.")
                return
            }
            do {
                if fileManager.fileExists(atPath: target.path) { try fileManager.removeItem(at: target) }
            } catch {
                notice = .error("Could not delete \(model.name)", error.localizedDescription)
                return
            }
            servers.stop(model.engine == .mlx ? "mlx" : "llama")
            let folder = ShopPaths.folder(for: model.repo, root: root)
            if let contents = try? fileManager.contentsOfDirectory(atPath: folder.path), contents.isEmpty {
                try? fileManager.removeItem(at: folder)
            }
        }
        forget(model)
        notice = .info("Removed \(model.name)", "\(model.variantLabel) was deleted from this Mac.")
    }

    private func forget(_ model: InstalledModel) {
        installed.removeAll { $0.id == model.id }
        saveInstalled()
    }

    private func loadInstalled() {
        guard let data = try? Data(contentsOf: installedFile) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let decoded = try? decoder.decode([InstalledModel].self, from: data) else { return }
        installed = decoded.filter { model in
            if model.engine == .ollama { return true }
            return !model.path.isEmpty && fileManager.fileExists(atPath: model.path)
        }
    }

    private func saveInstalled() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        do {
            try fileManager.createDirectory(at: root, withIntermediateDirectories: true)
            try encoder.encode(installed).write(to: installedFile, options: .atomic)
        } catch {
            notice = .error("Could not save your library", error.localizedDescription)
        }
    }

    private func bytes(_ value: Int64) -> String {
        MachineInfo.bytes(UInt64(max(0, value)))
    }

}
