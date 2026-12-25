import Foundation

enum HuggingFaceError: LocalizedError {
    case message(String)

    var errorDescription: String? {
        switch self {
        case .message(let text): return text
        }
    }
}

/// Pure parsing and URL rules for the Hugging Face API. Kept separate from the
/// network so the shop logic can be checked without a connection.
enum HuggingFaceCodec {
    static let apiBase = "https://huggingface.co"
    static let quantPreference = [
        "Q4_K_M", "Q4_K_S", "IQ4_XS", "Q5_K_M", "Q5_K_S", "Q6_K", "Q8_0",
        "Q4_0", "Q3_K_M", "Q2_K", "F16", "BF16"
    ]

    private static let quantPattern = try! NSRegularExpression(
        pattern: "(IQ[1-4](?:_[A-Z0-9]+)+|Q[1-8](?:_K(?:_[A-Z]+)?|_\\d(?:_[A-Z0-9]+)*)?|FP16|FP8|BF16|F16|F32)",
        options: [.caseInsensitive]
    )
    private static let shardPattern = try! NSRegularExpression(
        pattern: "-\\d{5}-of-\\d{5}\\.gguf$",
        options: [.caseInsensitive]
    )

    // MARK: - URLs

    static func searchURL(query: String, limit: Int = 24) -> URL? {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        var components = URLComponents(string: apiBase + "/api/models")
        components?.queryItems = [
            URLQueryItem(name: "search", value: trimmed),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "sort", value: "downloads"),
            URLQueryItem(name: "direction", value: "-1")
        ]
        return components?.url
    }

    static func modelAPIURL(repo: String) -> URL? {
        guard ShopPaths.isValidRepo(repo) else { return nil }
        var components = URLComponents(string: apiBase + "/api/models/" + repo)
        components?.queryItems = [URLQueryItem(name: "blobs", value: "true")]
        return components?.url
    }

    static func resolveURL(repo: String, path: String) -> URL? {
        guard ShopPaths.isValidRepo(repo), ShopPaths.isSafeRelativePath(path) else { return nil }
        let encoded = path.split(separator: "/").map { component -> String in
            let value = String(component)
            return value.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? value
        }.joined(separator: "/")
        return URL(string: apiBase + "/" + repo + "/resolve/main/" + encoded + "?download=true")
    }

    // MARK: - API responses

    static func gatedValue(_ value: Any?) -> Bool {
        if let text = value as? String { return !(text.isEmpty || text == "false") }
        if let number = value as? NSNumber { return number.boolValue }
        return false
    }

    private static func license(from tags: [String], card: [String: Any]?) -> String? {
        if let value = card?["license"] as? String, !value.isEmpty { return value }
        if let value = card?["license_name"] as? String, !value.isEmpty { return value }
        return tags.first { $0.hasPrefix("license:") }.map { String($0.dropFirst("license:".count)) }
    }

    static func parseSearch(_ data: Data) -> [HFSearchResult] {
        guard let rows = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] else { return [] }
        return rows.compactMap { row in
            guard let id = row["id"] as? String, ShopPaths.isValidRepo(id) else { return nil }
            let tags = row["tags"] as? [String] ?? []
            return HFSearchResult(
                id: id,
                downloads: row["downloads"] as? Int ?? 0,
                likes: row["likes"] as? Int ?? 0,
                pipelineTag: row["pipeline_tag"] as? String,
                license: license(from: tags, card: nil),
                gated: gatedValue(row["gated"]),
                tags: tags
            )
        }
    }

    static func parseModel(_ data: Data, repo: String) -> HFModelDetail? {
        guard let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return nil }
        let tags = object["tags"] as? [String] ?? []
        let card = object["cardData"] as? [String: Any]
        let siblings = object["siblings"] as? [[String: Any]] ?? []
        let files: [ShopFile] = siblings.compactMap { entry in
            guard let path = entry["rfilename"] as? String else { return nil }
            let lfs = entry["lfs"] as? [String: Any]
            let raw = (entry["size"] as? NSNumber) ?? (lfs?["size"] as? NSNumber)
            return ShopFile(path: path, bytes: raw?.int64Value ?? 0)
        }
        return HFModelDetail(
            files: files,
            gated: gatedValue(object["gated"]),
            license: license(from: tags, card: card),
            pipelineTag: object["pipeline_tag"] as? String,
            downloads: object["downloads"] as? Int ?? 0,
            likes: object["likes"] as? Int ?? 0
        )
    }

    // MARK: - File selection

    static func quantLabel(_ filename: String) -> String {
        let base = (filename as NSString).lastPathComponent
        let range = NSRange(base.startIndex..<base.endIndex, in: base)
        let matches = quantPattern.matches(in: base, options: [], range: range)
        guard let last = matches.last, let token = Range(last.range, in: base) else { return "GGUF" }
        return String(base[token]).uppercased()
    }

    static func shardBase(_ path: String) -> String? {
        let range = NSRange(path.startIndex..<path.endIndex, in: path)
        guard let match = shardPattern.firstMatch(in: path, options: [], range: range),
              let token = Range(match.range, in: path) else { return nil }
        return String(path[..<token.lowerBound])
    }

    static func isAccessoryGGUF(_ path: String) -> Bool {
        let lower = path.lowercased()
        let parts = lower.split(separator: "/")
        return parts.contains("mtp") || lower.contains("mmproj")
            || (parts.last.map { $0.hasPrefix("mtp-") || $0.hasPrefix("dflash-") } ?? false)
    }

    static func ggufVariants(_ files: [ShopFile]) -> [ShopVariant] {
        let ggufs = files.filter {
            let lower = $0.path.lowercased()
            return lower.hasSuffix(".gguf") && !isAccessoryGGUF(lower)
        }
        var singles: [ShopFile] = []
        var groups: [String: [ShopFile]] = [:]
        for file in ggufs {
            if let base = shardBase(file.path) {
                groups[base, default: []].append(file)
            } else {
                singles.append(file)
            }
        }
        var used: Set<String> = []
        func unique(_ preferred: String, fallback: String) -> String {
            if used.insert(preferred).inserted { return preferred }
            var candidate = fallback
            var count = 2
            while !used.insert(candidate).inserted {
                candidate = "\(fallback) (\(count))"
                count += 1
            }
            return candidate
        }
        var result: [ShopVariant] = []
        for file in singles {
            let quant = quantLabel(file.name)
            let label = unique(quant, fallback: (file.name as NSString).deletingPathExtension)
            let folder = (file.path as NSString).deletingLastPathComponent
            result.append(ShopVariant(
                label: label, engine: .llama, files: [file], ollamaTag: nil,
                recommended: false, note: folder.isEmpty ? file.name : file.path
            ))
        }
        for key in groups.keys.sorted() {
            guard let shards = groups[key], !shards.isEmpty else { continue }
            let sorted = shards.sorted { $0.name < $1.name }
            let base = (key as NSString).lastPathComponent
            let label = unique(quantLabel(base + ".gguf"), fallback: base)
            result.append(ShopVariant(
                label: label, engine: .llama, files: sorted, ollamaTag: nil,
                recommended: false, note: "\(sorted.count) shards · \(base)"
            ))
        }
        guard !result.isEmpty else { return [] }
        let labels = result.map(\.label)
        let preferred = quantPreference.first { labels.contains($0) }
        return result.map { variant in
            ShopVariant(
                label: variant.label, engine: .llama, files: variant.files, ollamaTag: nil,
                recommended: variant.label == preferred, note: variant.note
            )
        }.sorted { left, right in
            if left.recommended != right.recommended { return left.recommended }
            return left.bytes < right.bytes
        }
    }

    static let snapshotExtensions: Set<String> = ["safetensors", "json", "jinja", "model", "tiktoken"]
    static let snapshotTextNames: Set<String> = ["merges.txt", "vocab.txt", "spiece.model", "sentencepiece.bpe.model"]

    /// The config, tokenizer and weight files an MLX / Transformers snapshot needs.
    static func snapshotFiles(_ files: [ShopFile]) -> [ShopFile] {
        let candidates = files.filter { file in
            guard !file.path.contains("/") else { return false }
            let lower = file.name.lowercased()
            guard !lower.hasPrefix(".") else { return false }
            let ext = (lower as NSString).pathExtension
            if snapshotExtensions.contains(ext) { return true }
            return snapshotTextNames.contains(lower)
        }
        let hasConfig = candidates.contains { $0.name.lowercased() == "config.json" }
        let hasWeights = candidates.contains { $0.name.lowercased().hasSuffix(".safetensors") }
        // A LoRA repository holds adapter weights beside a base config; that is
        // not a runnable snapshot, so leave it to the model card.
        let hasAdapter = files.contains { $0.name.lowercased() == "adapter_config.json" }
        let hasShards = files.contains {
            let lower = $0.name.lowercased()
            return lower.hasSuffix(".index.json") || lower.hasPrefix("model-00001-of-")
        }
        if hasAdapter && !hasShards { return [] }
        guard hasConfig, hasWeights else { return [] }
        return candidates.sorted { $0.path < $1.path }
    }

    static func mlxVariant(_ files: [ShopFile]) -> ShopVariant? {
        let snapshot = snapshotFiles(files)
        guard !snapshot.isEmpty else { return nil }
        return ShopVariant(
            label: "MLX snapshot", engine: .mlx, files: snapshot, ollamaTag: nil,
            recommended: false, note: "config, tokenizer and weights for mlx_lm.server"
        )
    }

    static func ollamaVariant(tag: String) -> ShopVariant {
        ShopVariant(
            label: "Ollama · \(tag)", engine: .ollama, files: [], ollamaTag: tag,
            recommended: false, note: "Pulled by the Ollama CLI into Ollama's own model store"
        )
    }

    static func variants(product: ShopProduct, files: [ShopFile]) -> [ShopVariant] {
        var result = ggufVariants(files)
        if let tag = product.ollamaTag, !tag.isEmpty {
            result.append(ollamaVariant(tag: tag))
        }
        if let mlx = mlxVariant(files) {
            result.append(mlx)
        }
        return result
    }

    /// Priority: GGUF (llama.cpp), Ollama when its server answers, MLX, then
    /// any remaining Ollama tag.
    static func defaultVariant(_ variants: [ShopVariant], ollamaReachable: Bool) -> ShopVariant? {
        if let gguf = variants.first(where: { $0.engine == .llama && $0.recommended }) { return gguf }
        if let gguf = variants.first(where: { $0.engine == .llama }) { return gguf }
        let ollama = variants.first { $0.engine == .ollama }
        if let ollama, ollamaReachable { return ollama }
        if let mlx = variants.first(where: { $0.engine == .mlx }) { return mlx }
        return ollama
    }
}

