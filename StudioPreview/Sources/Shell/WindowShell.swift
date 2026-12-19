import SwiftUI

struct WindowShell: View {
    @EnvironmentObject private var store: PreviewStore
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var theme: Theme {
        Theme.resolve(mode: store.themeMode, system: systemScheme)
    }

    private var showsRightPanel: Bool {
        store.inspectorVisible || store.previewVisible
    }

    var body: some View {
        GeometryReader { proxy in
            // Two independent panels need room beside the page. Below 1,700 pt
            // they share one tabbed panel, so a 1,500 pt window never ends up
            // with a narrower page than a 1,499 pt one.
            let combined = proxy.size.width < 1_700 && store.inspectorVisible && store.previewVisible
            HStack(spacing: 0) {
                SidebarView()
                    .frame(width: 258)

                Divider().overlay(theme.hairline)

                ZStack(alignment: .topLeading) {
                    // One window-wide layer so an animated palette is present
                    // behind the whole shell, not only behind the transcript.
                    AmbientBackdrop(theme: theme, intensity: 0.40)
                    HStack(spacing: 0) {
                        PageRouter(page: store.page)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                        if showsRightPanel {
                            Divider().overlay(theme.hairline)
                            RightPanelHost(combined: combined)
                                .frame(width: panelWidth(detailWidth: proxy.size.width, combined: combined))
                                .transition(.move(edge: .trailing).combined(with: .opacity))
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
            }
            .animation(panelAnimation, value: showsRightPanel)
            .animation(panelAnimation, value: combined)
            .animation(theme.motion.standard, value: store.themeMode)
        }
        .background(theme.background)
        .environment(\.studioTheme, theme)
        .preferredColorScheme(store.themeMode.colorScheme)
        .navigationTitle("Quanti AI")
        .toolbar { toolbar }
        .onAppear { store.systemScheme = systemScheme }
        .onChange(of: systemScheme) { store.systemScheme = $0 }
        .frame(minWidth: 960, minHeight: 620)
    }

    private var panelAnimation: Animation? {
        theme.motion.animation(theme.motion.standard, reduceMotion: reduceMotion)
    }

    private func panelWidth(detailWidth: CGFloat, combined: Bool) -> CGFloat {
        let preferred: CGFloat
        if combined {
            // Leave the page at least 680 pt whenever the window can afford it;
            // at the 960 pt minimum the panel shrinks to 280 instead.
            preferred = min(440, max(280, detailWidth - 680))
        } else if store.inspectorVisible && store.previewVisible {
            preferred = 720
        } else if store.inspectorVisible {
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
            themeMenu
            Button {
                withAnimation(panelAnimation) { store.toggleInspector() }
            } label: {
                Image(systemName: "rectangle.righthalf.inset.filled")
            }
            .help("Toggle Inspector (Option-Command-I)")
            .keyboardShortcut("i", modifiers: [.option, .command])

            Button {
                withAnimation(panelAnimation) { store.togglePreview() }
            } label: {
                Image(systemName: "eye")
            }
            .help("Toggle Preview (Option-Command-P)")
            .keyboardShortcut("p", modifiers: [.option, .command])
        }
    }

    private var themeMenu: some View {
        Menu {
            Section("Still") {
                ForEach(ThemeMode.allCases.filter { !$0.isAnimated }) { mode in
                    themeButton(mode)
                }
            }
            Section("Animated") {
                ForEach(ThemeMode.allCases.filter(\.isAnimated)) { mode in
                    themeButton(mode)
                }
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "paintpalette")
                    .font(.system(size: 11))
                Text(store.themeMode.title)
                    .font(.system(size: 11, weight: .medium))
            }
            .foregroundStyle(theme.textSecondary)
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .help("Change theme")
        .accessibilityLabel("Choose theme")
    }

    private func themeButton(_ mode: ThemeMode) -> some View {
        Button {
            withAnimation(theme.motion.standard) { store.themeMode = mode }
        } label: {
            if mode == store.themeMode {
                Label(mode.title, systemImage: "checkmark")
            } else {
                Text(mode.title)
            }
        }
    }
}
