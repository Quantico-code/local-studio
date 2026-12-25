import SwiftUI

struct PageRouter: View {
    let page: WorkspacePage

    var body: some View {
        switch page {
        case .chat:
            ChatView()
        case .agents:
            AgentsView()
        case .forge:
            ForgePage()
        case .qcib:
            BenchmarkView()
        case .models:
            ModelsView()
        case .image:
            ImageStudioView()
        case .video:
            VideoStudioView()
        case .threeD:
            ThreeDView()
        case .knowledge:
            KnowledgeView()
        case .missions:
            MissionsView()
        case .browser:
            BrowserView()
        case .connectors:
            ConnectorsView()
        case .skills:
            SkillsView()
        case .engines:
            EnginesView()
        case .performance:
            PerformanceView()
        case .help:
            HelpView()
        case .debug:
            DebugView()
        }
    }
}
