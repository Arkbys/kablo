import SwiftUI
import UIKit

/// Şemada dokunulan yer
enum Duzenle: String, Identifiable { case faz, koruma, kablo, uzunluk, doseme, yuk, adimlar, kaydet; var id: String { rawValue } }

/// Alttan açılan düzenleme penceresi. Üstünde sonuç canlı görünür.
struct DuzenlePenceresi: View {
    var yer: Duzenle
    var kontrol: Bool
    @Binding var v: FormVeri
    @Environment(\.dismiss) private var kapat
    @FocusState private var yaziyor: Bool

    var body: some View {
        let s = SemaVerisi(v, kontrol: kontrol)
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(s.kesit == nil ? s.serit?.baslik ?? "" : "\(s.kabloAdi) mm²").font(.cizim(30, true)).foregroundStyle(s.kesit == nil ? Color.hata : .kabloSari)
                    Text(altSatir(s)).font(.cizim(18)).foregroundStyle(kontrol && s.serit?.uygun == false ? Color.koruma : .soluk)
                        .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                Spacer()
                Button { kapat() } label: { Text("Tamam").font(.cizim(21, true)).foregroundStyle(Color.koyu).padding(.horizontal, 20).frame(height: 44).background(Color.kabloSari) }.buttonStyle(Basilabilir())
            }
            .padding(.horizontal, 20).padding(.top, 22).padding(.bottom, 12)
            Rectangle().fill(Color.cizgi).frame(height: 1.5)
            ScrollView { VStack(alignment: .leading, spacing: 24) { icerik }.padding(20) }.scrollDismissesKeyboard(.interactively)
        }
        .background(Color.koyu)
        .presentationDetents([.fraction(0.62), .large]).presentationBackground(Color.koyu).presentationDragIndicator(.visible)
        .onAppear { if yer == .yuk || yer == .uzunluk { yaziyor = true } }
    }
    private func altSatir(_ s: SemaVerisi) -> String {
        if kontrol { return s.serit.map { $0.baslik + ($0.uygun ? "" : ": " + $0.alt) } ?? "" }
        guard let k = s.kesit else { return s.serit?.alt ?? "" }
        return "\(Yazi.tipAdi(v.tip)), \(Yazi.sayi(k.tasir, 0)) A taşır, gerilim \(Yazi.yuzde(k.dusumYuzde)) düşer"
    }

    @ViewBuilder private var icerik: some View {
        switch yer {
        case .faz:
            Liste(baslik: "Gerilim", secenekler: [(true, "400 V üç faz", ""), (false, "230 V tek faz", "")], secili: $v.ucFaz)
        case .koruma:
            if kontrol && !v.tip.ortaGerilim { SayiKutusu(baslik: "Şalter ya da sigorta", metin: $v.salter, birim: "A", ipucu: "yok", kimlik: "salterAlani", yaziyor: $yaziyor) }
            SayiKutusu(baslik: "Kısa devre akımı, biliyorsanız", metin: $v.kisaDevre, birim: "kA", ipucu: "boş", kimlik: "kisaDevreAlani", yaziyor: $yaziyor)
            Kareler(baslik: "Açma süresi", secenekler: FormVeri.sureler, ad: { Yazi.sayi($0) + " s" }, secili: $v.sure, sutun: 4)
            if !v.tip.ortaGerilim {
                Liste(baslik: "Koruma cihazı", secenekler: [(false, "Otomat, şalter", ""), (true, "NH bıçaklı sigorta", "Kablo biraz daha kalın seçilir.")], secili: $v.nhSigorta)
            }
        case .kablo:
            if kontrol {
                Kareler(baslik: "Kesit, mm²", secenekler: v.tip.kesitler, ad: { Yazi.sayi($0) }, secili: $v.mm2, sutun: 5)
                Kareler(baslik: "Paralel kablo sayısı", secenekler: Array(1...6), ad: { "\($0)" }, secili: $v.paralel, sutun: 6)
            }
            Liste(baslik: "Kablo tipi", secenekler: KabloTipi.allCases.map { ($0, $0.ad, $0.aciklama) }, secili: uyumlu(\.tip))
        case .uzunluk:
            SayiKutusu(baslik: "Hattın uzunluğu", metin: $v.uzunluk, birim: "metre", kimlik: "uzunlukAlani", yaziyor: $yaziyor)
            if !v.tip.ortaGerilim { Liste(baslik: "Hat nereyi besliyor?", secenekler: Besleme.allCases.map { ($0, $0.ad, $0.aciklama) }, secili: $v.besleme) }
        case .doseme:
            Liste(baslik: "Döşeme şekli", secenekler: v.tip.dosemeler.map { ($0, $0.ad, "") }, secili: uyumlu(\.doseme))
            Kareler(baslik: v.doseme.toprakta ? "Toprak sıcaklığı, °C" : "Ortam sıcaklığı, °C", secenekler: Tablo.sicakliklar(v.doseme), ad: { "\($0)" }, secili: $v.sicaklik, sutun: 6)
            if v.doseme.toprakta && !v.tip.ortaGerilim {
                Liste(baslik: "Toprak cinsi", secenekler: [(false, "Kuru toprak", "Emin değilseniz bunu seçin. Kablo biraz kalın çıkar ama güvenli kalır."), (true, "Normal, nemli toprak", "")], secili: $v.nemliToprak)
            }
        case .yuk:
            SayiKutusu(baslik: "Yük", metin: $v.yuk, birim: v.birim.rawValue, kimlik: "yukAlani", yaziyor: $yaziyor)
            Kareler(baslik: "Birim", secenekler: YukBirimi.allCases, ad: { $0.ad }, secili: $v.birim, sutun: 2)
            Liste(baslik: "Yük türü", secenekler: YukTuru.allCases.map { ($0, $0.ad, $0.aciklama) }, secili: $v.tur)
            if v.tur == .elle { SayiKutusu(baslik: "cos φ", metin: $v.cosElle, birim: "", kimlik: "cosAlani", yaziyor: $yaziyor) }
        case .adimlar, .kaydet: EmptyView()
        }
    }
    /// Kullanıcı tip ya da döşeme seçince ona bağlı alanları da düzeltir. Kayıt açılırken değerlere dokunmaz.
    private func uyumlu<T>(_ alan: WritableKeyPath<FormVeri, T>) -> Binding<T> {
        Binding(get: { v[keyPath: alan] }, set: { yeni in
            var d = v; d[keyPath: alan] = yeni; d.uyumla(onceki: v); v = d
        })
    }
}

