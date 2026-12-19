import Foundation

/// Token storage and engine helpers for the Model Shop.
extension ShopStore {
    func token() -> String? {
        let value = Keychain.read(Self.tokenAccount)?.trimmingCharacters(in: .whitespacesAndNewlines)
        return value?.isEmpty == false ? value : nil
    }

    func saveToken(_ value: String) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            Keychain.delete(Self.tokenAccount)
        } else {
            Keychain.write(trimmed, account: Self.tokenAccount)
        }
        tokenPresent = token() != nil
        notice = tokenPresent
            ? .info("Token saved", "The read token is kept in the login Keychain and sent only to huggingface.co.")
            : .info("Token removed", "Gated and private repositories can no longer be read.")
    }

    func dismissNotice() {
        notice = nil
    }

    func ollamaReachable(_ harness: HarnessStore) -> Bool {
        guard let preset = HarnessPreset.find("ollama") else { return false }
        switch harness.status(for: preset) {
        case .ready: return true
        case .checking, .unknown, .failed, .missing: return false
        }
    }

    func ollamaPreset() -> HarnessPreset? { HarnessPreset.find("ollama") }

    var serverFolder: URL { root.appendingPathComponent(ShopPaths.serversFolderName, isDirectory: true) }
}
