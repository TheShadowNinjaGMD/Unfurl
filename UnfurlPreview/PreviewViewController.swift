import Cocoa
import QuickLookUI
import WebKit
import UnfurlCore

enum PreviewError: LocalizedError {
    case unsupported

    var errorDescription: String? {
        "Unfurl cannot preview this item, or its format is switched off."
    }
}

/// Quick Look entry point. Picks a renderer for the file, then shows the
/// resulting HTML in a web view with JavaScript disabled.
final class PreviewViewController: NSViewController, QLPreviewingController, WKNavigationDelegate {
    private var webView: WKWebView!
    private var pendingCompletion: ((Error?) -> Void)?

    override func loadView() {
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = false
        let web = WKWebView(frame: NSRect(x: 0, y: 0, width: 800, height: 600), configuration: configuration)
        web.navigationDelegate = self
        webView = web
        view = web
    }

    func preparePreviewOfFile(at url: URL, completionHandler handler: @escaping (Error?) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let uti = try url.resourceValues(forKeys: [.contentTypeKey]).contentType?.identifier ?? ""
                guard let html = try RendererFactory.html(for: url, uti: uti, settings: .shared) else {
                    throw PreviewError.unsupported
                }
                DispatchQueue.main.async {
                    self.pendingCompletion = handler
                    self.webView.loadHTMLString(html, baseURL: nil)
                }
            } catch {
                DispatchQueue.main.async { handler(error) }
            }
        }
    }

    // MARK: WKNavigationDelegate

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        finish(nil)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        finish(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        finish(error)
    }

    /// Stops the page navigating anywhere after the first load (e.g. links in Markdown).
    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if navigationAction.navigationType == .other || navigationAction.request.url?.fragment != nil {
            decisionHandler(.allow)
        } else {
            decisionHandler(.cancel)
        }
    }

    private func finish(_ error: Error?) {
        pendingCompletion?(error)
        pendingCompletion = nil
    }
}
