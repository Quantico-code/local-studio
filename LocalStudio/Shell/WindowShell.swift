import LocalStudioCore
import SwiftUI

struct WindowShell: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.colorScheme) private var systemColorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var page: WorkspacePage = .chat
    @State private var inspectorVisible = true
    @State private var previewVisible = false
    @State private var rightTab: RightPanelTab = .inspector
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            SidebarView(selection: $page)
                .navigationSplitViewColumnWidth(min: 220, ideal: 260, max: 320)
        } detail: {
            GeometryReader { proxy in
                let combined = combinedPanel(detailWidth: proxy.size.width)
                HStack(spacing: 0) {
                    PageRouter(page: page)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    if showsRightPanel {
                        Divider()
                        RightPanelHost(
                            inspectorVisible: inspectorVisible,
                            previewVisible: previewVisible,
                            combined: combined,
                            selectedTab: $rightTab
                        )
                        .frame(width: panelWidth(detailWidth: proxy.size.width, combined: combined))
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                    }
                }
                .animation(panelAnimation, value: showsRightPanel)
                .animation(panelAnimation, value: inspectorVisible)
                .animation(panelAnimation, value: previewVisible)
            }
            .background(theme.background)
            .navigationTitle(page.title)
            .toolbar { toolbar }
        }
        .navigationSplitViewStyle(.balanced)
        .preferredColorScheme(themeMode.colorScheme)
        .environment(\.studioTheme, theme)
    }

    private var themeMode: ThemeMode {
        environment.settings.values.appearance.theme
    }

    /// Resolved here rather than read from `\.studioTheme`: a view cannot see an
    /// environment value it installs on its own content.
    private var theme: Theme {
        Theme.resolve(mode: themeMode, system: systemColorScheme)
    }

    private var showsRightPanel: Bool {
        inspectorVisible || previewVisible
    }

    private var panelAnimation: Animation? {
        theme.motion.animation(theme.motion.standard, reduceMotion: reduceMotion)
    }

    private func combinedPanel(detailWidth: CGFloat) -> Bool {
        detailWidth < 1_240 && inspectorVisible && previewVisible
    }

    private func panelWidth(detailWidth: CGFloat, combined: Bool) -> CGFloat {
        let preferred: CGFloat
        if combined {
            preferred = 440
        } else if inspectorVisible && previewVisible {
            preferred = 720
        } else if inspectorVisible {
            preferred = 300
        } else {
            preferred = 420
        }
        let cap = max(280, detailWidth * 0.48)
        return min(preferred, cap)
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button {
                inspectorVisible.toggle()
                if inspectorVisible { rightTab = .inspector }
            } label: {
                Image(systemName: "sidebar.trailing")
            }
            .help("Toggle Inspector (Option-Command-I)")
            .keyboardShortcut("i", modifiers: [.option, .command])
            .accessibilityLabel("Toggle Inspector")

            Button {
                previewVisible.toggle()
                if previewVisible { rightTab = .preview }
            } label: {
                Image(systemName: "eye")
            }
            .help("Toggle Preview (Option-Command-P)")
            .keyboardShortcut("p", modifiers: [.option, .command])
            .accessibilityLabel("Toggle Preview")
        }
    }
}
