import SwiftUI

struct PageRouter: View {
    let page: WorkspacePage

    var body: some View {
        switch page {
        case .chat:
            ChatHomeView()
        case .debug:
            DebugView()
        default:
            PlaceholderPage(page: page)
        }
    }
}
