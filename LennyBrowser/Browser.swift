import SwiftUI
import WebKit
import Combine

enum Suchmaschine: String, CaseIterable, Identifiable {
    case google = "Google"
    case brave = "Brave Search"
    case duck = "DuckDuckGo"
    case ecosia = "Ecosia"

    var id: String { rawValue }

    private var basis: String {
        switch self {
        case .google: return "https://www.google.com/search"
        case .brave: return "https://search.brave.com/search"
        case .duck: return "https://duckduckgo.com/"
        case .ecosia: return "https://www.ecosia.org/search"
        }
    }

    func url(fuer text: String) -> URL? {
        var teile = URLComponents(string: basis)
        teile?.queryItems = [URLQueryItem(name: "q", value: text)]
        // URLComponents lässt "+" stehen, Suchmaschinen lesen das als Leerzeichen.
        if let q = teile?.percentEncodedQuery {
            teile?.percentEncodedQuery = q.replacingOccurrences(of: "+", with: "%2B")
        }
        return teile?.url
    }
}

enum Eingabe {
    /// Macht aus dem Text entweder eine Adresse oder eine Suche.
    static func url(aus roh: String, mit maschine: Suchmaschine) -> URL? {
        let text = roh.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        let klein = text.lowercased()
        if klein.hasPrefix("http://") || klein.hasPrefix("https://"), let url = URL(string: text), url.host != nil {
            return url
        }
        if !text.contains(where: { $0.isWhitespace }), !text.contains("@"),
           let url = URL(string: "https://" + text), let host = url.host {
            let teile = host.split(separator: ".")
            let endung = teile.last.map(String.init) ?? ""
            let istIP = teile.count == 4 && teile.allSatisfy { Int($0) != nil }
            let istDomain = teile.count >= 2 && endung.count >= 2 && endung.allSatisfy { $0.isLetter }
            if istIP { return URL(string: "http://" + text) }
            if istDomain { return url }
        }
        return maschine.url(fuer: text)
    }
}

/// Kleine Sperrliste für bekannte Werbe- und Tracking-Server.
@MainActor
enum Blocker {
    private static let server = [
        "doubleclick.net", "googlesyndication.com", "googleadservices.com", "google-analytics.com",
        "googletagmanager.com", "adnxs.com", "criteo.com", "criteo.net", "taboola.com", "outbrain.com",
        "scorecardresearch.com", "hotjar.com", "rubiconproject.com", "pubmatic.com", "openx.net",
        "amazon-adsystem.com", "adsrvr.org", "moatads.com", "smartadserver.com", "quantserve.com"
    ]
    private static var fertig: WKContentRuleList?

    static func einbauen(in controller: WKUserContentController) {
        if let fertig { controller.add(fertig); return }
        let regeln = server.map { name -> [String: Any] in
            let filter = "^https?://([^/]+\\.)?" + name.replacingOccurrences(of: ".", with: "\\.") + "[:/]"
            return ["trigger": ["url-filter": filter, "load-type": ["third-party"]], "action": ["type": "block"]]
        }
        guard let daten = try? JSONSerialization.data(withJSONObject: regeln),
              let json = String(data: daten, encoding: .utf8) else { return }
        WKContentRuleListStore.default().compileContentRuleList(forIdentifier: "lenny-1", encodedContentRuleList: json) { liste, fehler in
            guard let liste else { print("Blocker: \(String(describing: fehler))"); return }
            fertig = liste
            controller.add(liste)
        }
    }
}

struct Seite: Codable, Identifiable, Equatable {
    var id = UUID()
    var titel: String
    var url: URL
    var datum = Date()
}

/// Ein einzelner Browser-Tab.
@MainActor
final class WebTab: NSObject, ObservableObject, Identifiable {
    nonisolated let id = UUID()
    let privat: Bool
    let webView: WKWebView

    @Published var titel = "Neuer Tab"
    @Published var url: URL?
    @Published var fortschritt = 0.0
    @Published var laedt = false
    @Published var kannVor = false
    @Published var fehler: String?
    @Published var zeigtStart = true
    @Published var vorschau: UIImage?

    weak var browser: Browser?
    private var letzteURL: URL?
    private var abos = Set<AnyCancellable>()

