import AppKit
import Combine
import Foundation

/// State for the feature pages that were previously placeholders: image, video,
/// 3D, knowledge, missions, browser, connectors and skills. Media, missions and
/// knowledge are local simulations over bundled samples or files you pick; the
/// Browser page is the one surface that can load live HTTP(S) pages.
final class FeatureStore: ObservableObject {
    static let shared = FeatureStore()

    // Image
    @Published var images: [GalleryImage]
    @Published var imagePrompt = "A cold-light glacial ridge at dusk, one lone figure, cinematic title screen, wide sky"
    @Published var imageNegative = "text, watermark, logo"
    @Published var imageSteps = 28
    @Published var imageSeed = 1_284
    @Published var imageAspect = "16:9"
    @Published var imageStyle = "Cinematic"
    @Published var imageProgress: Double = 1
    @Published var imageRunning = false
    @Published var selectedImageID: UUID?
    @Published var imageGenerationSeconds: [Double] = []

    // Video
    @Published var videos: [VideoProject]
    @Published var videoPrompt = "Slow drift over a glacial ridge while aurora ribbons move, six seconds"
    @Published var videoDuration = 6.0
    @Published var videoFPS = 24
    @Published var videoProgress: Double = 1
    @Published var videoRunning = false
    @Published var selectedVideoID: UUID?
    @Published var playhead: Double = 0
    @Published var isPlaying = false

    // 3D
    @Published var meshYaw: Double = 0.6
    @Published var meshPitch: Double = -0.35
    @Published var meshZoom: Double = 1.0
    @Published var meshMaterial = "Glacial stone"
    @Published var autoOrbit = true
    @Published var blenderState = "Disconnected"

    // Knowledge
    @Published var documents: [KnowledgeDocument]
    @Published var knowledgeQuery = ""
    @Published var selectedDocID: UUID?
    @Published var knowledgeIndexProgress: Double = 1
    @Published var knowledgeIndexing = false

    // Missions
    @Published var missions: [Mission]
    @Published var selectedMissionID: UUID?

    // Connectors
    @Published var connectors: [Connector]

    // Skills
    @Published var skills: [Skill]
    @Published var selectedSkillID: UUID?

    // Browser
    @Published var browserAddress = "localstudio://home"
    @Published var browserTitle = "Local Studio · research"
    @Published var browserLoading = false
    @Published var browserRemoteAllowed = true
    @Published var browserLog: [String] = [
        "session · agent browser ready",
        "policy · remote pages allowed; can be switched off"
    ]

    var imageTimer: Timer?
    var videoTimer: Timer?
    var playbackTimer: Timer?
    var missionTimer: Timer?
    var missionTimerID: UUID?
    var knowledgeTimer: Timer?

    var selectedImage: GalleryImage? {
        images.first { $0.id == selectedImageID }
    }

    var selectedDocument: KnowledgeDocument? {
        documents.first { $0.id == selectedDocID }
    }

    var selectedMission: Mission? {
        missions.first { $0.id == selectedMissionID }
    }

    /// Derived from the selected plan, so a background mission reaching its gate
    /// never puts an approval banner over a different mission.
    var missionApprovalPending: Bool {
        selectedMission?.steps.contains { $0.status == .blocking } ?? false
    }

    var selectedVideo: VideoProject? {
        videos.first { $0.id == selectedVideoID }
    }

    var selectedSkill: Skill? {
        skills.first { $0.id == selectedSkillID }
    }

