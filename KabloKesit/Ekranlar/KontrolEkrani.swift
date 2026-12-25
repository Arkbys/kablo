import SwiftUI

struct KontrolEkrani: View {
    @Environment(Durum.self) private var durum
    @FocusState private var yaziyor: Bool

    var body: some View {
        @Bindable var durum = durum
        let k = durum.kontrol.kontrolGirdi
        let s = k.flatMap(Hesaplayici.kontrol)
        NavigationStack {
            Form {
                HatGirisleri(v: $durum.kontrol, kontrol: true, yaziyor: $yaziyor)
                if let k, let s { KontrolSonucu(k: k, s: s) }
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .top, spacing: 0) { KontrolBandi(k: k, s: s, hata: durum.kontrol.hata ?? durum.kontrol.salterHatasi) }
            .navigationTitle("Kablo kontrol").navigationBarTitleDisplayMode(.inline)
            .modifier(EkranDugmeleri(tur: .kontrol, veri: durum.kontrol, paylasim: k.flatMap { k in s.map { Yazi.paylas(k, $0) } }, yaziyor: $yaziyor))
        }
    }
}

struct KontrolBandi: View {
    var k: KontrolGirdi?, s: KontrolSonuc?, hata: String?
    var body: some View {
        if let k, let s {
            SonucBandi(ust: Yazi.tipAdi(k.hat.tip) + " " + Yazi.kablo(k.hat.tip, ucFaz: k.hat.ucFazli, s.kesit).ad,
                       baslik: s.uygun ? "Uygun" : "Uygun değil",
                       alt: s.satirlar.first { $0.durum == .degil }?.aciklama ?? "Yük \(Yazi.sayi(s.yukAkimi)) A, kablo \(Yazi.sayi(s.kesit.tasir, 0)) A taşır.",
                       renk: s.uygun ? .yesil : .kirmizi)
        } else { SonucBandi(ust: "Değer eksik", baslik: "–", alt: hata ?? "", renk: .mavi) }
    }
}

extension KontrolSatiri.Durum {
    var simge: String { switch self { case .uygun: return "checkmark.circle.fill"; case .degil: return "xmark.circle.fill"; case .bakilmadi: return "minus.circle" } }
    var renk: Color { switch self { case .uygun: return .green; case .degil: return .red; case .bakilmadi: return .secondary } }
    var ad: String { switch self { case .uygun: return "Uygun"; case .degil: return "Uygun değil"; case .bakilmadi: return "Kontrol edilmedi" } }
}

struct KontrolSonucu: View {
    var k: KontrolGirdi, s: KontrolSonuc
    var body: some View {
        Section("Kontroller") {
            ForEach(s.satirlar) { r in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Image(systemName: r.durum.simge)
                        .foregroundStyle(r.durum.renk)
                        .accessibilityLabel(r.durum.ad)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(r.baslik)
                        Text(r.aciklama).font(.callout).foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        if !s.uygun, let o = Hesaplayici.kesitBul(k.hat).kesit {
            Section {
                LabeledContent("Bu yük için uygun kesit", value: Yazi.kablo(k.hat.tip, ucFaz: k.hat.ucFazli, o).ad)
            } footer: { Text("Kesit, yüke göre seçilen sigortaya göre bulunur. Daha büyük şalter kullanacaksanız kesit de büyür.") }
        }
        Section("Not") { Text("Kablo tek başına döşenmiş kabul edilir. Tavada tam yüklü kablolar birbirine değiyorsa kablo daha az akım taşır.").font(.callout) }
        Adimlar(adimlar: Yazi.adimlar(k.hat, s.kesit, gereken: nil))
    }
}
