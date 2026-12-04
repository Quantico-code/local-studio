import Combine
import WebKit

/// Owns the one web view for the Browser page so the toolbar can drive it
/// without rebuilding it. The view itself lives in `BrowserWebView`.
final class BrowserSession: ObservableObject {
    weak var webView: WKWebView?
    @Published var canGoBack = false
    @Published var canGoForward = false

    func attach(_ view: WKWebView) {
        webView = view
        refresh()
    }

    func back() {
        webView?.goBack()
    }

    func forward() {
        webView?.goForward()
    }

    func reload() {
        webView?.reload()
    }

    func refresh() {
        canGoBack = webView?.canGoBack ?? false
        canGoForward = webView?.canGoForward ?? false
    }
}