struct Baslik: View {
    var t: String
    init(_ t: String) { self.t = t }
    var body: some View { Text(t).font(.cizim(20)).foregroundStyle(Color.soluk).accessibilityAddTraits(.isHeader) }
}

struct SayiKutusu: View {
    var baslik: String
    @Binding var metin: String
    var birim: String
    var ipucu = ""
    var kimlik: String
    @FocusState.Binding var yaziyor: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Baslik(baslik)
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                TextField("", text: $metin, prompt: Text(ipucu).foregroundStyle(Color.cizgi))
                    .font(.cizim(52, true)).foregroundStyle(Color.dokun).keyboardType(.decimalPad).focused($yaziyor)
                    // Açık kutuya yeniden dokununca da sayının tamamı seçilir, yazılan sayı eskisine eklenmez
                    .simultaneousGesture(TapGesture().onEnded {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { UIApplication.shared.sendAction(#selector(UIResponder.selectAll(_:)), to: nil, from: nil, for: nil) }
                    })
                    .accessibilityIdentifier(kimlik).accessibilityLabel(birim.isEmpty ? baslik : "\(baslik), \(birim)")
                Text(birim).font(.cizim(28, true)).foregroundStyle(Color.soluk)
            }
            Rectangle().fill(Color.dokun).frame(height: 2.5)
        }
    }
}

struct Liste<T: Hashable>: View {
    var baslik: String
    var secenekler: [(T, String, String)]
    @Binding var secili: T
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Baslik(baslik)
            VStack(spacing: 0) {
                ForEach(secenekler, id: \.0) { o in
                    let bu = o.0 == secili
                    Button { secili = o.0 } label: {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(o.1).font(.cizim(23, true)).foregroundStyle(bu ? Color.koyu : .white)
                            if !o.2.isEmpty { Text(o.2).font(.cizim(17)).foregroundStyle(bu ? Color.koyu : .soluk).multilineTextAlignment(.leading) }
                        }
                        .frame(maxWidth: .infinity, minHeight: 34, alignment: .leading).padding(.horizontal, 14).padding(.vertical, 8)
                        .background(bu ? Color.kabloSari : .zemin)
                    }
                    .buttonStyle(Basilabilir()).accessibilityElement(children: .ignore).accessibilityLabel(o.1).accessibilityHint(o.2).accessibilityAddTraits(bu ? [.isButton, .isSelected] : .isButton)
                    Rectangle().fill(Color.koyu).frame(height: 2)
                }
            }
        }
    }
}

