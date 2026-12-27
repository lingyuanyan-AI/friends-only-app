import SwiftUI
import WebKit

/// Shows Instagram's website and adds the filter in filter.js to it.
@MainActor
final class Browser: NSObject, ObservableObject {
    static let home = URL(string: "https://www.instagram.com/?variant=following")!

    @Published var showingSettings = false
    @Published var problem: String?
    @Published var switches = Switches.load() {
        didSet {
            switches.save()
            installFilter()
            webView.evaluateJavaScript(
                "friendsOnlyApply(\(switches.json))", in: nil, in: .defaultClient, completionHandler: nil)
        }
    }

    let webView: WKWebView

    override init() {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        // Without this, Instagram may treat the app as an unsupported browser.
        config.applicationNameForUserAgent = "Version/26.0 Mobile/15E148 Safari/604.1"
        webView = WKWebView(frame: .zero, configuration: config)
        super.init()

        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        let refresh = UIRefreshControl()
        refresh.addTarget(self, action: #selector(pulledToRefresh), for: .valueChanged)
        webView.scrollView.refreshControl = refresh

        config.userContentController.add(
            MessageRelay(browser: self), contentWorld: .defaultClient, name: "friendsOnly")
        installFilter()
        webView.load(URLRequest(url: Self.home))
    }

    /// The filter runs in its own space, separate from Instagram's code.
    private func installFilter() {
        guard let url = Bundle.main.url(forResource: "filter", withExtension: "js"),
              let filter = try? String(contentsOf: url, encoding: .utf8)
        else { fatalError("filter.js is missing from the app") }

        let content = webView.configuration.userContentController
        content.removeAllUserScripts()
        for source in ["globalThis.friendsOnlySwitches = \(switches.json);", filter] {
            content.addUserScript(WKUserScript(
                source: source, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .defaultClient))
        }
    }

    func reload() {
        problem = nil
        if webView.url == nil {
            webView.load(URLRequest(url: Self.home))
        } else {
            webView.reload()
        }
    }

    func signOut() async {
        let store = webView.configuration.websiteDataStore
        await store.removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), modifiedSince: .distantPast)
        webView.load(URLRequest(url: Self.home))
    }

    @objc private func pulledToRefresh() {
        reload()
    }

    /// Instagram and its login pages stay in the app. Everything else opens in Safari.
    private func staysInApp(_ url: URL) -> Bool {
        if url.scheme == "about" || url.scheme == "blob" { return true }
        guard url.scheme == "https", let host = url.host()?.lowercased() else { return false }
        if host == "l.instagram.com" { return false } // links that lead away from Instagram
        return ["instagram.com", "facebook.com", "meta.com"].contains { host == $0 || host.hasSuffix("." + $0) }
    }

    private func openOutside(_ url: URL) {
        // Leaves out instagram:// links, which would open the official app.
        if url.scheme == "https" || url.scheme == "http" { UIApplication.shared.open(url) }
    }

    private func finishedLoading(_ error: Error? = nil) {
        webView.scrollView.refreshControl?.endRefreshing()
        guard let error = error as NSError? else {
            problem = nil
            return
        }
        // These two only mean a page load was replaced or handed to Safari.
        let replaced = error.domain == NSURLErrorDomain && error.code == NSURLErrorCancelled
        let handedOver = error.domain == "WebKitErrorDomain" && error.code == 102
        if !replaced && !handedOver { problem = error.localizedDescription }
    }
}

extension Browser: WKNavigationDelegate {
    func webView(
        _ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
        decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = action.request.url, action.targetFrame?.isMainFrame == true, !staysInApp(url) else {
            decisionHandler(.allow)
            return
        }
        decisionHandler(.cancel)
        openOutside(url)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        finishedLoading()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        finishedLoading(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        finishedLoading(error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }
}

extension Browser: WKUIDelegate {
    /// Links that ask for a new window.
    func webView(
        _ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
        for action: WKNavigationAction, windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if let url = action.request.url {
            if staysInApp(url) { webView.load(action.request) } else { openOutside(url) }
        }
        return nil
    }

    func webView(
        _ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor () -> Void
    ) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        guard show(alert) else { return completionHandler() }
    }

    func webView(
        _ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor (Bool) -> Void
    ) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
        guard show(alert) else { return completionHandler(false) }
    }

    private func show(_ alert: UIAlertController) -> Bool {
        guard let root = webView.window?.rootViewController, root.presentedViewController == nil else { return false }
        root.present(alert, animated: true)
        return true
    }
}

/// Lets the page's "Filter" button open Settings, without keeping the browser alive forever.
private final class MessageRelay: NSObject, WKScriptMessageHandler {
    weak var browser: Browser?

    init(browser: Browser) {
        self.browser = browser
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        if message.body as? String == "settings" { browser?.showingSettings = true }
    }
}

struct BrowserView: UIViewRepresentable {
    let browser: Browser

    func makeUIView(context: Context) -> WKWebView { browser.webView }
    func updateUIView(_ view: WKWebView, context: Context) {}
}

/// What to block. The names match the settings in filter.js.
struct Switches: Codable {
    var hideFeedReels = true
    var blockSearch = true
    var blockProfiles = true

    private static let key = "switches"

    static func load() -> Switches {
        guard let data = UserDefaults.standard.data(forKey: key),
              let saved = try? JSONDecoder().decode(Switches.self, from: data)
        else { return Switches() }
        return saved
    }

    func save() {
        UserDefaults.standard.set(Data(json.utf8), forKey: Self.key)
    }

    var json: String {
        "{\"hideFeedReels\":\(hideFeedReels),\"blockSearch\":\(blockSearch),\"blockProfiles\":\(blockProfiles)}"
    }
}
