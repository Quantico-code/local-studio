import Foundation

enum HarnessTransport: String, Codable {
    case http
    case cli
}

enum HarnessWireFormat: String, Codable {
    case ollama = "Ollama NDJSON"
    case openAI = "OpenAI SSE"
    case piJSONL = "Pi JSONL"
    case dshNDJSON = "DSH NDJSON"
    case plainText = "CLI stdout"

    var badge: String {
        switch self {
        case .ollama: return "NDJSON"
        case .openAI: return "SSE"
        case .piJSONL: return "JSONL"
        case .dshNDJSON: return "NDJSON"
        case .plainText: return "TEXT"
        }
    }
}

/// One runnable harness. Quanti AI never reimplements inference: each entry names
/// the official executable or HTTP surface and the wire format its requests use.
struct HarnessPreset: Identifiable, Hashable {
    let id: String
    let name: String
    let maker: String
    let summary: String
    let transport: HarnessTransport
    let format: HarnessWireFormat
    let defaultBaseURL: String
    let defaultModel: String
    let executable: String?
    let install: String
    let docs: URL
    let keychainAccount: String?
    let isCloud: Bool
    let symbol: String
    let accentHex: UInt32

    var isCLI: Bool { transport == .cli }
    var needsKey: Bool { keychainAccount != nil }

    /// Only the hosted DeepSeek API cannot work without a key. A custom
    /// OpenAI-compatible endpoint may be unauthenticated, and dsh reads its own
    /// provider route and credential reference from `~/.dsh/settings.yaml`, so
    /// its key is optional here too (it becomes `DEEPSEEK_API_KEY` when given).
    var requiresKey: Bool { id == "deepseek" }

    /// DeepSeek Harness has no model flag; it reads the default from its own
    /// settings. Pi and oh-my-pi both take a model selector on the command line.
    var acceptsPromptModel: Bool { id != "deepseek-harness" }

    var modelHint: String {
        switch id {
        case "ollama": return "Choose an installed tag, e.g. qwen3:4b"
        case "mlx": return "Model name or folder loaded by mlx_lm.server"
        case "omp": return "provider/model, e.g. ollama/qwen3:4b · older Ollama needs a chat-completions provider"
        case "pi": return "Model id from your models.json, e.g. qwen3:4b"
        case "freebuff": return "Free model id from /model, e.g. deepseek-v4.1-flash · empty uses the CLI default"
        default: return "Model name the harness expects"
        }
    }

