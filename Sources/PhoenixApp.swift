import SwiftUI
import WebKit
import AVFoundation

// Phoenix for iPhone: a full-screen web view around the Phoenix web app.
// Video plays in the iPhone's own player (WKWebView uses AVPlayer for <video>).
let appURL = URL(string: "https://qasem1971.github.io/panda-releases/")!

@main
struct PhoenixApp: App {
    init() {
        // sound keeps playing with the silent switch on, and in Picture in Picture
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
    }
    var body: some Scene {
        WindowGroup {
            WebView().ignoresSafeArea().background(Color.black).preferredColorScheme(.dark)
        }
    }
}

struct WebView: UIViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.allowsPictureInPictureMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        cfg.websiteDataStore = .default()          // keeps the sign-in between launches
        let web = WKWebView(frame: .zero, configuration: cfg)
        web.isOpaque = false
        web.backgroundColor = .black
        web.scrollView.backgroundColor = .black
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.allowsBackForwardNavigationGestures = false
        web.navigationDelegate = context.coordinator
        web.uiDelegate = context.coordinator
        context.coordinator.web = web
        web.load(URLRequest(url: appURL, cachePolicy: .reloadRevalidatingCacheData))
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        weak var web: WKWebView?

        // links to other sites open in Safari, the app itself stays inside
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if let url = action.request.url, action.navigationType == .linkActivated, url.host != appURL.host {
                UIApplication.shared.open(url); decisionHandler(.cancel); return
            }
            decisionHandler(.allow)
        }

        // no internet / server down: show a simple retry page instead of a blank screen
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            let html = """
            <html dir="rtl"><meta name="viewport" content="width=device-width,initial-scale=1">
            <body style="background:#0a0a0b;color:#eee;font-family:-apple-system;display:grid;place-items:center;height:100vh;margin:0;text-align:center">
            <div><p style="font-size:18px">تعذّر الاتصال بالإنترنت</p>
            <button onclick="location.href='\(appURL.absoluteString)'" style="background:#f39c1f;border:0;border-radius:12px;padding:12px 28px;font-size:17px;font-weight:700">إعادة المحاولة</button></div></body></html>
            """
            webView.loadHTMLString(html, baseURL: nil)
        }

        // window.alert / confirm from the page
        func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
            let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "حسناً", style: .default) { _ in completionHandler() })
            if let t = Self.top() { t.present(a, animated: true) } else { completionHandler() }
        }
        func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
            let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "إلغاء", style: .cancel) { _ in completionHandler(false) })
            a.addAction(UIAlertAction(title: "موافق", style: .default) { _ in completionHandler(true) })
            if let t = Self.top() { t.present(a, animated: true) } else { completionHandler(false) }
        }
        static func top() -> UIViewController? {
            let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene
            var vc = scene?.windows.first(where: { $0.isKeyWindow })?.rootViewController
            while let p = vc?.presentedViewController { vc = p }
            return vc
        }
    }
}
