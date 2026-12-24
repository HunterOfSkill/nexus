import SwiftUI
import WebKit

/* Nexus als iPhone-App: zeigt die Web-App von GitHub Pages im Vollbild.
   Jedes Update auf GitHub ist sofort auch in der App – ein neuer Build ist nur für Änderungen an der App-Hülle nötig. */
let nexusURL = URL(string: "https://hunterofskill.github.io/nexus/")!
let nexusHost = "hunterofskill.github.io"
let nexusBG = Color(red: 0.051, green: 0.067, blue: 0.090)
/* Immer beim Server nachfragen, ob es eine neue Version gibt (sonst zeigt die App bis zu 10 Min. lang die alte) */
func freshRequest() -> URLRequest { URLRequest(url: nexusURL, cachePolicy: .reloadRevalidatingCacheData, timeoutInterval: 30) }

@main
struct NexusApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
}

struct ContentView: View {
    @StateObject private var model = WebModel()

    var body: some View {
        ZStack {
            nexusBG.ignoresSafeArea()
            NexusWebView(model: model)
                .ignoresSafeArea()
                .opacity(model.firstLoadDone ? 1 : 0)
            if !model.firstLoadDone && !model.failed {
                ProgressView().tint(.white).scaleEffect(1.3)
            }
            if model.failed {
                VStack(spacing: 16) {
                    Image(systemName: "wifi.exclamationmark")
                        .font(.system(size: 48))
                        .foregroundStyle(.white.opacity(0.8))
                    Text("Keine Verbindung")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                    Text("Nexus braucht Internet. Prüfe deine Verbindung und versuch es nochmal.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white.opacity(0.7))
                        .padding(.horizontal, 32)
                    Button("Nochmal versuchen") { model.reload() }
                        .buttonStyle(.borderedProminent)
                        .tint(.green)
                }
            }
        }
    }
}

final class WebModel: ObservableObject {
    @Published var firstLoadDone = false
    @Published var failed = false
    weak var webView: WKWebView?
    private var wentAway: Date?

    /* War die App länger als 30 Minuten im Hintergrund, beim Zurückkommen neu laden – so sind Updates gleich da */
    init() {
        NotificationCenter.default.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in
            self?.wentAway = Date()
        }
        NotificationCenter.default.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { [weak self] _ in
            guard let self = self, let t = self.wentAway else { return }
            self.wentAway = nil
            if Date().timeIntervalSince(t) > 1800 { self.webView?.load(freshRequest()) }
        }
    }

    func reload() {
        failed = false
        if let wv = webView {
            if wv.url == nil { wv.load(freshRequest()) } else { wv.reloadFromOrigin() }
        }
    }
}

struct NexusWebView: UIViewRepresentable {
    @ObservedObject var model: WebModel

    func makeCoordinator() -> Coordinator { Coordinator(model: model) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()          // Anmeldung und Daten bleiben gespeichert
        config.allowsInlineMediaPlayback = true
        config.applicationNameForUserAgent = "NexusApp/iOS"
        config.userContentController.add(context.coordinator.store, name: "nexus")   /* Premium-Kauf (StoreKit) */
        let wv = WKWebView(frame: .zero, configuration: config)
        wv.navigationDelegate = context.coordinator
        wv.uiDelegate = context.coordinator
        context.coordinator.store.webView = wv
        wv.allowsBackForwardNavigationGestures = true
        wv.isOpaque = false
        wv.backgroundColor = UIColor(red: 0.051, green: 0.067, blue: 0.090, alpha: 1)
        wv.scrollView.backgroundColor = wv.backgroundColor
        wv.scrollView.contentInsetAdjustmentBehavior = .never   // die Seite kümmert sich selbst um Notch & Home-Leiste
        model.webView = wv
        wv.load(freshRequest())
        return wv
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        let model: WebModel
        let store = NexusStore()
        init(model: WebModel) { self.model = model }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.async { self.model.firstLoadDone = true; self.model.failed = false }
        }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { fail(error) }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { fail(error) }
        private func fail(_ error: Error) {
            if (error as NSError).code == NSURLErrorCancelled { return }
            DispatchQueue.main.async { if !self.model.firstLoadDone { self.model.failed = true } }
        }

        /* Links auf andere Seiten (z. B. Knivesandtools, Wikipedia) öffnen in Safari, Nexus selbst bleibt in der App */
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = action.request.url else { return decisionHandler(.allow) }
            let scheme = url.scheme?.lowercased() ?? ""
            if ["http", "https"].contains(scheme) {
                if action.targetFrame?.isMainFrame == false || url.host == nexusHost || action.navigationType != .linkActivated {
                    return decisionHandler(.allow)
                }
            } else if ["about", "blob", "data"].contains(scheme) {
                return decisionHandler(.allow)
            }
            UIApplication.shared.open(url)
            decisionHandler(.cancel)
        }
        /* target="_blank" */
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = action.request.url {
                if url.host == nexusHost { webView.load(action.request) } else { UIApplication.shared.open(url) }
            }
            return nil
        }

        /* alert / confirm / prompt der Seite als iOS-Dialoge */
        private func top() -> UIViewController? {
            var vc = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first?.rootViewController
            while let p = vc?.presentedViewController { vc = p }
            return vc
        }
        func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
            let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
            if let t = top() { t.present(a, animated: true) } else { completionHandler() }
        }
        func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
            let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "Abbrechen", style: .cancel) { _ in completionHandler(false) })
            a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
            if let t = top() { t.present(a, animated: true) } else { completionHandler(false) }
        }
        func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
            let a = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
            a.addTextField { $0.text = defaultText }
            a.addAction(UIAlertAction(title: "Abbrechen", style: .cancel) { _ in completionHandler(nil) })
            a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(a.textFields?.first?.text) })
            if let t = top() { t.present(a, animated: true) } else { completionHandler(nil) }
        }
    }
}