    static let all: [HarnessPreset] = [
        HarnessPreset(
            id: "ollama",
            name: "Ollama",
            maker: "Ollama",
            summary: "Native /api/chat with streaming NDJSON. Loaded models stay in memory via keep_alive.",
            transport: .http,
            format: .ollama,
            defaultBaseURL: "http://127.0.0.1:11434",
            defaultModel: "",
            executable: nil,
            install: "brew install ollama    # or ollama.com/download",
            docs: URL(string: "https://docs.ollama.com/api/chat")!,
            keychainAccount: nil,
            isCloud: false,
            symbol: "shippingbox.fill",
            accentHex: 0x1FE8C6
        ),
        HarnessPreset(
            id: "mlx", name: "MLX", maker: "Apple",
            summary: "mlx_lm.server on Apple Silicon. OpenAI-compatible SSE at 127.0.0.1:8081.",
            transport: .http, format: .openAI, defaultBaseURL: "http://127.0.0.1:8081",
            defaultModel: "mlx", executable: "mlx_lm.server",
            install: "pip3 install mlx-lm\nmlx_lm.server --model quantilimited/rune-2 --port 8081",
            docs: URL(string: "https://github.com/ml-explore/mlx-lm")!,
            keychainAccount: nil, isCloud: false, symbol: "sparkles", accentHex: 0x25C2F4
        ),
        HarnessPreset(
            id: "strata",
            name: "Strata",
            maker: "Niko1221",
            summary: "Local Qwen engine. Quanti AI talks to its OpenAI-compatible server at 127.0.0.1:8080.",
            transport: .http,
            format: .openAI,
            defaultBaseURL: "http://127.0.0.1:8080",
            defaultModel: "strata",
            executable: "strata",
            install: "strata launch --family qwen --model q2_0 --context 32k --yes --no-tui",
            docs: URL(string: "https://github.com/Niko1221/Strata")!,
            keychainAccount: nil,
            isCloud: false,
            symbol: "square.stack.3d.up.fill",
            accentHex: 0x2EC4F1
        ),
        HarnessPreset(
            id: "deepseek-harness",
            name: "DeepSeek Harness",
            maker: "DeepSeek",
            summary: "Official dsh agent harness, run headlessly per prompt and streamed as NDJSON events.",
            transport: .cli,
            format: .dshNDJSON,
            defaultBaseURL: "",
            defaultModel: "",
            executable: "dsh",
            install: "npm install -g @deepseek-ai/dsh@latest\ndsh plugin --profile headless add @deepseek-ai/dsh-llm-pi-ai@next\n# declare a provider route in ~/.dsh/settings.yaml, then run headless --help",
            docs: URL(string: "https://github.com/deepseek-ai/deepseek-harness")!,
            keychainAccount: "deepseek-dsh",
            isCloud: false,
            symbol: "hammer.fill",
            accentHex: 0x8B5CF6
        ),
        HarnessPreset(
            id: "deepseek",
            name: "DeepSeek API",
            maker: "DeepSeek",
            summary: "Hosted V4 models over the OpenAI-compatible chat endpoint. Requests leave this Mac.",
            transport: .http,
            format: .openAI,
            defaultBaseURL: "https://api.deepseek.com",
            defaultModel: "deepseek-flash",
            executable: nil,
            install: "Create a key at platform.deepseek.com and paste it below.",
            docs: URL(string: "https://api-docs.deepseek.com/")!,
            keychainAccount: "deepseek-api",
            isCloud: true,
            symbol: "cloud.fill",
            accentHex: 0x4D6BFE
        ),
        HarnessPreset(
            id: "freebuff",
            name: "FreeBuff",
            maker: "FreeBuff",
            summary: "The free unlimited coding agent, run headlessly per prompt (freebuff -p). Free models funded by ads; sign in once from the terminal.",
            transport: .cli,
            format: .plainText,
            defaultBaseURL: "",
            defaultModel: "",
            executable: "freebuff",
            install: "npm install -g freebuff\nfreebuff        # first run opens FreeBuff sign-in\n/model          # pick the free model inside the CLI",
            docs: URL(string: "https://freebuff.com/code")!,
            keychainAccount: nil,
            isCloud: true,
            symbol: "paperplane.fill",
            accentHex: 0x14B8A6
        ),
        HarnessPreset(
            id: "pi",
            name: "Pi",
            maker: "pi.dev",
            summary: "The pi coding agent. Quanti AI runs pi --mode json and renders its text deltas.",
            transport: .cli,
            format: .piJSONL,
            defaultBaseURL: "",
            defaultModel: "",
            executable: "pi",
            install: "curl -fsSL https://pi.dev/install.sh | sh\n# add a provider in ~/.pi/agent/models.json, then check: pi --version",
            docs: URL(string: "https://pi.dev/docs/latest/cli")!,
            keychainAccount: nil,
            isCloud: false,
            symbol: "terminal.fill",
            accentHex: 0xEC4899
        ),
        HarnessPreset(
            id: "omp",
            name: "oh-my-pi",
            maker: "oh-my-pi",
            summary: "The omp agent harness (not the same tool as pi). Runs omp -p and streams its stdout.",
            transport: .cli,
            format: .plainText,
            defaultBaseURL: "",
            defaultModel: "",
            executable: "omp",
            install: "curl -fsSL https://omp.sh/install | sh\n# omp models lists providers; omp models ollama shows local tags",
            docs: URL(string: "https://github.com/can1357/oh-my-pi")!,
            keychainAccount: nil,
            isCloud: false,
            symbol: "terminal",
            accentHex: 0xF59E0B
        ),
        HarnessPreset(
            id: "llamacpp",
            name: "llama.cpp",
            maker: "ggml",
            summary: "llama-server's OpenAI-compatible endpoint. Start it with the GGUF you want to load.",
            transport: .http,
            format: .openAI,
            defaultBaseURL: "http://127.0.0.1:8080",
            defaultModel: "local-model",
            executable: "llama-server",
            install: "brew install llama.cpp\nllama-server -m model.gguf --port 8080",
            docs: URL(string: "https://github.com/ggml-org/llama.cpp")!,
            keychainAccount: nil,
            isCloud: false,
            symbol: "cpu",
            accentHex: 0x2F6FF6
        ),
        HarnessPreset(
            id: "lmstudio",
            name: "LM Studio",
            maker: "LM Studio",
            summary: "Local OpenAI-compatible server. Start it from LM Studio's Developer tab.",
            transport: .http,
            format: .openAI,
            defaultBaseURL: "http://127.0.0.1:1234",
            defaultModel: "",
            executable: "lms",
            install: "brew install --cask lm-studio",
            docs: URL(string: "https://lmstudio.ai/docs/app/api")!,
            keychainAccount: nil,
            isCloud: false,
            symbol: "rectangle.stack.fill",
            accentHex: 0x22C55E
        ),
        HarnessPreset(
            id: "vllm",
            name: "vLLM",
            maker: "vLLM",
            summary: "High-throughput OpenAI-compatible server, usually on port 8000.",
            transport: .http,
            format: .openAI,
            defaultBaseURL: "http://127.0.0.1:8000",
            defaultModel: "",
            executable: nil,
            install: "pip install vllm\nvllm serve <model>",
            docs: URL(string: "https://docs.vllm.ai/")!,
            keychainAccount: nil,
            isCloud: false,
            symbol: "server.rack",
            accentHex: 0xF97316
        ),
        HarnessPreset(
            id: "custom",
            name: "OpenAI-compatible",
            maker: "Custom",
            summary: "Any server that speaks POST /v1/chat/completions with server-sent events.",
            transport: .http,
            format: .openAI,
            defaultBaseURL: "http://127.0.0.1:8080",
            defaultModel: "",
            executable: nil,
            install: "Enter the base URL, model name and optional bearer token.",
            docs: URL(string: "https://platform.openai.com/docs/api-reference/chat")!,
            keychainAccount: "custom-openai",
            isCloud: false,
            symbol: "slider.horizontal.3",
            accentHex: 0x9AA6B8
        )
    ]