    init(privat: Bool, konfiguration: WKWebViewConfiguration? = nil) {
        self.privat = privat
        let k = konfiguration ?? WKWebViewConfiguration()
        if konfiguration == nil {
            k.websiteDataStore = privat ? .nonPersistent() : .default()
            Blocker.einbauen(in: k.userContentController)
        }
        k.allowsInlineMediaPlayback = true
        webView = WKWebView(frame: .zero, configuration: k)
        super.init()

        webView.allowsBackForwardNavigationGestures = true
        webView.navigationDelegate = self
        webView.uiDelegate = self
        let refresh = UIRefreshControl()
        refresh.addTarget(self, action: #selector(ziehen(_:)), for: .valueChanged)
        webView.scrollView.refreshControl = refresh

        webView.publisher(for: \.title).receive(on: RunLoop.main)
            .sink { [weak self] t in if let t, !t.isEmpty { self?.titel = t } }.store(in: &abos)
        webView.publisher(for: \.url).receive(on: RunLoop.main)
            .sink { [weak self] u in if let u { self?.url = u } }.store(in: &abos)
        webView.publisher(for: \.estimatedProgress).receive(on: RunLoop.main)
            .sink { [weak self] p in self?.fortschritt = p }.store(in: &abos)
        webView.publisher(for: \.isLoading).receive(on: RunLoop.main)
            .sink { [weak self] l in self?.laedt = l }.store(in: &abos)
        webView.publisher(for: \.canGoForward).receive(on: RunLoop.main)
            .sink { [weak self] v in self?.kannVor = v }.store(in: &abos)
    }

    func oeffnen(_ ziel: URL) {
        fehler = nil
        zeigtStart = false
        letzteURL = ziel
        url = ziel
        webView.load(URLRequest(url: ziel))
    }

    func neuLaden() {
        if fehler != nil, let ziel = letzteURL { oeffnen(ziel) } else { webView.reload() }
    }

    func zurueck() {
        if fehler != nil {
            fehler = nil
            if webView.url == nil { zeigtStart = true } else { url = webView.url }
        } else if webView.canGoBack {
            webView.goBack()
        } else {
            startseite()
        }
    }

    func startseite() {
        webView.stopLoading()
        webView.pauseAllMediaPlayback()
        fehler = nil
        zeigtStart = true
    }

    func vorschauMachen() {
        guard !zeigtStart, fehler == nil, webView.bounds.width > 0 else { vorschau = nil; return }
        webView.takeSnapshot(with: nil) { [weak self] bild, _ in self?.vorschau = bild }
    }

    @objc private func ziehen(_ r: UIRefreshControl) {
        neuLaden()
        r.endRefreshing()
    }
}

extension WebTab: WKNavigationDelegate, WKUIDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor aktion: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard let ziel = aktion.request.url, let schema = ziel.scheme?.lowercased() else { return .cancel }
        if ["http", "https", "about", "blob", "data"].contains(schema) {
            if aktion.targetFrame?.isMainFrame == true, schema.hasPrefix("http") { letzteURL = ziel }
            return .allow
        }
        // Andere Apps (Telefon, Mail, App Store) nur nach echtem Antippen öffnen.
        if aktion.navigationType == .linkActivated { _ = await UIApplication.shared.open(ziel) }
        return .cancel
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        fehler = nil
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard !privat, let u = webView.url, u.scheme?.hasPrefix("http") == true else { return }
        browser?.verlaufMerken(titel: webView.title ?? "", url: u)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        zeigeFehler(error)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        zeigeFehler(error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }

    private func zeigeFehler(_ error: Error) {
        let e = error as NSError
        // Abgebrochen oder an eine andere App übergeben: kein echter Fehler.
        if e.code == NSURLErrorCancelled || (e.domain == "WebKitErrorDomain" && e.code == 102) { return }
        fehler = e.localizedDescription
    }

    // Links mit target="_blank" und window.open bekommen einen eigenen Tab.
    func webView(_ webView: WKWebView, createWebViewWith konfiguration: WKWebViewConfiguration,
                 for aktion: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard let browser else { return nil }
        let neu = WebTab(privat: privat, konfiguration: konfiguration)
        neu.zeigtStart = false
        browser.hinzufuegen(neu)
        return neu.webView
    }

    func webViewDidClose(_ webView: WKWebView) {
        browser?.schliessen(self)
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo) async {
        _ = await fragen(frame, message, knoepfe: ["OK"])
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo) async -> Bool {
        await fragen(frame, message, knoepfe: ["Abbrechen", "OK"]) != nil
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?,
                 initiatedByFrame frame: WKFrameInfo) async -> String? {
        await fragen(frame, prompt, knoepfe: ["Abbrechen", "OK"], eingabe: defaultText ?? "")
    }

