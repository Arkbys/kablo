import SwiftUI

/// Bulunan kablonun kesit resmi
struct KabloResmi: View {
    var tip: KabloTipi
    var ucFaz: Bool
    var kesit: Kesit

    var body: some View {
        Canvas { c, boyut in
            let o = min(boyut.width, boyut.height) / 200
            c.translateBy(x: (boyut.width - 200 * o) / 2, y: (boyut.height - 200 * o) / 2)
            c.scaleBy(x: o, y: o)
            if tip.ortaGerilim { ortaGerilim(c) } else { alcakGerilim(c) }
        }
        .accessibilityLabel("Kablo kesiti resmi")
    }

    private var iletken: (Color, Color) {
        tip.iletken == .aluminyum ? (renk(0xC9D1D8), renk(0x98A4AE)) : (renk(0xD07A3C), renk(0x9C5320))
    }
    private func renk(_ h: Int) -> Color { Color(red: Double(h >> 16 & 255) / 255, green: Double(h >> 8 & 255) / 255, blue: Double(h & 255) / 255) }
    private func daire(_ c: GraphicsContext, _ x: Double, _ y: Double, _ r: Double, _ k: Color) {
        c.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), with: .color(k))
    }
    /// Yedi telli iletken
    private func damar(_ c: GraphicsContext, _ x: Double, _ y: Double, _ r: Double) {
        let q = r / 3
        daire(c, x, y, r, iletken.1); daire(c, x, y, q * 0.95, iletken.0)
        for a in 0..<6 { let t = Double(a) * .pi / 3; daire(c, x + cos(t) * 2 * q * 0.97, y + sin(t) * 2 * q * 0.97, q * 0.95, iletken.0) }
    }
    private func ortaGerilim(_ c: GraphicsContext) {
        for (x, y) in [(100.0, 56.0), (58, 130), (142, 130)] {
            daire(c, x, y, 41, renk(0xA3271C)); daire(c, x, y, 35, renk(0xD07A3C)); daire(c, x, y, 32, renk(0x22282D)); daire(c, x, y, 29, renk(0xF3EFE4))
            damar(c, x, y, 12 + Double(kesit.sira) * 0.6)
        }
    }
    private func alcakGerilim(_ c: GraphicsContext) {
        var damarlar: [Color?] = ucFaz ? [renk(0x7A4A21), renk(0x1B1B1B), renk(0x8D959B)] : [renk(0x7A4A21)]
        damarlar.append(renk(0x1F78C8))
        if kesit.mm2 <= 16 && kesit.paralel == 1 { damarlar.append(nil) }   // nil: sarı-yeşil toprak
        let n = damarlar.count, r: Double = n > 4 ? 25 : n > 3 ? 28 : n > 2 ? 31 : 35
        let uzak = n > 2 ? r / sin(.pi / Double(n)) + 1 : r, ic = r * (0.42 + 0.028 * Double(kesit.sira))
        let dis = tip.tekDamarli ? 0x9AA3AA : tip == .nym ? 0xD8DCDF : tip == .n2xh ? 0xE8762C : 0x1C2125
        daire(c, 100, 100, 96, renk(dis)); daire(c, 100, 100, 86, tip.tekDamarli ? .white : renk(0xB9B2A4))
        for (i, k) in damarlar.enumerated() {
            let a = -Double.pi / 2 + Double(i) * 2 * .pi / Double(n), x = 100 + uzak * cos(a), y = 100 + uzak * sin(a)
            daire(c, x, y, r, k ?? renk(0xE8D21F))
            if k == nil {
                var p = Path(); p.addArc(center: CGPoint(x: x, y: y), radius: r, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false); p.closeSubpath()
                c.fill(p, with: .color(renk(0x2F9E44)))
            }
            damar(c, x, y, ic)
        }
    }
}