    static func find(_ id: String) -> HarnessPreset? {
        all.first { $0.id == id }
    }
}

struct HarnessConfig: Codable, Equatable {
    var baseURL: String
    var model: String
    var executablePath: String
    var workingDirectory: String

    init(
        baseURL: String,
        model: String,
        executablePath: String,
        workingDirectory: String = NSHomeDirectory()
    ) {
        self.baseURL = baseURL
        self.model = model
        self.executablePath = executablePath
        self.workingDirectory = workingDirectory
    }

    init(preset: HarnessPreset) {
        self.init(
            baseURL: preset.defaultBaseURL,
            model: preset.defaultModel,
            executablePath: preset.executable ?? ""
        )
    }
}

enum HarnessStatus: Equatable {
    case unknown
    case checking
    case ready(String)
    case missing(String)
    case failed(String)

    var isReady: Bool {
        if case .ready = self { return true }
        return false
    }

    var label: String {
        switch self {
        case .unknown: return "Not checked"
        case .checking: return "Checking…"
        case .ready(let detail): return detail
        case .missing(let detail): return detail
        case .failed(let detail): return detail
        }
    }

    var tone: String {
        switch self {
        case .ready: return "ok"
        case .checking, .unknown: return "idle"
        case .missing: return "warn"
        case .failed: return "bad"
        }
    }
}

struct OllamaModel: Identifiable, Decodable, Equatable {
    let name: String
    let model: String?
    let size: Int64
    let modifiedAt: String?
    let details: OllamaDetails?

    var id: String { name }

    var parameterSize: String { details?.parameterSize ?? "—" }
    var quantization: String { details?.quantizationLevel ?? "—" }
    var family: String { details?.family ?? "—" }

    enum CodingKeys: String, CodingKey {
        case name
        case model
        case size
        case modifiedAt = "modified_at"
        case details
    }
}

struct OllamaDetails: Decodable, Equatable {
    let family: String?
    let parameterSize: String?
    let quantizationLevel: String?

    enum CodingKeys: String, CodingKey {
        case family
        case parameterSize = "parameter_size"
        case quantizationLevel = "quantization_level"
    }
}

struct OllamaLoadedModel: Identifiable, Decodable, Equatable {
    let name: String
    let size: Int64
    let sizeVRAM: Int64
    let expiresAt: String?
    let contextLength: Int?

    var id: String { name }

    enum CodingKeys: String, CodingKey {
        case name
        case size
        case sizeVRAM = "size_vram"
        case expiresAt = "expires_at"
        case contextLength = "context_length"
    }
}

struct OllamaTagsResponse: Decodable {
    let models: [OllamaModel]
}

struct OllamaPSResponse: Decodable {
    let models: [OllamaLoadedModel]
}

struct OpenAIModelsResponse: Decodable {
    struct Entry: Decodable {
        let id: String
    }
    let data: [Entry]
}
