import Foundation

/// Sayı ve metin biçimleri
enum Yazi {
    private static let bicimler: [NumberFormatter] = (0...4).map { b in
        let f = NumberFormatter()
        f.locale = Locale(identifier: "tr_TR"); f.numberStyle = .decimal
        f.minimumFractionDigits = 0; f.maximumFractionDigits = b; f.roundingMode = .halfUp
        return f
    }
    static func sayi(_ v: Double, _ basamak: Int = 1) -> String { bicimler[min(max(basamak, 0), 4)].string(from: NSNumber(value: v)) ?? "\(v)" }
    static func yuzde(_ v: Double) -> String { v < 0.01 ? "%0,01’den az" : "%" + sayi(v, 2) }
    /// "12,5" ve "12.5" kabul edilir
    static func oku(_ s: String) -> Double? {
        let t = s.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard !t.isEmpty, let v = Double(t), v.isFinite else { return nil }
        return v
    }

    static func topraklama(_ s: Double) -> Double { s <= 16 ? s : s <= 35 ? 16 : Tablo.kesit.first { $0 >= s / 2 } ?? s / 2 }

    /// Kablonun piyasadaki yazılışı ve toprak notu
    static func kablo(_ tip: KabloTipi, ucFaz: Bool, _ k: Kesit) -> (ad: String, not: String) {
        let s = sayi(k.mm2), n = k.paralel, bas = n > 1 ? "\(n) × (" : "", son = n > 1 ? ")" : ""
        if tip.ortaGerilim { return ("\(bas)3×(1×\(s)/\(sayi(Tablo.ogEkran[k.sira])))\(son) mm²", "") }
        let faz = ucFaz ? 3 : 1, tek = tip.tekDamarli
        if k.mm2 <= 16 && n == 1 { return (tek ? "\(faz + 2)×(1×\(s)) mm²" : "\(faz + 2)×\(s) mm²", "Nötr ve toprak dahil.") }
        let ad = tek ? "\(faz + 1)×(1×\(s))" : "\(faz + 1)×\(s)"
        let her = n > 1 ? (tek ? "her grup için " : "her kablo için ") : ""
        return ("\(bas)\(ad)\(son) mm²", "Toprak iletkeni ayrıca \(her)\(sayi(topraklama(k.mm2))) mm² (\(tip.iletken == .aluminyum ? "kabloyla aynı malzeme" : "bakır")).")
    }

    /// "4×70" gibi, birimsiz
    static func kabloKisa(_ tip: KabloTipi, ucFaz: Bool, _ k: Kesit) -> String {
        kablo(tip, ucFaz: ucFaz, k).ad.replacingOccurrences(of: " mm²", with: "")
    }
    /// Ayrı çekilen toprak iletkeni (mm²). Kablonun içindeyse nil.
    static func ayriToprak(_ tip: KabloTipi, _ k: Kesit) -> Double? {
        tip.ortaGerilim || (k.mm2 <= 16 && k.paralel == 1) ? nil : topraklama(k.mm2)
    }

    static func yukYazisi(_ g: Girdi) -> String {
        sayi(g.yuk, 2) + " " + g.birim.ad + (g.motor ? ", motor" : "") + ", cos φ " + sayi(g.cos, 2)
    }
    static func kosul(_ g: Girdi) -> String {
        var t = "\(g.doseme.ad), \(g.sicaklik) °C"
        if g.doseme.toprakta && !g.tip.ortaGerilim { t += g.nemliToprak ? ", nemli toprak" : ", kuru toprak" }
        return t
    }

    static let dipnot = "Kablo tek başına döşenmiş kabul edilir. Ön hesap içindir."