    init() {
        let firstImage = Date().addingTimeInterval(-900)
        let imageList: [GalleryImage] = [
            GalleryImage(
                id: UUID(),
                prompt: "A cold-light glacial ridge at dusk, one lone figure, cinematic title screen",
                seed: 1_284,
                steps: 28,
                aspect: "16:9",
                style: "Cinematic",
                negative: "text, watermark, logo",
                asset: "image-ridge",
                createdAt: firstImage
            ),
            GalleryImage(
                id: UUID(),
                prompt: "Arctic spirit fox of ice and snow, glowing cyan eyes, concept sheet",
                seed: 77_210,
                steps: 32,
                aspect: "1:1",
                style: "Painterly",
                negative: "text, watermark, logo",
                asset: "image-spirit",
                createdAt: firstImage.addingTimeInterval(320)
            ),
            GalleryImage(
                id: UUID(),
                prompt: "Glacial stone texture with frost veins, seamless material study",
                seed: 5_402,
                steps: 24,
                aspect: "1:1",
                style: "Material",
                negative: "text, watermark, logo",
                asset: "image-texture",
                createdAt: firstImage.addingTimeInterval(700)
            ),
            GalleryImage(
                id: UUID(),
                prompt: "Rain-slick neon street from above, one figure with an umbrella",
                seed: 91_833,
                steps: 36,
                aspect: "16:9",
                style: "Cinematic",
                negative: "text, watermark, logo",
                asset: "image-neon",
                createdAt: firstImage.addingTimeInterval(1_400)
            )
        ]
        images = imageList
        selectedImageID = imageList.first?.id

        let frames = [
            VideoFrame(id: UUID(), asset: "image-ridge", caption: "Establish the ridge", seconds: 0),
            VideoFrame(id: UUID(), asset: "image-spirit", caption: "The figure turns", seconds: 2),
            VideoFrame(id: UUID(), asset: "image-texture", caption: "Textures settle", seconds: 4),
            VideoFrame(id: UUID(), asset: "image-neon", caption: "Cut to the city", seconds: 6)
        ]
        let videoList: [VideoProject] = [
            VideoProject(
                id: UUID(),
                title: "Cold Light · title drift",
                prompt: "Slow drift over a glacial ridge while aurora ribbons move",
                duration: 6,
                fps: 24,
                frames: frames
            ),
            VideoProject(
                id: UUID(),
                title: "Neon street · establishing shot",
                prompt: "Rain-slick street, slow crane down, magenta signs",
                duration: 4,
                fps: 24,
                frames: Array(frames.dropFirst(2)) + [frames[1]]
            )
        ]
        videos = videoList
        selectedVideoID = videoList.first?.id

        let brief = """
        The title screen should feel like standing at the edge of a cold world. \
        One ridge, one figure, a sky with room for the title. The camera drifts \
        two pixels a second; nothing else moves. Type sits on the third line, \
        tracked tight, with the subtitle one step down in secondary text.
        """
        let tokens = """
        The design tokens live in one Theme value. Surfaces, text, accent and \
        corner radii resolve together; a view never names a palette. Lit themes \
        add a Character with a chrome finish, an energy and a tempo, which is \
        why the composer and cards change their borders between themes.
        """
        let licence = """
        Qwen Community License 1.0 permits commercial use subject to the \
        conditions on large commercial services. Read the licence before \
        distributing a hosted service. Redistribution must include the notice.
        """
        let documentList: [KnowledgeDocument] = [
            KnowledgeDocument(
                id: UUID(),
                name: "Title screen brief.md",
                kind: "Markdown",
                pages: 3,
                bytes: 4_820,
                chunks: [
                    KnowledgeChunk(id: UUID(), heading: "Feeling", page: 1, text: brief),
                    KnowledgeChunk(id: UUID(), heading: "Type", page: 2, text: "Title at 64–72 pt, tracking tight, sitting on the third line. One caption, nothing else."),
                    KnowledgeChunk(id: UUID(), heading: "Acceptance", page: 3, text: "At 1280×800 the figure reads at one-ninth frame height and the title never crosses the ridge.")
                ],
                indexed: true,
                progress: 1
            ),
            KnowledgeDocument(
                id: UUID(),
                name: "Design tokens.md",
                kind: "Markdown",
                pages: 2,
                bytes: 2_104,
                chunks: [
                    KnowledgeChunk(id: UUID(), heading: "Tokens", page: 1, text: tokens)
                ],
                indexed: true,
                progress: 1
            ),
            KnowledgeDocument(
                id: UUID(),
                name: "Qwen licence.txt",
                kind: "Text",
                pages: 6,
                bytes: 11_940,
                chunks: [
                    KnowledgeChunk(id: UUID(), heading: "Commercial use", page: 2, text: licence)
                ],
                indexed: true,
                progress: 1
            ),
            KnowledgeDocument(
                id: UUID(),
                name: "Reference board",
                kind: "Images",
                pages: 1,
                bytes: 8_400_000,
                chunks: [
                    KnowledgeChunk(id: UUID(), heading: "Cold light", page: 1, text: "Twelve references: four glaciers, three night ridges, two aurora studies, three material plates.")
                ],
                indexed: false,
                progress: 0.35
            )
        ]
        documents = documentList
        selectedDocID = documentList.first?.id

        let missionList: [Mission] = [
            Mission(
                id: UUID(),
                title: "Title screen, first playable",
                goal: "Ship a cold-light title screen with a real start button and a measured 60 fps idle.",
                steps: [
                    MissionStep(id: UUID(), title: "Gather references", detail: "Twelve cold-light plates with sources.", status: .done, requiresApproval: false),
                    MissionStep(id: UUID(), title: "Write the direction", detail: "Palette, silhouette and type rules.", status: .done, requiresApproval: false),
                    MissionStep(id: UUID(), title: "Concept the key frame", detail: "One ridge, one figure, room for the title.", status: .running, requiresApproval: false),
                    MissionStep(id: UUID(), title: "Approve the direction", detail: "A human signs off before geometry starts.", status: .queued, requiresApproval: true),
                    MissionStep(id: UUID(), title: "Build the scene", detail: "Blockout, shader and the idle drift.", status: .queued, requiresApproval: false),
                    MissionStep(id: UUID(), title: "Measure and review", detail: "Frame time, legibility and the acceptance check.", status: .queued, requiresApproval: false)
                ],
                tokens: 12_480,
                started: firstImage.addingTimeInterval(240),
                state: .running
            ),
            Mission(
                id: UUID(),
                title: "Agent workspace clean-up",
                goal: "Remove stale jobs and write a handoff note that names every open dependency.",
                steps: [
                    MissionStep(id: UUID(), title: "Inventory artifacts", detail: "List what each role wrote.", status: .done, requiresApproval: false),
                    MissionStep(id: UUID(), title: "Write the handoff", detail: "One page, dependencies first.", status: .done, requiresApproval: false),
                    MissionStep(id: UUID(), title: "Archive the rest", detail: "Move finished briefs into the archive.", status: .done, requiresApproval: false)
                ],
                tokens: 3_940,
                started: firstImage.addingTimeInterval(-3_000),
                state: .complete
            )
        ]
        missions = missionList
        selectedMissionID = missionList.first?.id

        connectors = [
            Connector(
                id: UUID(),
                name: "Filesystem",
                symbol: "folder",
                summary: "Read granted folders and write inside the agent workspace.",
                connected: true,
                tools: [
                    ConnectorTool(id: UUID(), name: "list_folder", risk: .read, allowed: true),
                    ConnectorTool(id: UUID(), name: "read_file", risk: .read, allowed: true),
                    ConnectorTool(id: UUID(), name: "write_file", risk: .write, allowed: false)
                ]
            ),
            Connector(
                id: UUID(),
                name: "Blender",
                symbol: "cube.transparent",
                summary: "Inspect the open scene and import a reviewed mesh.",
                connected: false,
                tools: [
                    ConnectorTool(id: UUID(), name: "scene_summary", risk: .read, allowed: true),
                    ConnectorTool(id: UUID(), name: "import_mesh", risk: .write, allowed: false)
                ]
            ),
            Connector(
                id: UUID(),
                name: "Git",
                symbol: "arrow.triangle.branch",
                summary: "Read status and diffs; commits always require approval.",
                connected: true,
                tools: [
                    ConnectorTool(id: UUID(), name: "status", risk: .read, allowed: true),
                    ConnectorTool(id: UUID(), name: "diff", risk: .read, allowed: true),
                    ConnectorTool(id: UUID(), name: "commit", risk: .write, allowed: false)
                ]
            ),
            Connector(
                id: UUID(),
                name: "Shell",
                symbol: "terminal",
                summary: "Run an allow-listed command in the project sandbox.",
                connected: false,
                tools: [
                    ConnectorTool(id: UUID(), name: "run_command", risk: .execute, allowed: false)
                ]
            )
        ]

        let skillList: [Skill] = [
            Skill(
                id: UUID(),
                name: "Cold-light art direction",
                trigger: "When planning a title screen or key art for the exploration game",
                instructions: "Keep the palette between 0x081318 and 0x12232C. One warm accent only. Name the silhouette before the material. Reject any direction that needs more than one illustration.",
                symbol: "paintpalette.fill",
                enabled: true,
                uses: 14
            ),
            Skill(
                id: UUID(),
                name: "GGUF fit check",
                trigger: "When a model or variant is about to be loaded",
                instructions: "Separate download, resident and headroom. Use the measured memory figure, label every estimate, and never promise tokens per second without a measurement.",
                symbol: "cube.box",
                enabled: true,
                uses: 9
            ),
            Skill(
                id: UUID(),
                name: "Blender blockout",
                trigger: "When a 3D job starts",
                instructions: "Block the silhouette at 512 triangles first. No materials until the silhouette is approved. Name the polygon budget in the handoff.",
                symbol: "cube.transparent",
                enabled: false,
                uses: 3
            ),
            Skill(
                id: UUID(),
                name: "Release notes",
                trigger: "When a build is ready to hand over",
                instructions: "List what changed, what was checked and what was not. Never describe an unrun check as passing.",
                symbol: "doc.text",
                enabled: true,
                uses: 21
            )
        ]
        skills = skillList
        selectedSkillID = skillList.first?.id
    }
}
