import LocalStudioCore
import SwiftUI

enum RightPanelTab: String, CaseIterable, Identifiable {
    case inspector
    case preview

    var id: String { rawValue }

    var title: String {
        switch self {
        case .inspector: return "Inspector"
        case .preview: return "Preview"
        }
    }
}

struct RightPanelHost: View {
    @Environment(\.studioTheme) private var theme
    let inspectorVisible: Bool
    let previewVisible: Bool
    let combined: Bool
    @Binding var selectedTab: RightPanelTab

    var body: some View {
        Group {
            if combined {
                VStack(spacing: 0) {
                    Picker("Panel", selection: $selectedTab) {
                        ForEach(RightPanelTab.allCases) { tab in
                            Text(tab.title).tag(tab)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .padding(10)

                    Divider()

                    switch selectedTab {
                    case .inspector:
                        InspectorPanel()
                    case .preview:
                        PreviewPanel()
                    }
                }
            } else {
                HStack(spacing: 0) {
                    if inspectorVisible {
                        InspectorPanel()
                            .frame(width: 300)
                    }
                    if inspectorVisible && previewVisible {
                        Divider()
                    }
                    if previewVisible {
                        PreviewPanel()
                    }
                }
            }
        }
        .background(theme.panelBackground)
    }
}
