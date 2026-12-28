import SwiftUI

// MARK: - Startseite

struct Startseite: View {
    let style: LennyStyle
    let privat: Bool
    let oeffnen: (URL) -> Void

    private let kacheln: [(name: String, adresse: String, kopf: Int)] = [
        ("YouTube", "https://m.youtube.com", 1),
        ("TikTok", "https://www.tiktok.com", 7),
        ("Instagram", "https://www.instagram.com", 2),
        ("Reddit", "https://www.reddit.com", 4),
        ("Wikipedia", "https://de.wikipedia.org", 8),
        ("Netflix", "https://www.netflix.com", 3),
        ("Amazon", "https://www.amazon.de", 6),
        ("Twitch", "https://m.twitch.tv", 5)
    ]

    var body: some View {
        VStack(spacing: 4) {
            TimelineView(.everyMinute) { zeit in
                Text(zeit.date, format: .dateTime.hour().minute())
                    .font(.system(size: 76, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.5)
            }
            Text(privat ? "Privat. Lenny sagt nix weiter." : style.spruch)
                .font(.headline)
            // Eine Reihe oben zum Wischen, damit das Gesicht frei bleibt.
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(kacheln, id: \.name) { k in
                        Button {
                            if let url = URL(string: k.adresse) { oeffnen(url) }
                        } label: {
                            VStack(spacing: 6) {
                                Kopf(style: .mit(id: k.kopf), size: 50)
                                Text(k.name).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                            }
                            .frame(width: 70)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(12)
            }
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 26))
            .clipShape(RoundedRectangle(cornerRadius: 26))
            .padding(.top, 10)
            Spacer(minLength: 0)
        }
        .shadow(color: .black.opacity(0.45), radius: 8)
        .foregroundStyle(.white)
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 14)
    }
}

// MARK: - Fehler und Laden

struct FehlerSeite: View {
    let style: LennyStyle
    let text: String
    let nochmal: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Kopf(style: style, size: 190).rotationEffect(.degrees(180))
            Text("Lenny hat das Internet verlegt").font(.title2.bold()).multilineTextAlignment(.center)
            Text(text).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            Button("Nochmal versuchen", action: nochmal).buttonStyle(.borderedProminent).foregroundStyle(.black)
        }
        .padding(24)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28))
        .padding(24)
    }
}

struct LadeKopf: View {
    let style: LennyStyle
    @Environment(\.accessibilityReduceMotion) private var ruhig
    @State private var dreht = false

    var body: some View {
        Kopf(style: style, size: 96)
            .rotationEffect(.degrees(dreht ? 360 : 0))
            .onAppear {
                guard !ruhig else { return }
                withAnimation(.linear(duration: 0.9).repeatForever(autoreverses: false)) { dreht = true }
            }
    }
}

// MARK: - Quatsch

/// Kleiner Kopf auf Webseiten. Ziehen verschiebt ihn, Antippen gibt einen Spruch.
struct Schwebekopf: View {
    let style: LennyStyle
    @Environment(\.accessibilityReduceMotion) private var ruhig
    @State private var ort: CGPoint?
    @State private var drehung = 0.0
    @State private var spruch: String?

    private let sprueche = [
        "Finger weg!", "Bläääh.", "Das ist mein Gesicht.", "Hör auf zu scrollen.",
        "Ich seh alles.", "Mach mal Pause.", "Kitzelt.", "Hast du nix zu tun?"
    ]

    var body: some View {
        GeometryReader { geo in
            Kopf(style: style, size: 58)
                .rotationEffect(.degrees(drehung))
                .shadow(radius: 6)
                .overlay(alignment: .topTrailing) {
                    if let spruch {
                        Text(spruch)
                            .font(.footnote.bold())
                            .foregroundStyle(.black)
                            .fixedSize()
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(.white, in: Capsule())
                            .offset(y: -42)
                    }
                }
                .position(ort ?? CGPoint(x: geo.size.width - 44, y: geo.size.height * 0.62))
                .gesture(
                    DragGesture(minimumDistance: 4, coordinateSpace: .named("flaeche"))
                        .onChanged { ort = $0.location }
                        .onEnded { wert in
                            let x = min(max(wert.location.x, 36), geo.size.width - 36)
                            let y = min(max(wert.location.y, 36), geo.size.height - 160)
                            withAnimation(ruhig ? nil : .spring(response: 0.4, dampingFraction: 0.5)) {
                                ort = CGPoint(x: x, y: y)
                            }
                        }
                )
                .onTapGesture(perform: antippen)
        }
        .coordinateSpace(name: "flaeche")
        .accessibilityHidden(true)
    }

