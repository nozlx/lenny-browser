import SwiftUI
import WebKit

@main
struct LennyBrowserApp: App {
    @StateObject private var browser = Browser()

    var body: some Scene {
        WindowGroup {
            HauptAnsicht()
                .environmentObject(browser)
                .preferredColorScheme(.dark)
        }
    }
}

enum Blatt: String, Identifiable {
    case tabs, einstellungen, lesezeichen, verlauf
    var id: String { rawValue }
}

struct HauptAnsicht: View {
    @EnvironmentObject var browser: Browser
    @AppStorage("style") private var styleID = 5
    @State private var blatt: Blatt?
    @State private var regen = false

    var body: some View {
        TabAnsicht(tab: browser.aktiv, blatt: $blatt, regen: $regen)
            .id(browser.aktivID)
            .overlay { if regen { LennyRegen { regen = false } } }
            .tint(LennyStyle.mit(id: styleID).accent)
            .sheet(item: $blatt) { b in
                Group {
                    switch b {
                    case .tabs: TabUebersicht()
                    case .einstellungen: Einstellungen()
                    case .lesezeichen: SeitenListe(art: .lesezeichen)
                    case .verlauf: SeitenListe(art: .verlauf)
                    }
                }
                .environmentObject(browser)
                .tint(LennyStyle.mit(id: styleID).accent)
                .preferredColorScheme(.dark)
            }
            .onAppear(perform: startArgumente)
    }

    /// Nur für die automatischen Screenshots im Simulator.
    private func startArgumente() {
        #if targetEnvironment(simulator)
        let d = UserDefaults.standard
        if d.integer(forKey: "startStyle") > 0 { styleID = d.integer(forKey: "startStyle") }
        if let s = d.string(forKey: "oeffne"), let url = Eingabe.url(aus: s, mit: .duck) { browser.aktiv.oeffnen(url) }
        if let z = d.string(forKey: "zeige") { blatt = Blatt(rawValue: z) }
        #endif
    }
}

struct WebAnsicht: UIViewRepresentable {
    let webView: WKWebView
    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

struct TabAnsicht: View {
    @EnvironmentObject var browser: Browser
    @ObservedObject var tab: WebTab
    @Binding var blatt: Blatt?
    @Binding var regen: Bool

    @AppStorage("style") private var styleID = 5
    @AppStorage("suche") private var suche = Suchmaschine.google
    @AppStorage("schwebekopf") private var schwebekopf = true

    @State private var text = ""
    @FocusState private var tippt: Bool

    private var style: LennyStyle { .mit(id: styleID) }

