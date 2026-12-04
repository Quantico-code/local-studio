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
    @EnvironmentObject private var store: PreviewStore
    @Environment(\.studioTheme) private var theme
    let combined: Bool
    @State private var tab: RightPanelTab = .inspector

    var body: some View {
        Group {
            if combined {
                VStack(spacing: 0) {
                    Picker("Panel", selection: $tab) {
                        ForEach(RightPanelTab.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .padding(10)

                    Divider().overlay(theme.hairline)

                    switch tab {
                    case .inspector:
                        InspectorPanel()
                    case .preview:
                        PreviewPanel()
                    }
                }
            } else {
                HStack(spacing: 0) {
                    if store.inspectorVisible {
                        InspectorPanel()
                            .frame(width: 300)
                    }
                    if store.inspectorVisible && store.previewVisible {
                        Divider().overlay(theme.hairline)
                    }
                    if store.previewVisible {
                        PreviewPanel()
                    }
                }
            }
        }
        .background(theme.panelBackground.opacity(theme.isLit ? 0.92 : 1))
    }
}