    private func antippen() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        let neu = sprueche.randomElement()
        spruch = neu
        if !ruhig { withAnimation(.spring(response: 0.6, dampingFraction: 0.45)) { drehung += 360 } }
        Task {
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            if spruch == neu { spruch = nil }
        }
    }
}

struct LennyRegen: View {
    let fertig: () -> Void
    @State private var faellt = false

    private struct Tropfen: Identifiable {
        let id: Int
        let x = Double.random(in: 0...1)
        let groesse = Double.random(in: 40...96)
        let warten = Double.random(in: 0...1.6)
        let drehung = Double.random(in: -540...540)
        let style = LennyStyle.alle.randomElement()!
    }
    @State private var tropfen = (0..<36).map { Tropfen(id: $0) }

    var body: some View {
        GeometryReader { geo in
            ForEach(tropfen) { t in
                Kopf(style: t.style, size: t.groesse)
                    .rotationEffect(.degrees(faellt ? t.drehung : 0))
                    .position(x: t.x * geo.size.width, y: faellt ? geo.size.height + 120 : -120)
                    .animation(.easeIn(duration: 1.8).delay(t.warten), value: faellt)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .task {
            faellt = true
            try? await Task.sleep(nanoseconds: 3_600_000_000)
            fertig()
        }
    }
}

// MARK: - Tab-Übersicht

struct TabUebersicht: View {
    @EnvironmentObject var browser: Browser
    @Environment(\.dismiss) private var zu
    @AppStorage("style") private var styleID = 5

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 14)], spacing: 14) {
                    ForEach(browser.tabs) { tab in
                        TabKarte(tab: tab, style: .mit(id: styleID), aktiv: tab.id == browser.aktivID,
                                 waehlen: { browser.aktivID = tab.id; zu() },
                                 schliessen: { browser.schliessen(tab) })
                    }
                }
                .padding(16)
            }
            .background(LennyHintergrund(style: .mit(id: styleID), dunkel: 0.6))
            .navigationTitle("Tabs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Fertig") { zu() } }
                ToolbarItemGroup(placement: .primaryAction) {
                    Button { browser.neuerTab(privat: true); zu() } label: { Image(systemName: "eye.slash") }
                        .accessibilityLabel("Neuer privater Tab")
                    Button { browser.neuerTab(); zu() } label: { Image(systemName: "plus") }
                        .accessibilityLabel("Neuer Tab")
                }
            }
        }
    }
}

private struct TabKarte: View {
    @ObservedObject var tab: WebTab
    let style: LennyStyle
    let aktiv: Bool
    let waehlen: () -> Void
    let schliessen: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                if tab.privat { Image(systemName: "eye.slash").font(.caption) }
                Text(tab.zeigtStart ? "Startseite" : tab.titel).font(.caption.bold()).lineLimit(1)
                Spacer(minLength: 0)
                Button(action: schliessen) { Image(systemName: "xmark").font(.caption.bold()).frame(width: 40, height: 40) }
                    .accessibilityLabel("Tab schließen")
            }
            .padding(.leading, 12)
            Color.clear
                .frame(height: 190)
                .overlay(alignment: .top) {
                    Image(uiImage: tab.zeigtStart ? style.background : (tab.vorschau ?? style.kopf))
                        .resizable()
                        .scaledToFill()
                }
                .clipped()
                .contentShape(Rectangle())
                .onTapGesture(perform: waehlen)
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel("Tab öffnen: \(tab.zeigtStart ? "Startseite" : tab.titel)")
        }
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(aktiv ? style.accent : .clear, lineWidth: 3))
    }
}

// MARK: - Lesezeichen und Verlauf

struct SeitenListe: View {
    enum Art { case lesezeichen, verlauf }
    let art: Art

    @EnvironmentObject var browser: Browser
    @Environment(\.dismiss) private var zu
    @AppStorage("style") private var styleID = 5

    private var seiten: [Seite] { art == .lesezeichen ? browser.lesezeichen : browser.verlauf }

