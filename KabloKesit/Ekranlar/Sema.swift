import SwiftUI

/// Şemada gösterilecek her şey tek yerde hesaplanır
struct SemaVerisi {
    enum Yer { case salter, kablo }
    var kontrol: Bool
    var veri: FormVeri
    var girdi: Girdi?
    var kesit: Kesit?
    var neden: Neden?
    var gereken: Double?
    var salter: Double?
    var kontroller: [KontrolSatiri] = []
    var bulutlar: Set<Yer> = []
    var serit: (baslik: String, alt: String, uygun: Bool)?
    var paylasim: String?

    init(_ v: FormVeri, kontrol: Bool) {
        self.kontrol = kontrol; veri = v; girdi = v.girdi
        if let h = v.hata ?? (kontrol ? v.salterHatasi : nil) { serit = ("Değer eksik", h, false); return }
        guard let g = v.girdi else { return }
        if kontrol {
            guard let k = v.kontrolGirdi, let s = Hesaplayici.kontrol(k) else { return }
            kesit = s.kesit; salter = k.salter; kontroller = s.satirlar; paylasim = Yazi.paylas(k, s)
            for r in s.satirlar where r.durum == .degil { bulutlar.insert(r.baslik.hasPrefix("Şalter") ? .salter : .kablo) }
            serit = s.uygun ? ("Uygun", s.enBuyukSalter.map { "Bu kabloya en fazla \(Yazi.sayi($0)) A şalter konur." } ?? "Kablo yükü taşıyor.", true)
                : ("Uygun değil", Hesaplayici.cozum(k), false)
        } else {
            let s = Hesaplayici.kesitBul(g)
            kesit = s.kesit; neden = s.neden; salter = s.sigorta; gereken = s.gerekenAkim; paylasim = Yazi.paylas(g, s)
            if s.kesit == nil { bulutlar = [.kablo]; serit = ("Uygun kesit yok", Yazi.uygunDegil(s.neden) + " " + Yazi.oneri(s.neden), false) }
        }
    }
    var kabloAdi: String {
        guard let girdi, let kesit else { return "Kesit yok" }
        return Yazi.kabloKisa(girdi.tip, ucFaz: girdi.ucFazli, kesit)
    }
    var gerilimAdi: String { veri.tip.ortaGerilim ? "33 kV" : veri.ucFaz ? "400 V üç faz" : "230 V tek faz" }
    /// Kablodaki damar sayısı, çizgideki çentikler
    var damar: Int {
        if veri.tip.ortaGerilim { return 3 }
        let icinde = kesit.map { $0.mm2 <= 16 && $0.paralel == 1 } ?? false
        return (veri.ucFaz ? 4 : 2) + (icinde ? 1 : 0)
    }
}

private let solEn: CGFloat = 116, hatX: CGFloat = 84

struct SemaGorunumu: View {
    var s: SemaVerisi
    var ac: (Duzenle) -> Void