struct Kareler<T: Hashable>: View {
    var baslik: String
    var secenekler: [T]
    var ad: (T) -> String
    @Binding var secili: T
    var sutun: Int
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Baslik(baslik)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: sutun), spacing: 2) {
                ForEach(secenekler, id: \.self) { o in
                    Button { secili = o } label: {
                        Text(ad(o)).font(.cizim(23, true)).lineLimit(1).minimumScaleFactor(0.6).foregroundStyle(o == secili ? Color.koyu : .white)
                            .frame(maxWidth: .infinity, minHeight: 50).background(o == secili ? Color.kabloSari : .zemin)
                    }
                    .buttonStyle(Basilabilir()).accessibilityAddTraits(o == secili ? .isSelected : [])
                }
            }
        }
    }
}

/// Hesap adımları ve kontrol listesi
struct AdimlarPenceresi: View {
    var s: SemaVerisi
    @Environment(\.dismiss) private var kapat
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(s.kontrol ? "Kontroller" : "Nasıl hesaplandı?").font(.cizim(28, true)).foregroundStyle(.white)
                Spacer()
                Button { kapat() } label: { Text("Tamam").font(.cizim(21, true)).foregroundStyle(Color.koyu).padding(.horizontal, 20).frame(height: 44).background(Color.kabloSari) }.buttonStyle(Basilabilir())
            }
            .padding(.horizontal, 20).padding(.top, 22).padding(.bottom, 12)
            Rectangle().fill(Color.cizgi).frame(height: 1.5)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(s.kontroller) { r in
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Image(systemName: r.durum == .uygun ? "checkmark" : r.durum == .degil ? "xmark" : "minus").font(.system(size: 18, weight: .bold))
                                .foregroundStyle(renk(r.durum)).frame(width: 24).accessibilityLabel(r.durum == .uygun ? "Uygun" : r.durum == .degil ? "Uygun değil" : "Kontrol edilmedi")
                            VStack(alignment: .leading, spacing: 0) {
                                Text(r.baslik).font(.cizim(22, true)).foregroundStyle(r.durum == .degil ? Color.koruma : .white)
                                Text(r.aciklama).font(.cizim(19)).foregroundStyle(Color.soluk)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if s.kontrol { Baslik("Nasıl hesaplandı?").padding(.top, 8) }
                    if let n = s.neden { Text("Kesiti belirleyen: \(n.ad)").font(.cizim(22, true)).foregroundStyle(Color.kabloSari) }
                    if let g = s.girdi, let k = s.kesit {
                        ForEach(Yazi.adimlar(g, k, gereken: s.gereken) + notlar(g, k), id: \.self) { Text($0).font(.cizim(20)).foregroundStyle(.white).textSelection(.enabled) }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(20)
            }
        }
        .background(Color.koyu).presentationDetents([.fraction(0.62), .large]).presentationBackground(Color.koyu).presentationDragIndicator(.visible)
    }
    private func renk(_ d: KontrolSatiri.Durum) -> Color { switch d { case .uygun: return .uygunYesil; case .degil: return .hata; case .bakilmadi: return .soluk } }
    private func notlar(_ g: Girdi, _ k: Kesit) -> [String] {
        var a = ["Kablo tek başına döşenmiş kabul edilir. Tavada tam yüklü kablolar birbirine değiyorsa bir üst kesiti seçin."]
        if g.motor && !g.tip.ortaGerilim { a.append("Motor kalkış akımı için motor koruma şalteri kullanın.") }
        if k.paralel > 1 { a.append("\(k.paralel) \(g.tip.tekDamarli ? "grup" : "kablo") paralel bağlanır. Hepsi aynı boyda ve aynı kesitte olmalı.") }
        if k.paralel > 1 && g.tip.tekDamarli { a.append("Her grupta L1, L2, L3 birer kablo olarak üçgen dizilir. Aynı fazın kabloları yan yana toplanmaz.") }
        if g.tip.ortaGerilim { a.append("Ekranın kısa devre dayanımı bu hesaba dahil değildir.") }
        if g.tip.ortaGerilim && g.doseme == .d2 { a.append("Değerler nemli toprak içindir. Kuru toprakta kablo daha az akım taşır.") }
        return a
    }
}
