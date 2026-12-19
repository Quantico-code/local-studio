import Foundation

/// The shop's shelves: every Quanti AI model on Hugging Face, plus the checked
/// catalogue. Anything else on Hugging Face is one search away.
enum ShopCatalog {
    static let quantiOrgURL = URL(string: "https://huggingface.co/quantilimited")!
    static let rune2 = make(
        id: "rune-2", name: "Rune 2", org: "Quanti AI", repo: "quantilimited/rune-2",
        tagline: "Our most powerful release ever. A 35B open-weights deep-coding model with 3.2B active parameters, trained in full 16-bit bf16.",
        kind: "Deep coding", params: "35B · 3.2B active", context: "—", license: "Apache-2.0",
        badges: ["New", "16-bit bf16", "Open weights"], shelf: .quanti, hero: true
    )
    static let rune1 = make(
        id: "rune-1", name: "Rune 1", org: "Quanti AI", repo: "quantilimited/rune-1",
        tagline: "The original 35B open-weights coding model with 3.2B active parameters. 4-bit weights run on a 24 GB GPU.",
        kind: "Deep coding", params: "35B · 3.2B active", context: "—", license: "Apache-2.0",
        badges: ["4-bit", "24 GB GPU", "Open weights"], shelf: .quanti, hero: true
    )

    private static let quanti: [ShopProduct] = [
        rune2,
        rune1,
        make(
            id: "rune-1-bf16", name: "Rune 1 · 16-bit", org: "Quanti AI", repo: "quantilimited/rune-1-bf16",
            tagline: "The full 16-bit bf16 release of Rune 1 in 33 shards, for 80 GB-class accelerators.",
            kind: "Deep coding", params: "35B · 3.2B active", license: "Apache-2.0",
            badges: ["16-bit bf16", "33 shards"], shelf: .quanti
        ),
        make(
            id: "paragraph-novel", name: "Paragraph-Novel", org: "Quanti AI", repo: "quantilimited/Paragraph-Novel",
            tagline: "A 12B vision-language Paragraph model packaged in GGUF (F16 and Q4_K_M), ready for llama.cpp and Ollama. The writing model behind Explication.",
            kind: "Vision · writing", params: "12B", badges: ["GGUF", "Q4_K_M"], shelf: .quanti
        ),
        make(
            id: "paragraph-turbo-gguf", name: "Paragraph-Turbo GGUF", org: "Quanti AI", repo: "quantilimited/Paragraph-Turbo-gguf",
            tagline: "The GGUF build of Paragraph-Turbo: 9B parameters, made for llama.cpp and Ollama.",
            kind: "Writing", params: "9B", badges: ["GGUF", "llama.cpp"], shelf: .quanti
        ),
        make(
            id: "paragraph-lite", name: "Paragraph-Lite", org: "Quanti AI", repo: "quantilimited/Paragraph-Lite",
            tagline: "The lightest Paragraph model, at 4B parameters. A Q4_K_M GGUF ships in the repository.",
            kind: "Writing", params: "4B", badges: ["GGUF", "Light"], shelf: .quanti
        ),
        make(
            id: "paragraph-turbo", name: "Paragraph-Turbo", org: "Quanti AI", repo: "quantilimited/Paragraph-Turbo",
            tagline: "A 10B Paragraph model that reads text and images and writes text back — the image-text-to-text member of the family.",
            kind: "Vision · writing", params: "10B", badges: ["Safetensors"], shelf: .quanti
        ),
        make(
            id: "paragraph-ace", name: "Paragraph-Ace", org: "Quanti AI", repo: "quantilimited/Paragraph-Ace",
            tagline: "The largest Paragraph text model, at 31B parameters, for Transformers, vLLM and SGLang. Apache 2.0.",
            kind: "Writing", params: "31B", license: "Apache-2.0", badges: ["31B", "Apache 2.0"], shelf: .quanti
        ),
        make(
            id: "xenon-1-lite", name: "Xenon-1 Lite", org: "Quanti AI", repo: "quantilimited/Xenon-1-Lite",
            tagline: "The entry tier: prompt expansion, text to image and image to 3D in one pipeline. Closed, gated and non-commercial; request access on Hugging Face.",
            kind: "Text-to-3D", params: "Pipeline", license: "Xenon-1 licence", badges: ["Gated", "Non-commercial"],
            gated: true, shelf: .quanti
        ),
        make(
            id: "xenon-1-turbo", name: "Xenon-1 Turbo", org: "Quanti AI", repo: "quantilimited/Xenon-1-Turbo",
            tagline: "The fast tier: straight from prompt to image to 3D, with no prompt-expansion stage. Closed, gated and non-commercial.",
            kind: "Text-to-3D", params: "Pipeline", license: "Xenon-1 licence", badges: ["Gated", "Turbo"],
            gated: true, shelf: .quanti
        ),
        make(
            id: "xenon-1-prime", name: "Xenon-1 Prime", org: "Quanti AI", repo: "quantilimited/Xenon-1-Prime",
            tagline: "The higher-fidelity tier: bigger prompt-expansion and image stages feeding the same 3D pipeline. Closed, gated and non-commercial.",
            kind: "Text-to-3D", params: "Pipeline", license: "Xenon-1 licence", badges: ["Gated", "Prime"],
            gated: true, shelf: .quanti
        ),
        make(
            id: "xenon-1-apex", name: "Xenon-1 Apex", org: "Quanti AI", repo: "quantilimited/Xenon-1-Apex",
            tagline: "The top tier: the largest prompt and image models in the family, ending in the same 3D stage. Closed, gated and non-commercial.",
            kind: "Text-to-3D", params: "Pipeline", license: "Xenon-1 licence", badges: ["Gated", "Apex"],
            gated: true, shelf: .quanti
        )
    ]