/// Thin network layer for the two read-only Hugging Face endpoints the shop uses.
final class HuggingFaceClient {
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 20
        configuration.timeoutIntervalForResource = 45
        return URLSession(configuration: configuration)
    }()

    static func explain(status: Int) -> String {
        switch status {
        case 401, 403:
            return "Hugging Face refused the request (HTTP \(status)). This repository may be gated or private. Add a read token in the shop header."
        case 404:
            return "Hugging Face could not find this repository or file (HTTP 404)."
        case 429:
            return "Hugging Face is rate-limiting this Mac (HTTP 429). Wait a minute and try again."
        default:
            return "Hugging Face answered HTTP \(status)."
        }
    }

    static func search(_ query: String, token: String?, completion: @escaping (Result<[HFSearchResult], HuggingFaceError>) -> Void) {
        guard let url = HuggingFaceCodec.searchURL(query: query) else {
            completion(.success([]))
            return
        }
        get(url, token: token) { result in
            switch result {
            case .success(let data): completion(.success(HuggingFaceCodec.parseSearch(data)))
            case .failure(let error): completion(.failure(error))
            }
        }
    }

    static func fetchModel(repo: String, token: String?, completion: @escaping (Result<HFModelDetail, HuggingFaceError>) -> Void) {
        guard let url = HuggingFaceCodec.modelAPIURL(repo: repo) else {
            completion(.failure(.message("That repository name is not valid.")))
            return
        }
        get(url, token: token) { result in
            switch result {
            case .success(let data):
                if let detail = HuggingFaceCodec.parseModel(data, repo: repo) {
                    completion(.success(detail))
                } else {
                    completion(.failure(.message("Hugging Face returned a file list in an unexpected shape.")))
                }
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }

    private static func get(_ url: URL, token: String?, completion: @escaping (Result<Data, HuggingFaceError>) -> Void) {
        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("QuantiAI/1.0 (macOS)", forHTTPHeaderField: "User-Agent")
        if let token, !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        session.dataTask(with: request) { data, response, error in
            let finish: (Result<Data, HuggingFaceError>) -> Void = { result in
                DispatchQueue.main.async { completion(result) }
            }
            if let error {
                finish(.failure(.message("Could not reach Hugging Face: \(error.localizedDescription)")))
                return
            }
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard (200..<300).contains(status), let data else {
                finish(.failure(.message(explain(status: status))))
                return
            }
            finish(.success(data))
        }.resume()
    }
}