    var body: some View {
        NavigationStack {
            List {
                ForEach(seiten) { s in
                    Button {
                        browser.aktiv.oeffnen(s.url)
                        zu()
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(s.titel).lineLimit(1).foregroundStyle(.white)
                            Text(s.url.host ?? "").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .listRowBackground(Color.black.opacity(0.45))
                }
                .onDelete { art == .lesezeichen ? browser.lesezeichenLoeschen($0) : browser.verlaufLoeschen($0) }
            }
            .scrollContentBackground(.hidden)
            .background(LennyHintergrund(style: .mit(id: styleID), dunkel: 0.55))
            .overlay {
                if seiten.isEmpty {
                    VStack(spacing: 12) {
                        Kopf(style: .mit(id: styleID), size: 120)
                        Text(art == .lesezeichen
                             ? "Noch nichts gemerkt. Öffne eine Seite und tippe im Menü auf „Lesezeichen setzen“."
                             : "Noch kein Verlauf.")
                            .multilineTextAlignment(.center)
                    }
                    .padding(32)
                }
            }
            .navigationTitle(art == .lesezeichen ? "Lesezeichen" : "Verlauf")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fertig") { zu() } } }
        }
    }
}

// MARK: - Einstellungen

struct Einstellungen: View {
    @EnvironmentObject var browser: Browser
    @Environment(\.dismiss) private var zu
    @AppStorage("style") private var styleID = 5
    @AppStorage("suche") private var suche = Suchmaschine.google
    @AppStorage("schwebekopf") private var schwebekopf = true
    @State private var icon = UIApplication.shared.alternateIconName
    @State private var fragtLoeschen = false
    @State private var geloescht = false

    private let icons: [(name: String?, titel: String, kopf: Int)] = [
        (nil, "Classic", 5), ("IconRucksack", "Rucksack", 2), ("IconZunge", "Zunge", 1), ("IconGift", "Giftmaul", 7)
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Style") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 12)], spacing: 14) {
                        ForEach(LennyStyle.alle) { s in styleKnopf(s) }
                    }
                    .padding(.vertical, 6)
                }
                .listRowBackground(Color.black.opacity(0.45))

                Section("App-Icon") {
                    HStack {
                        ForEach(icons, id: \.titel) { i in iconKnopf(i.name, i.titel, i.kopf) }
                    }
                    .padding(.vertical, 6)
                }
                .listRowBackground(Color.black.opacity(0.45))

                Section("Browser") {
                    Picker("Suchmaschine", selection: $suche) {
                        ForEach(Suchmaschine.allCases) { Text($0.rawValue).tag($0) }
                    }
                    Toggle("Lenny schwebt über Webseiten", isOn: $schwebekopf)
                    Button(geloescht ? "Alles gelöscht" : "Verlauf und Cookies löschen", role: .destructive) { fragtLoeschen = true }
                        .disabled(geloescht)
                }
                .listRowBackground(Color.black.opacity(0.45))
            }
            .scrollContentBackground(.hidden)
            .background(LennyHintergrund(style: .mit(id: styleID), dunkel: 0.45))
            .navigationTitle("Styles & Einstellungen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fertig") { zu() } } }
            .confirmationDialog("Verlauf und Cookies löschen? Du wirst auf Webseiten abgemeldet.",
                                isPresented: $fragtLoeschen, titleVisibility: .visible) {
                Button("Löschen", role: .destructive) {
                    Task { await browser.allesLoeschen(); geloescht = true }
                }
                Button("Abbrechen", role: .cancel) {}
            }
        }
    }

    private func styleKnopf(_ s: LennyStyle) -> some View {
        Button { styleID = s.id } label: {
            VStack(spacing: 6) {
                Image(uiImage: s.background)
                    .resizable().scaledToFill()
                    .frame(width: 84, height: 130)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14)
                        .stroke(styleID == s.id ? s.accent : .white.opacity(0.15), lineWidth: styleID == s.id ? 4 : 1))
                Text(s.name).font(.caption2.bold()).lineLimit(1).minimumScaleFactor(0.8).foregroundStyle(.white)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(styleID == s.id ? .isSelected : [])
    }

    private func iconKnopf(_ name: String?, _ titel: String, _ kopf: Int) -> some View {
        Button {
            UIApplication.shared.setAlternateIconName(name) { fehler in
                Task { @MainActor in if fehler == nil { icon = name } }
            }
        } label: {
            VStack(spacing: 6) {
                Image(uiImage: LennyStyle.mit(id: kopf).kopf)
                    .resizable().scaledToFill()
                    .frame(width: 58, height: 58)
                    .clipShape(RoundedRectangle(cornerRadius: 13))
                    .overlay(RoundedRectangle(cornerRadius: 13).stroke(icon == name ? Color.white : .clear, lineWidth: 3))
                Text(titel).font(.caption2.bold()).foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(icon == name ? .isSelected : [])
    }
}
