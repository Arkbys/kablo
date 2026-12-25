import SwiftUI

extension Color {
    static let mavi = Color(red: 0.04, green: 0.31, blue: 0.58)
    static let kirmizi = Color(red: 0.64, green: 0.15, blue: 0.11)
    static let yesil = Color(red: 0.09, green: 0.42, blue: 0.25)
}

/// Ekranın üstünde sabit duran sonuç
struct SonucBandi: View {
    var ust: String
    var baslik: String
    var alt: String
    var renk: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(ust).font(.subheadline).opacity(0.9)
            Text(baslik).font(.largeTitle.bold()).lineLimit(1).minimumScaleFactor(0.5)
            if !alt.isEmpty { Text(alt).font(.callout).fixedSize(horizontal: false, vertical: true) }
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20).padding(.vertical, 12)
        .background(renk, ignoresSafeAreaEdges: .horizontal)
        .accessibilityElement(children: .combine)
    }
}

/// Kablo tipi, yük, uzunluk ve döşeme girişleri. İki hesap ekranı da bunu kullanır.
struct HatGirisleri: View {
    @Binding var v: FormVeri
    var kontrol: Bool
    @FocusState.Binding var yaziyor: Bool

    var body: some View {
        Section {
            Picker("Kablo tipi", selection: uyumlu(\.tip)) { ForEach(KabloTipi.allCases) { Text($0.ad).tag($0) } }
            if kontrol {
                Picker("Kesit", selection: $v.mm2) { ForEach(v.tip.kesitler, id: \.self) { Text(Yazi.sayi($0) + " mm²").tag($0) } }
                Stepper("Paralel kablo: \(v.paralel)", value: $v.paralel, in: 1...6)
                if !v.tip.ortaGerilim { SayiSatiri(ad: "Şalter ya da sigorta", metin: $v.salter, birim: "A", ipucu: "boş olabilir", yaziyor: $yaziyor) }
            }
        } footer: { Text(v.tip.aciklama) }

        Section {
            if !v.tip.ortaGerilim {
                Picker("Faz", selection: $v.ucFaz) { Text("Üç faz 400 V").tag(true); Text("Tek faz 230 V").tag(false) }.pickerStyle(.segmented)
            }
            SayiSatiri(ad: "Yük", metin: $v.yuk, birim: v.birim.rawValue, yaziyor: $yaziyor)
            Picker("Yük birimi", selection: $v.birim) { ForEach(YukBirimi.allCases) { Text($0.ad).tag($0) } }.pickerStyle(.segmented)
            Picker("Yük türü", selection: $v.tur) { ForEach(YukTuru.allCases) { Text($0.ad).tag($0) } }
            if v.tur == .elle { SayiSatiri(ad: "cos φ", metin: $v.cosElle, birim: "", yaziyor: $yaziyor) }
        } header: { Text("Yük") } footer: { Text(v.tur.aciklama) }

        Section {
            SayiSatiri(ad: "Uzunluk", metin: $v.uzunluk, birim: "m", yaziyor: $yaziyor)
            if !v.tip.ortaGerilim { Picker("Hat nereyi besliyor?", selection: $v.besleme) { ForEach(Besleme.allCases) { Text($0.ad).tag($0) } } }
        } header: { Text("Hat") } footer: { if !v.tip.ortaGerilim { Text(v.besleme.aciklama) } }

        Section {
            Picker("Döşeme şekli", selection: uyumlu(\.doseme)) {
                ForEach(v.tip.dosemeler) { Text($0.ad).tag($0) }
            }
            Picker(v.doseme.toprakta ? "Toprak sıcaklığı" : "Ortam sıcaklığı", selection: $v.sicaklik) {
                ForEach(Tablo.sicakliklar(v.doseme), id: \.self) { Text("\($0) °C").tag($0) }
            }
            if topraktaAG {
                Picker("Toprak cinsi", selection: $v.nemliToprak) { Text("Kuru").tag(false); Text("Normal, nemli").tag(true) }
            }
        } header: { Text("Döşeme") } footer: {
            if topraktaAG { Text("Emin değilseniz kuru toprağı seçin. Kablo biraz kalın çıkar ama güvenli kalır.") }
        }

        Section {
            SayiSatiri(ad: "Kısa devre akımı", metin: $v.kisaDevre, birim: "kA", ipucu: "boş olabilir", yaziyor: $yaziyor)
            Picker("Açma süresi", selection: $v.sure) { ForEach(FormVeri.sureler, id: \.self) { Text(Yazi.sayi($0) + " s").tag($0) } }
            if !v.tip.ortaGerilim {
                Picker("Koruma cihazı", selection: $v.nhSigorta) { Text("Otomat, şalter").tag(false); Text("NH bıçaklı sigorta").tag(true) }
            }
        } header: { Text("Kısa devre ve koruma") }
    }
    /// Kullanıcı tip ya da döşeme seçince ona bağlı alanları da düzeltir. Kayıt açılırken değerlere dokunmaz.
    private func uyumlu<T>(_ alan: WritableKeyPath<FormVeri, T>) -> Binding<T> {
        Binding(get: { v[keyPath: alan] }, set: { yeni in
            var d = v; d[keyPath: alan] = yeni; d.uyumla(onceki: v); v = d
        })
    }
    private var topraktaAG: Bool { v.doseme.toprakta && !v.tip.ortaGerilim }
}