    /// Zeigt ein Hinweisfenster. Ergebnis ist nil bei Abbruch, sonst der eingegebene Text.
    private func fragen(_ frame: WKFrameInfo, _ text: String, knoepfe: [String], eingabe: String? = nil) async -> String? {
        guard var oben = webView.window?.rootViewController else { return nil }
        while let naechster = oben.presentedViewController { oben = naechster }
        if oben is UIAlertController || oben.isBeingDismissed { return nil }
        return await withCheckedContinuation { weiter in
            let a = UIAlertController(title: frame.securityOrigin.host, message: text, preferredStyle: .alert)
            if let eingabe { a.addTextField { $0.text = eingabe } }
            for name in knoepfe {
                let abbruch = name == "Abbrechen"
                a.addAction(UIAlertAction(title: name, style: abbruch ? .cancel : .default) { [weak a] _ in
                    weiter.resume(returning: abbruch ? nil : (a?.textFields?.first?.text ?? ""))
                })
            }
            oben.present(a, animated: true)
        }
    }
}

/// Alle Tabs, Lesezeichen und der Verlauf.
@MainActor
final class Browser: ObservableObject {
    @Published private(set) var tabs: [WebTab] = []
    @Published var aktivID = UUID()
    @Published private(set) var lesezeichen: [Seite] = []
    @Published private(set) var verlauf: [Seite] = []

    private let speicher = UserDefaults.standard

    var aktiv: WebTab { tabs.first { $0.id == aktivID } ?? tabs[0] }

    init() {
        lesezeichen = lesen("lesezeichen")
        verlauf = lesen("verlauf")
        neuerTab()
    }

    func neuerTab(privat: Bool = false) {
        hinzufuegen(WebTab(privat: privat))
    }

    func hinzufuegen(_ tab: WebTab) {
        tab.browser = self
        tabs.append(tab)
        aktivID = tab.id
    }

    func schliessen(_ tab: WebTab) {
        guard let i = tabs.firstIndex(where: { $0.id == tab.id }) else { return }
        tab.startseite()
        if tabs.count == 1 {
            // Erst den neuen Tab anlegen, damit nie null Tabs offen sind.
            neuerTab()
            tabs.removeFirst()
            return
        }
        if tab.id == aktivID { aktivID = tabs[i == 0 ? 1 : i - 1].id }
        tabs.remove(at: i)
    }

    func istLesezeichen(_ url: URL) -> Bool {
        lesezeichen.contains { $0.url == url }
    }

    func lesezeichenUmschalten(titel: String, url: URL) {
        if istLesezeichen(url) {
            lesezeichen.removeAll { $0.url == url }
        } else {
            lesezeichen.insert(Seite(titel: titel, url: url), at: 0)
        }
        schreiben(lesezeichen, "lesezeichen")
    }

    func lesezeichenLoeschen(_ stellen: IndexSet) {
        lesezeichen.remove(atOffsets: stellen)
        schreiben(lesezeichen, "lesezeichen")
    }

    func verlaufMerken(titel: String, url: URL) {
        if verlauf.first?.url == url { return }
        verlauf.insert(Seite(titel: titel.isEmpty ? (url.host ?? "Seite") : titel, url: url), at: 0)
        if verlauf.count > 300 { verlauf.removeLast(verlauf.count - 300) }
        schreiben(verlauf, "verlauf")
    }

    func verlaufLoeschen(_ stellen: IndexSet) {
        verlauf.remove(atOffsets: stellen)
        schreiben(verlauf, "verlauf")
    }

    /// Löscht Verlauf, Cookies und Cache.
    func allesLoeschen() async {
        verlauf = []
        schreiben(verlauf, "verlauf")
        await WKWebsiteDataStore.default().removeData(
            ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), modifiedSince: .distantPast)
    }

    private func lesen(_ name: String) -> [Seite] {
        guard let daten = speicher.data(forKey: name) else { return [] }
        return (try? JSONDecoder().decode([Seite].self, from: daten)) ?? []
    }

    private func schreiben(_ seiten: [Seite], _ name: String) {
        if let daten = try? JSONEncoder().encode(seiten) { speicher.set(daten, forKey: name) }
    }
}