    static func paylas(_ g: Girdi, _ s: Sonuc, baslik: String = "") -> String {
        var a = [baslik.isEmpty ? "Kablo kesit hesabı" : baslik]
        a.append("Yük: \(yukYazisi(g))")
        a.append("Hat: \(sayi(g.uzunluk)) m, \(g.tip.ortaGerilim ? "33 kV" : g.ucFaz ? "üç faz" : "tek faz")")
        a.append("Döşeme: \(kosul(g))")
        if let k = s.kesit {
            let y = kablo(g.tip, ucFaz: g.ucFazli, k)
            a.append("Kablo: \(tipAdi(g.tip)) \(y.ad)"); if !y.not.isEmpty { a.append(y.not) }
            a.append("Yük akımı: \(sayi(s.yukAkimi)) A" + (s.sigorta.map { ", sigorta: \(sayi($0)) A" } ?? ""))
            a.append("Kablo \(sayi(k.tasir, 0)) A taşır, gerilim düşümü \(yuzde(k.dusumYuzde))")
        } else { a.append("Uygun kesit yok: " + uygunDegil(s.neden)) }
        a.append(dipnot)
        return a.joined(separator: "\n")
    }
    static func paylas(_ k: KontrolGirdi, _ s: KontrolSonuc, baslik: String = "") -> String {
        let g = k.hat
        var a = [baslik.isEmpty ? "Kablo kontrolü" : baslik]
        a.append("Kablo: \(tipAdi(g.tip)) \(kablo(g.tip, ucFaz: g.ucFazli, s.kesit).ad)")
        a.append("Yük: \(yukYazisi(g)), \(sayi(g.uzunluk)) m")
        a.append("Döşeme: \(kosul(g))")
        a.append("Sonuç: " + (s.uygun ? "UYGUN" : "UYGUN DEĞİL"))
        for r in s.satirlar { a.append((r.durum == .uygun ? "✓ " : r.durum == .degil ? "✗ " : "– ") + r.aciklama) }
        a.append(dipnot)
        return a.joined(separator: "\n")
    }
    static func tipAdi(_ t: KabloTipi) -> String { t == .n2xh1 ? "N2XH" : t.ad.replacingOccurrences(of: " 33 kV", with: "") }

    static func uygunDegil(_ n: Neden) -> String {
        switch n {
        case .kisa: return "Bu kısa devre akımı en büyük kesit için de fazla."
        case .akim: return "Yük bu kablo için fazla."
        default: return "Hat bu yük için fazla uzun."
        }
    }
    static func oneri(_ n: Neden) -> String {
        switch n {
        case .kisa: return "Açma süresini kısaltın veya kısa devre akımını kontrol edin."
        case .akim: return "Başka kablo tipi veya döşeme şekli deneyin. Çok yüksek akımda bara kanalı düşünün."
        default: return "Yükü daha yakın bir panodan besleyin veya başka kablo tipi deneyin."
        }
    }

    /// "Nasıl hesaplandı?" adımları
    static func adimlar(_ g: Girdi, _ k: Kesit, gereken: Double?) -> [String] {
        let uf = g.ucFazli
        var a: [String] = []
        a.append(g.birim == .amper ? "Yük akımı doğrudan girildi: \(sayi(g.yuk)) A"
            : "Yük akımı: \(sayi(g.yuk, 2)) × 1000 / (\(uf ? "√3 × " : "")\(sayi(g.gerilim, 0)) × \(sayi(g.cos, 3))\(g.motor ? " × 0,9 verim" : "")) = \(sayi(g.yukAkimi)) A")
        var t = "Akım taşıma: \(k.paralel > 1 ? "\(k.paralel) × " : "")\(sayi(k.tabloAkimi)) A × \(sayi(k.sicaklikK, 3)) (sıcaklık)"
        if k.toprakK != 1 { t += " × \(sayi(k.toprakK, 3)) (nemli toprak)" }
        if k.paralelK != 1 { t += " × \(sayi(k.paralelK, 3)) (paralel kablo)" }
        t += " = \(sayi(k.tasir)) A."
        if let gereken { t += " Gereken en az \(sayi(gereken)) A." }
        a.append(t)
        a.append("Gerilim düşümü: \(uf ? "√3" : "2") × I × L × (R·cos φ + X·sin φ)\(k.paralel > 1 ? " / \(k.paralel)" : "") = \(sayi(k.dusumV, 2)) V. R = \(sayi(k.direnc, 4)), X = \(sayi(k.reaktans, 3)) Ω/km (işletme sıcaklığında).")
        if g.kisaDevreKesiti > 0 { a.append("Kısa devre: S ≥ I × √t / k = \(sayi(g.kisaDevreKA * 1000, 0)) × √\(sayi(g.sure)) / \(sayi(Tablo.kisaDevreK(g.tip))) = \(sayi(g.kisaDevreKesiti)) mm²") }
        a.append(g.tip.ortaGerilim ? "Akım değerleri 20,3/35 kV üretici kataloglarından alınmıştır."
            : "Akım değerleri IEC 60364-5-52’den, gerilim düşümü sınırları Elektrik İç Tesisleri Yönetmeliği m.57’den alınmıştır.")
        return a
    }
}