struct SayiSatiri: View {
    var ad: String
    @Binding var metin: String
    var birim: String
    var ipucu = ""
    @FocusState.Binding var yaziyor: Bool
    var body: some View {
        HStack {
            Text(ad)
            TextField(ipucu, text: $metin)
                .keyboardType(.decimalPad).multilineTextAlignment(.trailing).focused($yaziyor)
                .accessibilityLabel(birim.isEmpty ? ad : "\(ad), \(birim)")
            if !birim.isEmpty { Text(birim).foregroundStyle(.secondary) }
        }
    }
}

struct Adimlar: View {
    var adimlar: [String]
    var body: some View {
        Section {
            DisclosureGroup("Nasıl hesaplandı?") {
                ForEach(adimlar, id: \.self) { Text($0).font(.callout).textSelection(.enabled) }
            }
        }
    }
}

/// Projeye kaydetme penceresi
struct KaydetPenceresi: View {
    var tur: Kayit.Tur
    var veri: FormVeri
    @Environment(Durum.self) private var durum
    @Environment(\.dismiss) private var kapat
    @State private var proje = ""
    @State private var hat = ""
    @AppStorage("sonProje") private var sonProje = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Proje adı", text: $proje)
                    TextField("Hat ya da pano adı", text: $hat)
                } footer: { Text("Kayıtlar yalnızca bu telefonda durur.") }
                if !durum.projeler.isEmpty {
                    Section("Projelerim") {
                        ForEach(durum.projeler, id: \.self) { p in
                            Button { proje = p } label: {
                                HStack { Text(p); Spacer(); if p == proje { Image(systemName: "checkmark") } }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Kaydet").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Vazgeç") { kapat() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        let p = temiz(proje)
                        durum.ekle(Kayit(proje: p, hat: temiz(hat), tur: tur, veri: veri)); sonProje = p; kapat()
                    }.disabled(temiz(proje).isEmpty)
                }
            }
            .onAppear { if proje.isEmpty { proje = sonProje } }
        }
        .presentationDetents([.medium, .large])
    }
    private func temiz(_ s: String) -> String { s.trimmingCharacters(in: .whitespacesAndNewlines) }
}

/// Hesap ekranlarının ortak düğmeleri
struct EkranDugmeleri: ViewModifier {
    var tur: Kayit.Tur
    var veri: FormVeri
    var paylasim: String?
    @FocusState.Binding var yaziyor: Bool
    @State private var kaydediliyor = false
    @State private var hakkinda = false

    func body(content: Content) -> some View {
        content
            .toolbarBackground(Color(.systemGroupedBackground), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Hakkında", systemImage: "info.circle") { hakkinda = true } }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if let paylasim { ShareLink(item: paylasim) { Label("Paylaş", systemImage: "square.and.arrow.up") } }
                    Button("Kaydet", systemImage: "square.and.arrow.down") { yaziyor = false; kaydediliyor = true }.disabled(paylasim == nil)
                }
                ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Bitti") { yaziyor = false } }
            }
            .sheet(isPresented: $kaydediliyor) { KaydetPenceresi(tur: tur, veri: veri) }
            .sheet(isPresented: $hakkinda) { HakkindaEkrani() }
    }
}
