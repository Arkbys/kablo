import Foundation

/// Ekranda girilen değerler. Sayılar yazıldığı gibi metin olarak tutulur.
struct FormVeri: Codable, Equatable {
    var tip: KabloTipi = .nyy
    var ucFaz = true
    var yuk = "45"
    var birim: YukBirimi = .kw
    var tur: YukTuru = .karisik
    var cosElle = "0,85"
    var besleme: Besleme = .motor
    var uzunluk = "50"
    var doseme: Doseme = .e
    var sicaklik = 30
    var nemliToprak = false
    var kisaDevre = ""
    var sure = 0.1
    var nhSigorta = false
    // Yalnızca kontrol ekranı
    var mm2 = 16.0
    var paralel = 1
    var salter = "80"

    static let sureler = [0.1, 0.2, 0.5, 1.0]

    /// Eksik ya da yanlış girilen ilk değer
    var hata: String? {
        guard let y = Yazi.oku(yuk), y > 0 else { return "Yükü sayı olarak girin." }
        guard let u = Yazi.oku(uzunluk), u > 0 else { return "Uzunluğu sayı olarak girin." }
        if tur == .elle { guard let c = Yazi.oku(cosElle), c > 0, c <= 1 else { return "cos φ 0 ile 1 arasında olmalı." } }
        if !bos(kisaDevre) { guard let k = Yazi.oku(kisaDevre), k >= 0 else { return "Kısa devre akımını sayı olarak girin." } }
        return nil
    }
    var salterHatasi: String? {
        if tip.ortaGerilim || bos(salter) { return nil }
        guard let s = Yazi.oku(salter), s > 0 else { return "Şalteri sayı olarak girin." }
        return nil
    }
    private func bos(_ s: String) -> Bool { s.trimmingCharacters(in: .whitespaces).isEmpty }

    var girdi: Girdi? {
        guard hata == nil, let y = Yazi.oku(yuk), let u = Yazi.oku(uzunluk) else { return nil }
        return Girdi(tip: tip, ucFaz: ucFaz, birim: birim, yuk: y, cos: tur.cos ?? Yazi.oku(cosElle) ?? 0.9, motor: tur == .motor,
                     besleme: besleme, uzunluk: u, doseme: doseme, sicaklik: sicaklik, nemliToprak: nemliToprak,
                     kisaDevreKA: Yazi.oku(kisaDevre) ?? 0, sure: sure, nhSigorta: nhSigorta)
    }
    var kontrolGirdi: KontrolGirdi? {
        guard let girdi, salterHatasi == nil else { return nil }
        return KontrolGirdi(hat: girdi, mm2: mm2, paralel: paralel, salter: tip.ortaGerilim ? nil : Yazi.oku(salter))
    }

    /// Kablo tipi ya da döşeme değişince uymayan seçimleri düzeltir
    mutating func uyumla(onceki: FormVeri) {
        if !tip.dosemeler.contains(doseme) { doseme = tip.dosemeler[0] }
        if doseme.toprakta != onceki.doseme.toprakta { sicaklik = doseme.toprakta ? 20 : 30 }
        if tip.ortaGerilim != onceki.tip.ortaGerilim {
            kisaDevre = tip.ortaGerilim ? "16" : ""
            sure = tip.ortaGerilim ? 1 : 0.1
        }
        if !tip.kesitler.contains(mm2) { mm2 = tip.kesitler.first { $0 >= mm2 } ?? tip.kesitler.last! }
    }
}

struct Kayit: Codable, Identifiable, Equatable {
    enum Tur: String, Codable { case kesit, kontrol }
    var id = UUID()
    var tarih = Date()
    var proje: String
    var hat: String
    var tur: Tur
    var veri: FormVeri

    var baslik: String { [proje, hat].filter { !$0.isEmpty }.joined(separator: ", ") }

    /// Listede görünen kısa sonuç
    var ozet: (metin: String, uygun: Bool) {
        switch tur {
        case .kesit:
            guard let g = veri.girdi else { return ("Değer eksik", false) }
            guard let k = Hesaplayici.kesitBul(g).kesit else { return ("Uygun kesit yok", false) }
            return (Yazi.tipAdi(g.tip) + " " + Yazi.kablo(g.tip, ucFaz: g.ucFazli, k).ad, true)
        case .kontrol:
            guard let k = veri.kontrolGirdi, let s = Hesaplayici.kontrol(k) else { return ("Değer eksik", false) }
            return (Yazi.tipAdi(k.hat.tip) + " " + Yazi.kablo(k.hat.tip, ucFaz: k.hat.ucFazli, s.kesit).ad + (s.uygun ? ", uygun" : ", uygun değil"), s.uygun)
        }
    }
    var paylasim: String {
        switch tur {
        case .kesit: return veri.girdi.map { Yazi.paylas($0, Hesaplayici.kesitBul($0), baslik: baslik) } ?? baslik
        case .kontrol:
            guard let k = veri.kontrolGirdi, let s = Hesaplayici.kontrol(k) else { return baslik }
            return Yazi.paylas(k, s, baslik: baslik)
        }
    }
}
