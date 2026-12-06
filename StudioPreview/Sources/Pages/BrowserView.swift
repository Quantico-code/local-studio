import AppKit
import SwiftUI

struct BrowserView: View {
    @EnvironmentObject private var features: FeatureStore
    @Environment(\.studioTheme) private var theme
    @StateObject private var session = BrowserSession()
    @State private var address = "localstudio://home"
    @State private var pageWidth: CGFloat = 900

    var body: some View {
        VStack(spacing: 0) {
            header
            toolbar
            Divider().overlay(theme.hairline)
            HStack(spacing: 0) {
                BrowserWebView(features: features, session: session)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                if pageWidth >= 720 {
                    Divider().overlay(theme.hairline)
                    sidebar
                        .frame(width: 260)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.contentBackground)
        .measurePageWidth(into: $pageWidth)
        .onChange(of: features.browserAddress) { newValue in
            address = newValue
        }
        .onChange(of: features.browserRemoteAllowed) { allowed in
            if !allowed, features.browserAddress != "localstudio://home" {
                features.navigateBrowser(to: "localstudio://home")
            }
        }
        .onAppear {
            address = features.browserAddress
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text("Browser")
                    .font(theme.fonts.pageTitle)
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                Text(features.browserLoading ? "loading…" : "WKWebView · real pages")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(theme.cardBackground, in: Capsule())
                    .overlay(Capsule().strokeBorder(theme.chromeBorder, lineWidth: 1))
            }
            Text("Research inside the shell. The start page is bundled; everything else is the live web, at your Mac's normal network access.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
        }
        .padding(.horizontal, theme.spacing.lg)
        .padding(.top, theme.spacing.lg)
        .padding(.bottom, theme.spacing.sm)
    }

    private var toolbar: some View {
        HStack(spacing: 7) {
            Button { session.back() } label: {
                Image(systemName: "chevron.left")
            }
            .disabled(!session.canGoBack)
            .help("Back")

            Button { session.forward() } label: {
                Image(systemName: "chevron.right")
            }
            .disabled(!session.canGoForward)
            .help("Forward")

            Button { session.reload() } label: {
                Image(systemName: "arrow.clockwise")
            }
            .help("Reload")

            Button {
                features.navigateBrowser(to: "localstudio://home")
                address = "localstudio://home"
            } label: {
                Image(systemName: "house")
            }
            .help("Bundled start page")

            HStack(spacing: 6) {
                Image(systemName: "globe")
                    .font(.system(size: 10))
                    .foregroundStyle(theme.textTertiary)
                TextField("Address", text: $address)
                    .textFieldStyle(.plain)
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textPrimary)
                    .onSubmit { go() }
                if features.browserLoading {
                    ProgressView().controlSize(.mini)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(theme.fieldBackground, in: RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous)
                    .strokeBorder(theme.hairline, lineWidth: 1)
            )

            Button("Go") { go() }
                .controlSize(.small)
            Button {
                if let url = URL(string: features.browserAddress), url.scheme?.hasPrefix("http") == true {
                    NSWorkspace.shared.open(url)
                }
            } label: {
                Image(systemName: "safari")
            }
            .help("Open the current address in the default browser")
            .disabled(URL(string: features.browserAddress)?.scheme?.hasPrefix("http") != true)
        }
        .buttonStyle(.borderless)
        .padding(.horizontal, theme.spacing.lg)
        .padding(.bottom, 10)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    InspectorCard("Session") {
                        Text(features.browserTitle)
                            .font(theme.fonts.captionMedium)
                            .foregroundStyle(theme.textPrimary)
                            .lineLimit(2)
                        Text(features.browserAddress)
                            .font(theme.fonts.captionMono)
                            .foregroundStyle(theme.textTertiary)
                            .lineLimit(2)
                        Divider().overlay(theme.hairline)
                        ForEach(Array(features.browserLog.suffix(10).enumerated()), id: \.offset) { _, line in
                            Text(line)
                                .font(theme.fonts.captionMono)
                                .foregroundStyle(theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }

                    InspectorCard("Policy") {
                        Toggle("Allow remote pages", isOn: $features.browserRemoteAllowed)
                            .font(theme.fonts.caption)
                        Text(features.browserRemoteAllowed
                             ? "HTTP and HTTPS navigation is allowed. The start page stays local."
                             : "Only the bundled start page loads. Remote navigations are cancelled before a request leaves the Mac.")
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.textTertiary)
                            .fixedSize(horizontal: false, vertical: true)
                        Divider().overlay(theme.hairline)
                        MetricRow(label: "Cookies", value: "session only", source: .measured)
                        MetricRow(label: "Downloads", value: "off", source: .measured)
                        MetricRow(label: "JavaScript", value: "on", source: .measured)
                    }

                    Text("The web view uses a non-persistent data store, so its cookies and cache live only for this run.")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
            }
        }
        .background(theme.panelBackground)
    }

    private func go() {
        let before = features.browserAddress
        features.navigateBrowser(to: address)
        if features.browserAddress != before {
            address = features.browserAddress
        }
    }
}
