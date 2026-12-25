import SwiftUI

struct KesitEkrani: View {
    @Environment(Durum.self) private var durum
    @FocusState private var yaziyor: Bool

    var body: some View {
        @Bindable var durum = durum
        let g = durum.kesit.girdi
        let s = g.map(Hesaplayici.kesitBul)
        NavigationStack {
            Form {
                HatGirisleri(v: $durum.kesit, kontrol: false, yaziyor: $yaziyor)
                if let g, let s { KesitSonucu(g: g, s: s) }
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .top, spacing: 0) { KesitBandi(g: g, s: s, hata: durum.kesit.hata) }
            .navigationTitle("Kesit bul").navigationBarTitleDisplayMode(.inline)
            .modifier(EkranDugmeleri(tur: .kesit, veri: durum.kesit, paylasim: g.flatMap { g in s.map { Yazi.paylas(g, $0) } }, yaziyor: $yaziyor))
        }
    }
}

struct KesitBandi: View {
    var g: Girdi?, s: Sonuc?, hata: String?
    var body: some View {
        if let g, let s {
            if let k = s.kesit {
                let y = Yazi.kablo(g.tip, ucFaz: g.ucFazli, k)
                SonucBandi(ust: Yazi.tipAdi(g.tip) + " uygundur", baslik: y.ad, alt: y.not, renk: .mavi)
            } else { SonucBandi(ust: Yazi.tipAdi(g.tip), baslik: "Uygun kesit yok", alt: Yazi.uygunDegil(s.neden), renk: .kirmizi) }
        } else { SonucBandi(ust: "Değer eksik", baslik: "–", alt: hata ?? "", renk: .mavi) }
    }
}

struct KesitSonucu: View {
    var g: Girdi, s: Sonuc
    var body: some View {
        if let k = s.kesit {
            Section("Sonuç") {
                KabloResmi(tip: g.tip, ucFaz: g.ucFazli, kesit: k).frame(height: 170).frame(maxWidth: .infinity)
                LabeledContent("Yük akımı", value: Yazi.sayi(s.yukAkimi) + " A")
                if let sig = s.sigorta { LabeledContent("Sigorta", value: Yazi.sayi(sig) + " A") }
                LabeledContent("Kablonun taşıyabildiği", value: Yazi.sayi(k.tasir, 0) + " A")
                LabeledContent("Gerilim düşümü", value: Yazi.yuzde(k.dusumYuzde) + (g.dusumSiniri.map { " (sınır %\(Yazi.sayi($0)))" } ?? ""))
                LabeledContent("Kısa devre", value: g.kisaDevreKesiti > 0 ? "Uygun, en az \(Yazi.sayi(g.kisaDevreKesiti)) mm²" : "Kontrol edilmedi")
                LabeledContent("Kesiti belirleyen", value: s.neden.ad)
            }
            Section("Notlar") { ForEach(notlar(k), id: \.self) { Text($0).font(.callout) } }
            Adimlar(adimlar: Yazi.adimlar(g, k, gereken: s.gerekenAkim))
        } else {
            Section("Öneri") { Text(Yazi.oneri(s.neden)); LabeledContent("Yük akımı", value: Yazi.sayi(s.yukAkimi) + " A") }
        }
    }
    private func notlar(_ k: Kesit) -> [String] {
        var a = ["Kablo tek başına döşenmiş kabul edilir. Tavada tam yüklü kablolar birbirine değiyorsa bir üst kesiti seçin."]
        if g.motor && !g.tip.ortaGerilim { a.append("Motor kalkış akımı için motor koruma şalteri kullanın.") }
        if k.paralel > 1 { a.append("\(k.paralel) \(g.tip.tekDamarli ? "grup" : "kablo") paralel bağlanır. Hepsi aynı boyda ve aynı kesitte olmalı.") }
        if k.paralel > 1 && g.tip.tekDamarli { a.append("Her grupta L1, L2, L3 birer kablo olarak üçgen dizilir. Aynı fazın kabloları yan yana toplanmaz.") }
        if g.tip.ortaGerilim { a.append("Ekranın kısa devre dayanımı bu hesaba dahil değildir.") }
        if g.tip.ortaGerilim && g.doseme == .d2 { a.append("Değerler nemli toprak içindir. Kuru toprakta kablo daha az akım taşır.") }
        return a
    }
}