    private static let catalog: [ShopProduct] = ModelCatalog.all.map { model in
        make(
            id: "catalog-\(model.id)", name: model.name, org: String(model.repo.split(separator: "/").first ?? "Hugging Face"),
            repo: model.repo, tagline: model.note, kind: model.kind, params: model.params,
            context: model.context, license: model.license,
            badges: [model.kind] + (model.ollamaTag != nil ? ["Ollama"] : []),
            ollamaTag: model.ollamaTag, shelf: shelf(kind: model.kind, params: model.params)
        )
    }

    static let products: [ShopProduct] = quanti + catalog
    static let heroProducts: [ShopProduct] = [rune2, rune1]

    static func product(id: String) -> ShopProduct? {
        products.first { $0.id == id }
    }

    /// Hero products sit above the Quanti shelf, so the shelf grid leaves them out.
    static func products(on shelf: ShopShelf) -> [ShopProduct] {
        products.filter { $0.shelf == shelf && !$0.hero }
    }

    static func shelf(kind: String, params: String) -> ShopShelf {
        let lower = kind.lowercased()
        if lower.contains("code") || lower.contains("agent") { return .coding }
        if lower.contains("vision") || lower.contains("image") || lower.contains("audio")
            || lower.contains("speech") || lower.contains("video") { return .vision }
        if lower.contains("reasoning") { return .reasoning }
        if let size = leadingBillions(params), size < 16 { return .light }
        return .general
    }

    /// Reads the leading parameter count (`14.8B` → 14.8) from a catalogue label.
    static func leadingBillions(_ params: String) -> Double? {
        let prefix = params.prefix { $0.isNumber || $0 == "." }
        return Double(prefix)
    }

    private static func make(
        id: String, name: String, org: String, repo: String, tagline: String, kind: String,
        params: String = "—", context: String = "—", license: String = "See model card",
        badges: [String] = [], ollamaTag: String? = nil, gated: Bool = false,
        shelf: ShopShelf, hero: Bool = false
    ) -> ShopProduct {
        ShopProduct(
            id: id, name: name, org: org, repo: repo, tagline: tagline, kind: kind,
            params: params, context: context, license: license, badges: badges,
            ollamaTag: ollamaTag, gated: gated, shelf: shelf, hero: hero
        )
    }
}
