import AVFoundation
import SwiftUI
import UIKit
import WebKit

@main
struct Jeu: App {
    init() {
        // « ambient » : respecte le bouton silencieux et laisse jouer la musique du joueur.
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
    }

    var body: some Scene {
        WindowGroup {
            Ecran()
                .ignoresSafeArea()
                .background(Color("Fond").ignoresSafeArea())
                .statusBarHidden()
                .persistentSystemOverlays(.hidden)
                .defersSystemGestures(on: .all)
        }
    }
}

struct Ecran: UIViewRepresentable {
    func makeCoordinator() -> Pont { Pont() }

    func makeUIView(context: Context) -> WKWebView {
        let c = WKWebViewConfiguration()
        c.setURLSchemeHandler(Fichiers(), forURLScheme: "croc")
        c.mediaTypesRequiringUserActionForPlayback = []
        c.allowsInlineMediaPlayback = true
        c.userContentController.add(context.coordinator, name: "croc")
        c.userContentController.addUserScript(Pont.sauvegarde())
        let v = WKWebView(frame: .zero, configuration: c)
        v.navigationDelegate = context.coordinator
        context.coordinator.vue = v
        v.isOpaque = false
        v.backgroundColor = UIColor(named: "Fond")
        v.scrollView.isScrollEnabled = false
        v.scrollView.contentInsetAdjustmentBehavior = .never
        v.allowsLinkPreview = false
        v.load(URLRequest(url: URL(string: "croc://jeu/index.html")!))
        return v
    }

    func updateUIView(_ v: WKWebView, context: Context) {}
}

/// Reçoit les messages du jeu : vibrations et copie de la sauvegarde.
final class Pont: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
    private static let cle = "sauvegarde"
    private let leger = UIImpactFeedbackGenerator(style: .light)
    private let moyen = UIImpactFeedbackGenerator(style: .medium)
    private let fort = UIImpactFeedbackGenerator(style: .heavy)
    private let annonce = UINotificationFeedbackGenerator()
    private let doux = UISelectionFeedbackGenerator()
    weak var vue: WKWebView?

    override init() {
        super.init()
        // Moteur prêt d'avance : la première vibration arrive sans retard.
        [leger, moyen, fort].forEach { $0.prepare() }
        doux.prepare()
    }

    private func frapper(_ g: UIImpactFeedbackGenerator) {
        g.impactOccurred()
        g.prepare()
    }

    /// Ouvre la feuille de partage du téléphone.
    private func partager(_ texte: String) {
        guard let vue, let ecran = vue.window?.rootViewController, ecran.presentedViewController == nil else { return }
        let f = UIActivityViewController(activityItems: [texte], applicationActivities: nil)
        f.popoverPresentationController?.sourceView = vue
        f.popoverPresentationController?.sourceRect = CGRect(x: vue.bounds.midX, y: vue.bounds.midY, width: 1, height: 1)
        ecran.present(f, animated: true)
    }

    static func sauvegarde() -> WKUserScript {
        let texte = UserDefaults.standard.string(forKey: cle) ?? "null"
        let json = (try? JSONEncoder().encode(texte)).flatMap { String(data: $0, encoding: .utf8) } ?? "\"null\""
        return WKUserScript(source: "window.crocSave=\(json)", injectionTime: .atDocumentStart, forMainFrameOnly: true)
    }

    func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
        guard let d = m.body as? [String: Any] else { return }
        if let s = d["save"] as? String { UserDefaults.standard.set(s, forKey: Self.cle) }
        if let t = d["share"] as? String { partager(t) }
        switch d["buzz"] as? String {
        case "tick":
            doux.selectionChanged()
            doux.prepare()
        case "light": frapper(leger)
        case "medium": frapper(moyen)
        case "heavy": frapper(fort)
        case "success": annonce.notificationOccurred(.success)
        default: break
        }
    }

    // Le jeu ne va jamais sur internet. Les pages d'aide et de confidentialité s'ouvrent dans Safari, si on touche le lien.
    func webView(_ v: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = a.request.url else { return decisionHandler(.cancel) }
        if a.navigationType == .linkActivated, url.scheme == "https", url.host == "aki1246.github.io" {
            UIApplication.shared.open(url)
        }
        decisionHandler(url.scheme == "croc" ? .allow : .cancel)
    }

    // iOS peut fermer la page en arrière-plan : on la relance, avec la dernière sauvegarde.
    func webViewWebContentProcessDidTerminate(_ v: WKWebView) {
        let u = v.configuration.userContentController
        u.removeAllUserScripts()
        u.addUserScript(Self.sauvegarde())
        v.reload()
    }
}

/// Sert les fichiers du jeu, rangés dans l'application.
final class Fichiers: NSObject, WKURLSchemeHandler {
    private let types = ["html": "text/html", "css": "text/css", "png": "image/png"]

    func webView(_ v: WKWebView, start t: WKURLSchemeTask) {
        guard let url = t.request.url, let type = types[url.pathExtension],
              let f = Bundle.main.url(forResource: url.lastPathComponent, withExtension: nil, subdirectory: "Jeu"),
              let d = try? Data(contentsOf: f) else {
            t.didFailWithError(URLError(.fileDoesNotExist))
            return
        }
        t.didReceive(URLResponse(url: url, mimeType: type, expectedContentLength: d.count, textEncodingName: type.hasPrefix("text") ? "utf-8" : nil))
        t.didReceive(d)
        t.didFinish()
    }

    func webView(_ v: WKWebView, stop t: WKURLSchemeTask) {}
}
