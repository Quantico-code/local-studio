import Foundation

/// Models already on this Mac that are not in the studio's own library yet.
/// The LM Studio download is listed only when its shards are all present, so
/// an unfinished download is never offered as runnable.
extension QCIBStore {
    /// Model files already on this Mac that are not yet in the studio's own
    /// library: the LM Studio MLX download in this case, with its real files.
    func importedChoices() -> [QCIBModelChoice] {
        let candidates = [
            (NSHomeDirectory() + "/.lmstudio/models/lmstudio-community/Qwen4-35B-A3B-MLX-4bit",
             "Qwen4-35B-A3B-MLX-4bit", "Qwen4-35B-A3B MLX 4-bit")
        ]
        return candidates.compactMap { path, folder, name in
            let manager = FileManager.default
            guard manager.fileExists(atPath: path + "/config.json") else { return nil }
            guard let items = try? manager.contentsOfDirectory(atPath: path) else { return nil }
            let shards = items.filter { $0.hasSuffix(".safetensors") }.sorted()
            guard shards.count == 7, items.contains("tokenizer.json") || items.contains("chat_template.jinja") else { return nil }
            var bytes: Int64 = 0
            for item in items {
                let values = try? URL(fileURLWithPath: path).appendingPathComponent(item)
                    .resourceValues(forKeys: [.fileSizeKey])
                bytes += Int64(values?.fileSize ?? 0)
            }
            let model = InstalledModel(
                id: "lmstudio::" + folder, name: name, repo: "lmstudio-community/Qwen4-35B-A3B-MLX-4bit",
                engine: .mlx, variantLabel: "MLX 4-bit · 7 shards", path: path, bytes: bytes,
                ollamaTag: nil, installedAt: .distantPast, owned: false
            )
            return QCIBModelChoice(id: model.id, name: name, engine: .mlx, detail: "MLX 4-bit · already on this Mac", installed: model)
        }
    }

}
