import Foundation

enum CatalogFamily: String, CaseIterable, Identifiable {
    case qwen = "Qwen"
    case major = "Major open models"

    var id: String { rawValue }
}

struct CatalogModel: Identifiable, Hashable {
    let id: String
    let name: String
    let family: CatalogFamily
    let kind: String
    let params: String
    let context: String
    let license: String
    let note: String
    let repo: String
    let ollamaTag: String?

    var url: URL { URL(string: "https://huggingface.co/\(repo)")! }

    var pullCommand: String? {
        guard let ollamaTag else { return nil }
        return "ollama pull \(ollamaTag)"
    }
}

/// Official Hugging Face repositories checked on 4 December 2026. Sizes are not
/// listed because they depend on the quantisation; the repository page carries
/// the authoritative file list.
enum ModelCatalog {
    static let checkedOn = "4 Dec 2026"
    static let featuredID = "qwen4-35b-a3b"

    static let all: [CatalogModel] = qwen + major

    static func model(id: String) -> CatalogModel? {
        all.first { $0.id == id }
    }

    static var featured: CatalogModel? { model(id: featuredID) }

    /// The window the model card advertises, read from the catalogue's own label
    /// (`1M`, `256K → 1M`). This is the ceiling a local model can be raised to.
    static func advertisedContext(ollamaTag: String) -> Int? {
        guard let entry = all.first(where: { $0.ollamaTag == ollamaTag }) else { return nil }
        return contextTokens(entry.context)
    }

    static func contextTokens(_ label: String) -> Int? {
        let target = label.split(separator: "→").last.map(String.init) ?? label
        let trimmed = target.trimmingCharacters(in: .whitespaces).uppercased()
        guard let unit = trimmed.last else { return nil }
        let scale: Double
        switch unit {
        case "K": scale = 1_024
        case "M": scale = 1_048_576
        default: return nil
        }
        let number = trimmed.dropLast().trimmingCharacters(in: .whitespaces)
        guard let value = Double(number) else { return nil }
        return Int((value * scale).rounded())
    }

