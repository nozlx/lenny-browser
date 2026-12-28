import SwiftUI

/// Ein Style: Hintergrundbild, Kopf-Sticker, Farbe und Spruch.
struct LennyStyle: Identifiable {
    let id: Int
    let name: String
    let accent: Color
    let spruch: String

    var background: UIImage { Bilder.laden("bg\(id)") }
    var kopf: UIImage { Bilder.laden("kopf\(id)") }

    static let alle: [LennyStyle] = [
        LennyStyle(id: 5, name: "Lenny Classic", accent: Color(red: 1.00, green: 0.45, blue: 0.48), spruch: "Bläääh. Was suchst du?"),
        LennyStyle(id: 1, name: "Zunge raus", accent: Color(red: 0.96, green: 0.74, blue: 0.42), spruch: "Haare sitzen. Internet auch."),
        LennyStyle(id: 2, name: "Nachtschicht", accent: Color(red: 0.55, green: 0.75, blue: 0.85), spruch: "Ich hab nix gemacht."),
        LennyStyle(id: 3, name: "00:55 Uhr", accent: Color(red: 0.50, green: 0.60, blue: 1.00), spruch: "Warum bist du noch wach?"),
        LennyStyle(id: 4, name: "Lava Lenny", accent: Color(red: 1.00, green: 0.38, blue: 0.40), spruch: "Heiß hier drin."),
        LennyStyle(id: 6, name: "Blaue Stunde", accent: Color(red: 0.50, green: 0.70, blue: 1.00), spruch: "2 % Akku, 100 % Lenny."),
        LennyStyle(id: 7, name: "Giftmaul", accent: Color(red: 0.25, green: 0.95, blue: 0.45), spruch: "Schmeckt nach Leuchtstab."),
        LennyStyle(id: 8, name: "Zu nah dran", accent: Color(red: 1.00, green: 0.66, blue: 0.60), spruch: "Abstand? Kenn ich nicht.")
    ]

    static func mit(id: Int) -> LennyStyle {
        alle.first { $0.id == id } ?? alle[0]
    }
}

enum Bilder {
    private static let cache = NSCache<NSString, UIImage>()

    static func laden(_ name: String) -> UIImage {
        if let bild = cache.object(forKey: name as NSString) { return bild }
        guard let pfad = Bundle.main.path(forResource: name, ofType: "jpg"),
              let bild = UIImage(contentsOfFile: pfad) else { return UIImage() }
        cache.setObject(bild, forKey: name as NSString)
        return bild
    }
}

/// Runder Kopf-Sticker.
struct Kopf: View {
    let style: LennyStyle
    var size: CGFloat = 44

    var body: some View {
        Image(uiImage: style.kopf)
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay(Circle().stroke(style.accent, lineWidth: max(1.5, size / 28)))
            .accessibilityHidden(true)
    }
}

/// Bildschirmfüllender Hintergrund.
struct LennyHintergrund: View {
    let style: LennyStyle
    var dunkel: Double = 0.2
    /// Schiebt das Bild nach oben, damit die Leiste unten den Mund nicht verdeckt.
    var hoch: Double = 0

    var body: some View {
        GeometryReader { geo in
            Image(uiImage: style.background)
                .resizable()
                .scaledToFill()
                .frame(width: geo.size.width, height: geo.size.height)
                .clipped()
                .offset(y: -geo.size.height * hoch)
                .background(Color.black)
                .overlay(Color.black.opacity(dunkel))
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}
