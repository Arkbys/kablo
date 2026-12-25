import SwiftUI

/// Çizim renkleri: AutoCAD model alanı ve katman renkleri
extension Color {
    static let zemin = Color(red: 0.129, green: 0.157, blue: 0.188)
    static let koyu = Color(red: 0.086, green: 0.106, blue: 0.129)
    static let izgara = Color(red: 0.173, green: 0.208, blue: 0.247)
    static let cizgi = Color(red: 0.36, green: 0.42, blue: 0.48)
    static let soluk = Color(red: 0.78, green: 0.82, blue: 0.86)
    static let kabloSari = Color(red: 1, green: 0.878, blue: 0.29)
    static let dokun = Color(red: 0.333, green: 0.89, blue: 0.91)      // değiştirilebilen her şey
    static let koruma = Color(red: 1, green: 0.5, blue: 0.5)
    static let hata = Color(red: 1, green: 0.392, blue: 0.392)
    static let uygunYesil = Color(red: 0.435, green: 0.89, blue: 0.54)
}

extension Font {
    static func cizim(_ boy: CGFloat, _ kalin: Bool = false) -> Font {
        .custom(kalin ? "SairaCondensed-SemiBold" : "SairaCondensed-Medium", size: boy, relativeTo: .body)
    }
}

/// Kareli çizim zemini
struct Izgara: View {
    var body: some View {
        Canvas { c, b in
            var p = Path()
            for x in stride(from: 26.0, to: b.width, by: 26) { p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: b.height)) }
            for y in stride(from: 26.0, to: b.height, by: 26) { p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: b.width, y: y)) }
            c.stroke(p, with: .color(.izgara), lineWidth: 1)
        }
        .background(Color.zemin)
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// Projelerde hatalı yeri işaretleyen revizyon bulutu
struct RevizyonBulutu: Shape {
    func path(in r: CGRect) -> Path {
        let k = [CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.maxX, y: r.maxY), CGPoint(x: r.minX, y: r.maxY)]
        var p = Path(); p.move(to: k[0])
        for i in 0..<4 {
            let a = k[i], b = k[(i + 1) % 4], dx = b.x - a.x, dy = b.y - a.y, boy = max(hypot(dx, dy), 1)
            let n = max(1, Int((boy / 34).rounded())), adim = boy / CGFloat(n)
            for j in 0..<n {
                let t0 = CGFloat(j) / CGFloat(n), t1 = CGFloat(j + 1) / CGFloat(n), o = (t0 + t1) / 2
                p.addQuadCurve(to: CGPoint(x: a.x + dx * t1, y: a.y + dy * t1),
                               control: CGPoint(x: a.x + dx * o + dy / boy * adim * 0.75, y: a.y + dy * o - dx / boy * adim * 0.75))
            }
        }
        return p
    }
}

struct Basilabilir: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.contentShape(Rectangle()).opacity(configuration.isPressed ? 0.5 : 1)
    }
}