    private static let qwen: [CatalogModel] = [
        CatalogModel(
            id: "qwen4-35b-a3b", name: "Qwen4-35B-A3B", family: .qwen, kind: "Text · Image · Video",
            params: "35B · 3.8B active", context: "1M", license: "Apache-2.0",
            note: "First open Qwen4. Native multimodal MoE with a 20.5B per-layer n-gram table; runs quantized on one GPU.",
            repo: "Qwen/Qwen4-35B-A3B", ollamaTag: "qwen4:35b-a3b"
        ),
        CatalogModel(
            id: "qwen4-35b-a3b-fp8", name: "Qwen4-35B-A3B FP8", family: .qwen, kind: "Text · Image · Video",
            params: "35B · 3.8B active", context: "1M", license: "Apache-2.0",
            note: "FP8 checkpoint for vLLM and SGLang deployments.",
            repo: "Qwen/Qwen4-35B-A3B-FP8", ollamaTag: nil
        ),
        CatalogModel(
            id: "qwen3.8-flash-next", name: "Qwen3.8-Flash-Next", family: .qwen, kind: "Text · Image · Video",
            params: "125B · 6B active", context: "256K → 1M", license: "Qwen Community 1.0",
            note: "Gated preview of the Qwen4 architecture. The resident weights need a streaming engine.",
            repo: "Qwen/Qwen3.8-Flash-Next", ollamaTag: "qwen3.8-flash-next:125b-mlx"
        ),
        CatalogModel(
            id: "qwen3.8-27b", name: "Qwen3.8-27B", family: .qwen, kind: "Text · Image · Video",
            params: "27B dense", context: "256K → 1M", license: "Apache-2.0",
            note: "Dense multimodal model with configurable thinking effort.",
            repo: "Qwen/Qwen3.8-27B", ollamaTag: "qwen3.8:27b"
        ),
        CatalogModel(
            id: "qwen3-0.6b", name: "Qwen3-0.6B", family: .qwen, kind: "Text",
            params: "0.6B", context: "32K", license: "Apache-2.0",
            note: "Small drafting, classification and edge model.",
            repo: "Qwen/Qwen3-0.6B", ollamaTag: "qwen3:0.6b"
        ),
        CatalogModel(
            id: "qwen3-1.7b", name: "Qwen3-1.7B", family: .qwen, kind: "Text",
            params: "1.7B", context: "32K", license: "Apache-2.0",
            note: "Fast local assistant with thinking and non-thinking modes.",
            repo: "Qwen/Qwen3-1.7B", ollamaTag: "qwen3:1.7b"
        ),
        CatalogModel(
            id: "qwen3-4b", name: "Qwen3-4B", family: .qwen, kind: "Text",
            params: "4B", context: "32K", license: "Apache-2.0",
            note: "The default small model for an 8 GB desktop.",
            repo: "Qwen/Qwen3-4B", ollamaTag: "qwen3:4b"
        ),
        CatalogModel(
            id: "qwen3-8b", name: "Qwen3-8B", family: .qwen, kind: "Text",
            params: "8.2B", context: "128K", license: "Apache-2.0",
            note: "Strong general model for 16 GB machines.",
            repo: "Qwen/Qwen3-8B", ollamaTag: "qwen3:8b"
        ),
        CatalogModel(
            id: "qwen3-14b", name: "Qwen3-14B", family: .qwen, kind: "Text",
            params: "14.8B", context: "128K", license: "Apache-2.0",
            note: "Higher-quality dense model for 24 GB and up.",
            repo: "Qwen/Qwen3-14B", ollamaTag: "qwen3:14b"
        ),
        CatalogModel(
            id: "qwen3-32b", name: "Qwen3-32B", family: .qwen, kind: "Text",
            params: "32.8B", context: "128K", license: "Apache-2.0",
            note: "Dense flagship of the Qwen3 text line.",
            repo: "Qwen/Qwen3-32B", ollamaTag: "qwen3:32b"
        ),
        CatalogModel(
            id: "qwen3-30b-a3b", name: "Qwen3-30B-A3B", family: .qwen, kind: "Text",
            params: "30.5B · 3.3B active", context: "128K", license: "Apache-2.0",
            note: "Efficient MoE that activates one expert per token.",
            repo: "Qwen/Qwen3-30B-A3B", ollamaTag: "qwen3:30b"
        ),
        CatalogModel(
            id: "qwen3-coder-next", name: "Qwen3-Coder-Next", family: .qwen, kind: "Code",
            params: "80B · 3B active", context: "256K", license: "Apache-2.0",
            note: "Agentic coding model built for repository-scale edits.",
            repo: "Qwen/Qwen3-Coder-Next", ollamaTag: nil
        ),
        CatalogModel(
            id: "qwen3-coder-480b", name: "Qwen3-Coder-480B-A35B", family: .qwen, kind: "Code",
            params: "480B · 35B active", context: "256K → 1M", license: "Apache-2.0",
            note: "Frontier open coding MoE for server-class hardware.",
            repo: "Qwen/Qwen3-Coder-480B-A35B-Instruct", ollamaTag: "qwen3-coder:480b"
        ),
        CatalogModel(
            id: "qwen3-coder-30b", name: "Qwen3-Coder-30B-A3B", family: .qwen, kind: "Code",
            params: "30.5B · 3.3B active", context: "256K", license: "Apache-2.0",
            note: "The practical local coding MoE.",
            repo: "Qwen/Qwen3-Coder-30B-A3B-Instruct", ollamaTag: "qwen3-coder:30b"
        ),
        CatalogModel(
            id: "qwen3-vl-8b", name: "Qwen3-VL-8B", family: .qwen, kind: "Vision",
            params: "8B", context: "256K", license: "Apache-2.0",
            note: "OCR, grounding and screenshot understanding on a laptop.",
            repo: "Qwen/Qwen3-VL-8B-Instruct", ollamaTag: "qwen3-vl:8b"
        ),
        CatalogModel(
            id: "qwen3-vl-30b", name: "Qwen3-VL-30B-A3B", family: .qwen, kind: "Vision",
            params: "30B · 3.3B active", context: "256K", license: "Apache-2.0",
            note: "Efficient vision-language MoE for GUI agents.",
            repo: "Qwen/Qwen3-VL-30B-A3B-Instruct", ollamaTag: "qwen3-vl:30b"
        ),
        CatalogModel(
            id: "qwen3-vl-32b", name: "Qwen3-VL-32B", family: .qwen, kind: "Vision",
            params: "32B", context: "256K", license: "Apache-2.0",
            note: "Dense vision model with long-video understanding.",
            repo: "Qwen/Qwen3-VL-32B-Instruct", ollamaTag: "qwen3-vl:32b"
        ),
        CatalogModel(
            id: "qwen3-omni-30b", name: "Qwen3-Omni-30B-A3B", family: .qwen, kind: "Audio · Video",
            params: "30B · 3B active", context: "32K", license: "Apache-2.0",
            note: "Any-to-any model: text, image, audio and video in; text and speech out.",
            repo: "Qwen/Qwen3-Omni-30B-A3B-Instruct", ollamaTag: nil
        ),
        CatalogModel(
            id: "qwen3-embedding-8b", name: "Qwen3-Embedding-8B", family: .qwen, kind: "Embedding",
            params: "8B", context: "32K", license: "Apache-2.0",
            note: "Multilingual retrieval embeddings with custom dimensions.",
            repo: "Qwen/Qwen3-Embedding-8B", ollamaTag: "qwen3-embedding:8b"
        ),
        CatalogModel(
            id: "qwen2.5-7b", name: "Qwen2.5-7B-Instruct", family: .qwen, kind: "Text",
            params: "7.6B", context: "128K", license: "Apache-2.0",
            note: "Mature, widely supported general model.",
            repo: "Qwen/Qwen2.5-7B-Instruct", ollamaTag: "qwen2.5:7b"
        ),
        CatalogModel(
            id: "qwen2.5-32b", name: "Qwen2.5-32B-Instruct", family: .qwen, kind: "Text",
            params: "32.5B", context: "128K", license: "Apache-2.0",
            note: "Dense Qwen2.5 flagship for local workstations.",
            repo: "Qwen/Qwen2.5-32B-Instruct", ollamaTag: "qwen2.5:32b"
        ),
        CatalogModel(
            id: "qwen2.5-72b", name: "Qwen2.5-72B-Instruct", family: .qwen, kind: "Text",
            params: "72.7B", context: "128K", license: "Qwen",
            note: "Large dense model; needs substantial memory.",
            repo: "Qwen/Qwen2.5-72B-Instruct", ollamaTag: "qwen2.5:72b"
        ),
        CatalogModel(
            id: "qwen2.5-coder-32b", name: "Qwen2.5-Coder-32B", family: .qwen, kind: "Code",
            params: "32.5B", context: "128K", license: "Apache-2.0",
            note: "Code generation, repair and reasoning.",
            repo: "Qwen/Qwen2.5-Coder-32B-Instruct", ollamaTag: "qwen2.5-coder:32b"
        ),
        CatalogModel(
            id: "qwen2.5-vl-32b", name: "Qwen2.5-VL-32B", family: .qwen, kind: "Vision",
            params: "32B", context: "128K", license: "Apache-2.0",
            note: "Visual agent for documents, screens and long video.",
            repo: "Qwen/Qwen2.5-VL-32B-Instruct", ollamaTag: "qwen2.5vl:32b"
        ),
        CatalogModel(
            id: "qwq-32b", name: "QwQ-32B", family: .qwen, kind: "Reasoning",
            params: "32B", context: "128K", license: "Apache-2.0",
            note: "Dedicated reasoning model from the Qwen team.",
            repo: "Qwen/QwQ-32B", ollamaTag: nil
        ),
        CatalogModel(
            id: "qwen-image", name: "Qwen-Image", family: .qwen, kind: "Image",
            params: "20B", context: "—", license: "Apache-2.0",
            note: "Text-to-image and image editing with strong typography.",
            repo: "Qwen/Qwen-Image", ollamaTag: nil
        ),
        CatalogModel(
            id: "qwen3-tts", name: "Qwen3-TTS 1.7B", family: .qwen, kind: "Speech",
            params: "1.7B", context: "—", license: "Apache-2.0",
            note: "Streaming speech with voice design and 3-second cloning.",
            repo: "Qwen/Qwen3-TTS-12Hz-1.7B-CustomVoice", ollamaTag: nil
        ),
        CatalogModel(
            id: "qwen3-asr", name: "Qwen3-ASR 1.7B", family: .qwen, kind: "Speech",
            params: "1.7B", context: "—", license: "Apache-2.0",
            note: "52 languages, language identification and long audio.",
            repo: "Qwen/Qwen3-ASR-1.7B-hf", ollamaTag: nil
        )
    ]

