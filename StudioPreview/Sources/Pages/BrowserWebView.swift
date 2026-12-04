import SwiftUI
import WebKit

/// A real WKWebView. Navigation is requested through `FeatureStore`, and every
/// finish or failure is written to its session log so the side panel never
/// claims a page loaded when it did not.
struct BrowserWebView: NSViewRepresentable {
    let features: FeatureStore
    let session: BrowserSession

    func makeCoordinator() -> Coordinator {
        Coordinator(features: features, session: session)
    }

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.navigationDelegate = context.coordinator
        view.allowsBackForwardNavigationGestures = true
        session.attach(view)
        context.coordinator.load(address: features.browserAddress, in: view)
        return view
    }

    func updateNSView(_ view: WKWebView, context: Context) {
        if context.coordinator.loadedAddress != features.browserAddress {
            context.coordinator.load(address: features.browserAddress, in: view)
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        let features: FeatureStore
        let session: BrowserSession
        var loadedAddress: String?

        init(features: FeatureStore, session: BrowserSession) {
            self.features = features
            self.session = session
        }

        func load(address: String, in view: WKWebView) {
            loadedAddress = address
            if address == "localstudio://home" {
                view.loadHTMLString(BrowserHome.html, baseURL: nil)
            } else if let url = URL(string: address) {
                view.load(URLRequest(url: url))
            } else {
                features.browserFailed("\(address) is not a valid address")
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            session.refresh()
            if let url = webView.url, let scheme = url.scheme, scheme.hasPrefix("http") {
                features.browserDidLoad(title: webView.title ?? "")
                features.browserAddress = url.absoluteString
                loadedAddress = url.absoluteString
            } else {
                features.browserDidLoad(title: webView.title ?? "Local Studio · research")
                features.browserAddress = "localstudio://home"
                loadedAddress = "localstudio://home"
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            session.refresh()
            features.browserFailed(error.localizedDescription)
        }

        func webView(
            _ webView: WKWebView,
            didFailProvisionalNavigation navigation: WKNavigation!,
            withError error: Error
        ) {
            session.refresh()
            features.browserFailed(error.localizedDescription)
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let url = navigationAction.request.url,
                  let scheme = url.scheme?.lowercased() else {
                decisionHandler(.cancel)
                return
            }
            // The start page and about:blank are the only non-web documents the
            // shell loads; file:, data: and javascript: are always refused.
            if scheme == "about" {
                decisionHandler(.allow)
                return
            }
            guard scheme == "http" || scheme == "https" else {
                features.browserFailed("Blocked a \(scheme) address; only web pages can load")
                decisionHandler(.cancel)
                return
            }
            guard features.browserRemoteAllowed else {
                features.browserFailed("Remote loading is off; blocked \(url.host ?? url.absoluteString)")
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }
    }
}
