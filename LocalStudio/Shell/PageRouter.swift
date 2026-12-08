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
        case .models:
            ModelsView()
        case .engines:
            EnginesView()
        case .performance:
            PerformanceView()
        case .debug:
            DebugView()
        default:
            PlaceholderPage(page: page)
        }
    }
}