    private static let major: [CatalogModel] = [
        CatalogModel(
            id: "llama4-scout", name: "Llama 4 Scout", family: .major, kind: "Vision",
            params: "109B · 17B active", context: "10M", license: "Llama 4 Community",
            note: "Meta's long-context MoE with native image input.",
            repo: "meta-llama/Llama-4-Scout-17B-16E-Instruct", ollamaTag: "llama4:16x17b"
        ),
        CatalogModel(
            id: "llama4-maverick", name: "Llama 4 Maverick", family: .major, kind: "Vision",
            params: "400B · 17B active", context: "1M", license: "Llama 4 Community",
            note: "Larger Llama 4 MoE for multi-GPU hosts.",
            repo: "meta-llama/Llama-4-Maverick-17B-128E-Instruct", ollamaTag: "llama4:128x17b"
        ),
        CatalogModel(
            id: "llama3.3-70b", name: "Llama 3.3 70B", family: .major, kind: "Text",
            params: "70B", context: "128K", license: "Llama 3.3 Community",
            note: "Dense general model with broad tooling support.",
            repo: "meta-llama/Llama-3.3-70B-Instruct", ollamaTag: "llama3.3:70b"
        ),
        CatalogModel(
            id: "deepseek-v4.1-flash", name: "DeepSeek-V4.1-Flash", family: .major, kind: "Text · Image",
            params: "552B · 8B/16B active", context: "1M", license: "DeepSeek Model License",
            note: "Native multimodal agentic MoE; the model behind deepseek-flash.",
            repo: "deepseek-ai/DeepSeek-V4.1-Flash", ollamaTag: "deepseek-v4.1-flash"
        ),
        CatalogModel(
            id: "deepseek-r1", name: "DeepSeek-R1", family: .major, kind: "Reasoning",
            params: "671B · 37B active", context: "128K", license: "MIT",
            note: "Open reasoning model with distilled variants.",
            repo: "deepseek-ai/DeepSeek-R1", ollamaTag: "deepseek-r1:671b"
        ),
        CatalogModel(
            id: "gemma4-12b", name: "Gemma 4 12B", family: .major, kind: "Vision · Audio",
            params: "12B", context: "128K", license: "Apache-2.0",
            note: "Google's local multimodal model with thinking modes.",
            repo: "google/gemma-4-12B-it", ollamaTag: "gemma4:12b"
        ),
        CatalogModel(
            id: "gemma4-26b", name: "Gemma 4 26B-A4B", family: .major, kind: "Vision · Audio",
            params: "26B · 4B active", context: "256K", license: "Apache-2.0",
            note: "Efficient MoE Gemma with 140+ languages.",
            repo: "google/gemma-4-26B-A4B-it", ollamaTag: "gemma4:26b"
        ),
        CatalogModel(
            id: "gemma4-31b", name: "Gemma 4 31B", family: .major, kind: "Vision",
            params: "30.7B", context: "256K", license: "Apache-2.0",
            note: "Dense flagship of the Gemma 4 line.",
            repo: "google/gemma-4-31B-it", ollamaTag: "gemma4:31b"
        ),
        CatalogModel(
            id: "mistral-small-4", name: "Mistral Small 4", family: .major, kind: "Vision",
            params: "119B · 6B active", context: "128K", license: "Apache-2.0",
            note: "Hybrid instruct, reasoning and Devstral capabilities.",
            repo: "mistralai/Mistral-Small-4-119B-2603", ollamaTag: nil
        ),
        CatalogModel(
            id: "magistral-small", name: "Magistral Small 2509", family: .major, kind: "Reasoning",
            params: "24B", context: "128K", license: "Apache-2.0",
            note: "Compact reasoning model for local machines.",
            repo: "mistralai/Magistral-Small-2509", ollamaTag: "magistral:24b"
        ),
        CatalogModel(
            id: "devstral-small-2", name: "Devstral Small 2", family: .major, kind: "Code",
            params: "24B", context: "256K", license: "Apache-2.0",
            note: "Agentic software engineering and multi-file edits.",
            repo: "mistralai/Devstral-Small-2-24B-Instruct-2512", ollamaTag: "devstral-small-2:24b"
        ),
        CatalogModel(
            id: "gpt-oss-20b", name: "GPT-OSS 20B", family: .major, kind: "Text",
            params: "21B · 3.6B active", context: "128K", license: "Apache-2.0",
            note: "OpenAI's open reasoning MoE with configurable effort.",
            repo: "openai/gpt-oss-20b", ollamaTag: "gpt-oss:20b"
        ),
        CatalogModel(
            id: "gpt-oss-120b", name: "GPT-OSS 120B", family: .major, kind: "Text",
            params: "117B · 5.1B active", context: "128K", license: "Apache-2.0",
            note: "Larger GPT-OSS MoE for workstation and server hardware.",
            repo: "openai/gpt-oss-120b", ollamaTag: "gpt-oss:120b"
        ),
        CatalogModel(
            id: "kimi-k2.6", name: "Kimi K2.6", family: .major, kind: "Vision · Agent",
            params: "1T · 32B active", context: "256K", license: "Modified MIT",
            note: "Long-horizon agentic MoE with native multimodal input.",
            repo: "moonshotai/Kimi-K2.6", ollamaTag: nil
        ),
        CatalogModel(
            id: "glm-5", name: "GLM-5", family: .major, kind: "Agent",
            params: "744B · 40B active", context: "200K", license: "MIT",
            note: "Z.ai's hybrid thinking and agentic coding MoE.",
            repo: "zai-org/GLM-5", ollamaTag: nil
        ),
        CatalogModel(
            id: "minimax-m2.5", name: "MiniMax-M2.5", family: .major, kind: "Agent",
            params: "229B · 10B active", context: "200K", license: "Modified MIT",
            note: "Agentic coding and tool-use MoE.",
            repo: "MiniMaxAI/MiniMax-M2.5", ollamaTag: nil
        ),
        CatalogModel(
            id: "phi-4", name: "Phi-4", family: .major, kind: "Text",
            params: "14B", context: "16K", license: "MIT",
            note: "Compact math and reasoning model from Microsoft.",
            repo: "microsoft/phi-4", ollamaTag: "phi4:14b"
        ),
        CatalogModel(
            id: "granite-4.2-8b", name: "Granite 4.2 8B", family: .major, kind: "Text",
            params: "8B", context: "512K", license: "Apache-2.0",
            note: "Enterprise RAG, tool calling and structured JSON.",
            repo: "ibm-granite/granite-4.2-8b", ollamaTag: "granite4.2:8b"
        ),
        CatalogModel(
            id: "nemotron-3-super", name: "Nemotron 3 Super", family: .major, kind: "Text",
            params: "120B · 12B active", context: "1M", license: "NVIDIA Open Model",
            note: "Hybrid Mamba-2 and attention MoE for long context.",
            repo: "nvidia/NVIDIA-Nemotron-3-Super-120B-A12B-BF16", ollamaTag: nil
        )
    ]
}