    var body: some View {
        VStack(spacing: 0) {
            bara
            salter
            kablo.frame(maxHeight: .infinity)
            yuk
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    // MARK: Bara

    private var bara: some View {
        VStack(alignment: .leading, spacing: 2) {
            Button { ac(.faz) } label: {
                Text(s.gerilimAdi).font(.cizim(22, true)).foregroundStyle(s.veri.tip.ortaGerilim ? Color.soluk : .dokun).frame(minHeight: 40)
            }
            .buttonStyle(Basilabilir()).disabled(s.veri.tip.ortaGerilim).accessibilityIdentifier("faz").accessibilityLabel("Gerilim, \(s.gerilimAdi)")
            ZStack(alignment: .leading) {
                Rectangle().fill(.white).frame(height: 7)
                Circle().fill(.white).frame(width: 17, height: 17).offset(x: hatX - 8.5)
            }
        }
    }

    // MARK: Şalter

    private var salter: some View {
        HStack(spacing: 0) {
            Canvas { c, b in
                let orta = b.height / 2
                cizgi(c, [(hatX, 0), (hatX, orta - 28)], .white, 3)
                cizgi(c, [(hatX - 7, orta - 35), (hatX + 7, orta - 21)], .hata, 3.5); cizgi(c, [(hatX + 7, orta - 35), (hatX - 7, orta - 21)], .hata, 3.5)
                cizgi(c, [(hatX, orta + 30), (hatX - 26, orta - 22)], .hata, 4)
                cizgi(c, [(hatX, orta + 30), (hatX, b.height)], .white, 3)
            }
            .frame(width: solEn).accessibilityHidden(true)
            Button { ac(.koruma) } label: {
                VStack(alignment: .leading, spacing: 0) {
                    Text(salterYazi).font(.cizim(46, true)).foregroundStyle(s.kontrol && !s.bulutlar.contains(.salter) ? Color.dokun : .koruma)
                    Text(s.girdi.map { "Yük akımı \(Yazi.sayi($0.yukAkimi)) A" } ?? " ").font(.cizim(19)).foregroundStyle(Color.soluk)
                    Text(kisaDevreYazi).font(.cizim(19, true)).foregroundStyle(Color.dokun)
                }
                .lineLimit(1).minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(Basilabilir()).padding(.leading, 18).padding(.vertical, s.bulutlar.contains(.salter) ? 16 : 0).accessibilityIdentifier("koruma")
        }
        .frame(height: s.bulutlar.contains(.salter) ? 138 : 112)
        .overlay { bulut(.salter) }
    }
    private var salterYazi: String {
        if s.veri.tip.ortaGerilim { return "Kesici" }
        return s.salter.map { Yazi.sayi($0) + " A" } ?? "Şalter yok"
    }
    private var kisaDevreYazi: String {
        guard let g = s.girdi, g.kisaDevreKA > 0 else { return "Kısa devre gir" }
        return "Kısa devre \(Yazi.sayi(g.kisaDevreKA)) kA, \(Yazi.sayi(g.sure)) s"
    }

    // MARK: Kablo

    private var kablo: some View {
        HStack(spacing: 0) {
            ZStack {
                Canvas { c, b in kabloCiz(c, b) }.accessibilityHidden(true)
                Button { ac(.uzunluk) } label: {
                    Text(s.veri.uzunluk + " m").font(.cizim(26, true)).foregroundStyle(Color.dokun).lineLimit(1).minimumScaleFactor(0.5)
                        .frame(width: 56, height: 48)
                }
                .buttonStyle(Basilabilir()).frame(maxWidth: .infinity, alignment: .leading).accessibilityIdentifier("uzunluk").accessibilityLabel("Uzunluk \(s.veri.uzunluk) metre")
            }
            .frame(width: solEn)
            VStack(alignment: .leading, spacing: 0) {
                Spacer(minLength: s.bulutlar.contains(.kablo) ? 24 : 4)
                Button { ac(.kablo) } label: {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(s.kabloAdi).font(.cizim(adBoyu, true)).foregroundStyle(s.kesit == nil ? Color.hata : .kabloSari).lineLimit(1).minimumScaleFactor(0.35)
                            .contentTransition(.numericText()).padding(.vertical, -adBoyu * 0.28)
                        (Text("mm² ").foregroundStyle(Color.kabloSari) + Text(s.veri.tip.ad).foregroundStyle(Color.dokun)).font(.cizim(26, true)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(Basilabilir()).accessibilityIdentifier("kablo").accessibilityLabel("\(s.veri.tip.ad) \(s.kabloAdi) mm²")
                VStack(alignment: .leading, spacing: -4) {
                    if let t = toprak { Text(t) }
                    if let k = s.kesit {
                        Text("\(Yazi.sayi(k.tasir, 0)) A taşır")
                        Text("Gerilim \(Yazi.yuzde(k.dusumYuzde)) düşer")
                    }
                }
                .font(.cizim(21)).foregroundStyle(.white).padding(.top, 2)
                Button { ac(.doseme) } label: {
                    Text(dosemeYazi).font(.cizim(21, true)).foregroundStyle(Color.dokun).multilineTextAlignment(.leading).frame(minHeight: 44)
                }
                .buttonStyle(Basilabilir()).padding(.top, 2).accessibilityIdentifier("doseme")
                Spacer(minLength: s.bulutlar.contains(.kablo) ? 20 : 2)
            }
            .padding(.leading, 18).padding(.trailing, s.bulutlar.contains(.kablo) ? 26 : 0)
        }
        .frame(minHeight: 226)
        .overlay { bulut(.kablo) }
    }
    private var adBoyu: CGFloat { s.kabloAdi.count <= 6 ? 94 : s.kabloAdi.count <= 9 ? 62 : 44 }
    private var toprak: String? {
        guard let g = s.girdi, let k = s.kesit, let t = Yazi.ayriToprak(g.tip, k) else { return nil }
        return "Toprak ayrıca \(Yazi.sayi(t)) mm²"
    }
    private var dosemeYazi: String {
        var t = "\(s.veri.doseme.ad), \(s.veri.sicaklik)\u{00A0}°C"
        if s.veri.doseme.toprakta && !s.veri.tip.ortaGerilim { t += s.veri.nemliToprak ? ", nemli toprak" : ", kuru toprak" }
        return t
    }
    private func kabloCiz(_ c: GraphicsContext, _ b: CGSize) {
        let renk: Color = s.kesit == nil ? .hata : .kabloSari
        let n = s.kesit?.paralel ?? 1, tek = 2.5 + (s.kesit?.mm2 ?? 1).squareRoot() * 1.7
        let en = min(tek, 30 / CGFloat(n) - (n > 1 ? 2.5 : 0)), toplam = en * CGFloat(n) + 2.5 * CGFloat(n - 1)
        for i in 0..<n {
            let x = hatX - toplam / 2 + en / 2 + CGFloat(i) * (en + 2.5)
            cizgi(c, [(x, 0), (x, b.height)], renk, en)
        }
        // Damar sayısı kadar çentik
        for i in 0..<s.damar {
            let y = 34 + CGFloat(i) * 11, g = max(16, toplam / 2 + 9)
            cizgi(c, [(hatX - g, y + 9), (hatX + g, y - 9)], .zemin, 6)
            cizgi(c, [(hatX - g, y + 9), (hatX + g, y - 9)], renk, 2.5)
        }
        // Uzunluk ölçüsü
        let o = b.height / 2, x: CGFloat = 28
        for y in [1, b.height - 1] { cizgi(c, [(12, y), (56, y)], .cizgi, 1.5) }
        cizgi(c, [(x, 4), (x, o - 26)], .cizgi, 1.5); cizgi(c, [(x, o + 26), (x, b.height - 4)], .cizgi, 1.5)
        for (uc, yon) in [(CGFloat(1), CGFloat(1)), (b.height - 1, -1)] {
            var p = Path(); p.move(to: CGPoint(x: x, y: uc)); p.addLine(to: CGPoint(x: x - 5, y: uc + 14 * yon)); p.addLine(to: CGPoint(x: x + 5, y: uc + 14 * yon)); p.closeSubpath()
            c.fill(p, with: .color(.cizgi))
        }
    }

    // MARK: Yük

    private var yuk: some View {
        VStack(spacing: 0) {
            HStack { Rectangle().fill(.white).frame(width: 3, height: 22).padding(.leading, hatX - 1.5); Spacer() }
            Button { ac(.yuk) } label: {
                HStack(spacing: 0) {
                    Canvas { c, b in cizgi(c, [(0, b.height), (hatX, 0)], .white, 1.5) }.frame(width: 100)
                    VStack(alignment: .leading, spacing: -8) {
                        Text("\(s.veri.yuk) \(s.veri.birim.rawValue)").font(.cizim(42, true)).foregroundStyle(Color.dokun)
                        Text(yukAciklama).font(.cizim(19)).foregroundStyle(Color.soluk)
                    }
                    .lineLimit(1).minimumScaleFactor(0.6)
                    Spacer(minLength: 0)
                }
                .frame(height: 80)
                .overlay { Rectangle().strokeBorder(.white, lineWidth: 3) }
            }
            .buttonStyle(Basilabilir()).accessibilityIdentifier("yuk").accessibilityLabel("Yük \(s.veri.yuk) \(s.veri.birim.ad)")
        }
    }
    private var yukAciklama: String {
        let c = s.veri.tur.cos.map { Yazi.sayi($0, 2) } ?? s.veri.cosElle
        return (s.veri.tur == .elle ? "" : s.veri.tur.ad + ", ") + "cos φ " + c
    }

    // MARK: Yardımcılar

    @ViewBuilder private func bulut(_ y: SemaVerisi.Yer) -> some View {
        if s.bulutlar.contains(y) {
            RevizyonBulutu().stroke(Color.hata, lineWidth: 3.5).padding(.leading, 72).padding(.trailing, 13).padding(.vertical, 13)
                .allowsHitTesting(false).transition(.opacity).accessibilityHidden(true)
        }
    }
    private func cizgi(_ c: GraphicsContext, _ n: [(CGFloat, CGFloat)], _ renk: Color, _ en: CGFloat) {
        var p = Path(); p.move(to: CGPoint(x: n[0].0, y: n[0].1)); for q in n.dropFirst() { p.addLine(to: CGPoint(x: q.0, y: q.1)) }
        c.stroke(p, with: .color(renk), lineWidth: en)
    }
}