    var body: some View {
        ZStack {
            LennyHintergrund(style: style, hoch: 0.07)

            VStack(spacing: 0) {
                ZStack {
                    // Die Webseite bleibt immer da, damit sie beim Wechsel nicht neu lädt.
                    WebAnsicht(webView: tab.webView)
                        .opacity(tab.zeigtStart || tab.fehler != nil ? 0 : 1)
                        .allowsHitTesting(!tab.zeigtStart && tab.fehler == nil)
                    if let fehler = tab.fehler {
                        FehlerSeite(style: style, text: fehler) { tab.neuLaden() }
                    } else if tab.zeigtStart {
                        Startseite(style: style, privat: tab.privat) { tab.oeffnen($0) }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay {
                    if tab.laedt && !tab.zeigtStart && tab.fehler == nil && tab.fortschritt < 0.7 {
                        LadeKopf(style: style).allowsHitTesting(false)
                    }
                }
                leiste
            }

            if schwebekopf && !tippt && !tab.zeigtStart { Schwebekopf(style: style) }
        }
        .onChange(of: tippt) { an in
            if an { text = tab.zeigtStart ? "" : (tab.url?.absoluteString ?? "") }
        }
    }

    private var leiste: some View {
        VStack(spacing: 8) {
            if tab.laedt && !tab.zeigtStart {
                ProgressView(value: min(max(tab.fortschritt, 0), 1))
            }
            HStack(spacing: 10) {
                Kopf(style: style, size: 32)
                ZStack(alignment: .leading) {
                    if !tippt {
                        Text(anzeige)
                            .lineLimit(1)
                            .foregroundStyle(tab.zeigtStart ? .secondary : .primary)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                    TextField("", text: $text)
                        .focused($tippt)
                        .opacity(tippt ? 1 : 0.02)
                        .keyboardType(.webSearch)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.go)
                        .onSubmit(los)
                        .accessibilityLabel("Suchen oder Adresse eingeben")
                }
                if tippt {
                    Button { tippt = false } label: { Image(systemName: "xmark.circle.fill").frame(width: 40, height: 44) }
                        .accessibilityLabel("Abbrechen")
                } else if !tab.zeigtStart {
                    Button {
                        if tab.laedt { tab.webView.stopLoading() } else { tab.neuLaden() }
                    } label: { Image(systemName: tab.laedt ? "xmark" : "arrow.clockwise").frame(width: 40, height: 44) }
                        .accessibilityLabel(tab.laedt ? "Stoppen" : "Neu laden")
                }
            }
            .padding(.horizontal, 8)
            .frame(height: 48)
            .background(.white.opacity(0.12), in: Capsule())
            .contentShape(Capsule())
            .onTapGesture { tippt = true }

            if !tippt {
                HStack {
                    knopf("chevron.left", "Zurück", aktiv: !tab.zeigtStart) { tab.zurueck() }
                    Spacer()
                    knopf("chevron.right", "Vor", aktiv: tab.kannVor && !tab.zeigtStart) { tab.webView.goForward() }
                    Spacer()
                    knopf("house.fill", "Startseite", aktiv: !tab.zeigtStart) { tab.startseite() }
                    Spacer()
                    Button {
                        tab.vorschauMachen()
                        blatt = .tabs
                    } label: {
                        Text("\(browser.tabs.count)")
                            .font(.footnote.bold())
                            .frame(width: 24, height: 24)
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(lineWidth: 2))
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Offene Tabs: \(browser.tabs.count)")
                    Spacer()
                    menue
                }
                .font(.title3)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 2)
        .background(.ultraThinMaterial)
    }

    private var menue: some View {
        Menu {
            Button { browser.neuerTab() } label: { Label("Neuer Tab", systemImage: "plus") }
            Button { browser.neuerTab(privat: true) } label: { Label("Neuer privater Tab", systemImage: "eye.slash") }
            if !tab.zeigtStart, let url = tab.url {
                Divider()
                ShareLink(item: url) { Label("Teilen", systemImage: "square.and.arrow.up") }
                Button { browser.lesezeichenUmschalten(titel: tab.titel, url: url) } label: {
                    if browser.istLesezeichen(url) {
                        Label("Lesezeichen entfernen", systemImage: "bookmark.slash")
                    } else {
                        Label("Lesezeichen setzen", systemImage: "bookmark")
                    }
                }
            }
            Divider()
            Button { blatt = .lesezeichen } label: { Label("Lesezeichen", systemImage: "book") }
            Button { blatt = .verlauf } label: { Label("Verlauf", systemImage: "clock") }
            Button { blatt = .einstellungen } label: { Label("Styles & Einstellungen", systemImage: "paintpalette") }
            Button { regen = true } label: { Label("Lenny-Regen", systemImage: "cloud.rain") }
        } label: {
            Image(systemName: "ellipsis.circle").frame(width: 44, height: 44)
        }
        .accessibilityLabel("Menü")
    }

    private func knopf(_ bild: String, _ name: String, aktiv: Bool, tun: @escaping () -> Void) -> some View {
        Button(action: tun) { Image(systemName: bild).frame(width: 44, height: 44) }
            .disabled(!aktiv)
            .accessibilityLabel(name)
    }

    private var anzeige: String {
        if tab.zeigtStart { return tab.privat ? "Privat suchen" : "Frag Lenny" }
        return tab.url?.host ?? tab.titel
    }

    private func los() {
        let ziel = Eingabe.url(aus: text, mit: suche)
        tippt = false
        if let ziel { tab.oeffnen(ziel) }
    }
}
