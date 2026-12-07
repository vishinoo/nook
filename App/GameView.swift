import SwiftUI
import WebKit
import WidgetKit

/// Hosts the game (look.html, bundled with the app, works offline) in a web view and
/// connects it to the phone: saving, and feeding the home-screen widgets.
struct GameView: UIViewRepresentable {
    func makeCoordinator() -> GameBridge { GameBridge() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        let controller = WKUserContentController()

        // Before the page runs: tell it it's inside the app and hand it the saved game.
        var boot = "window.NOOK_APP=true;"
        if let saved = NookShared.readSave(), !saved.isEmpty {
            boot += "window.NOOK_SAVE=\(saved);"
        }
        controller.addUserScript(WKUserScript(source: boot, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        controller.add(WeakHandler(context.coordinator), name: "nook")
        config.userContentController = controller
        config.allowsInlineMediaPlayback = true
        config.dataDetectorTypes = []

        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.backgroundColor = UIColor(named: "LaunchBackground")
        web.scrollView.isScrollEnabled = false
        web.scrollView.bounces = false
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.allowsLinkPreview = false
        #if DEBUG
        if #available(iOS 16.4, *) { web.isInspectable = true }
        #endif
        context.coordinator.webView = web

        if let page = Bundle.main.url(forResource: "look", withExtension: "html") {
            web.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent())
        }
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

/// Receives messages from the game and saves before the app goes to the background.
final class GameBridge: NSObject, WKScriptMessageHandler {
    weak var webView: WKWebView?
    private var lastWidgetReload = Date.distantPast

    override init() {
        super.init()
        NotificationCenter.default.addObserver(self, selector: #selector(willResign),
                                               name: UIApplication.willResignActiveNotification, object: nil)
    }

    @objc private func willResign() {
        webView?.evaluateJavaScript("window.nookSaveNow && window.nookSaveNow()")
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], body["type"] as? String == "save" else { return }
        if let state = body["state"] as? String {
            NookShared.writeSave(state)
        }
        if let widget = body["widget"] as? [String: Any] {
            saveWidget(widget)
        }
    }

    private func saveWidget(_ widget: [String: Any]) {
        for size in ["small", "medium", "large"] {
            if let dataURL = widget[size] as? String,
               let comma = dataURL.firstIndex(of: ","),
               let png = Data(base64Encoded: String(dataURL[dataURL.index(after: comma)...])) {
                try? png.write(to: NookShared.widgetImageURL(size), options: .atomic)
            }
        }
        var info = widget
        for size in ["small", "medium", "large"] { info.removeValue(forKey: size) }
        if let json = try? JSONSerialization.data(withJSONObject: info) {
            try? json.write(to: NookShared.widgetInfoURL, options: .atomic)
        }
        // iOS rations widget reloads; once a minute at most is plenty
        if Date().timeIntervalSince(lastWidgetReload) > 60 {
            lastWidgetReload = Date()
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}

/// WKUserContentController keeps a strong reference to its handlers; this breaks the cycle.
private final class WeakHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?
    init(_ target: WKScriptMessageHandler) { self.target = target }
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(controller, didReceive: message)
    }
}
