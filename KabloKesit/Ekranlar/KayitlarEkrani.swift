import SwiftUI

struct KayitlarEkrani: View {
    @Environment(Durum.self) private var durum
    @State private var silinecek: Kayit?

    var body: some View {
        NavigationStack {
            List {
                ForEach(durum.projeler, id: \.self) { p in
                    let liste = durum.kayitlari(p)
                    Section {
                        ForEach(liste) { k in
                            NavigationLink { KayitDetayi(kayit: k) } label: { KayitSatiri(kayit: k) }
                                .swipeActions { Button("Sil", systemImage: "trash") { silinecek = k }.tint(.red) }
                        }
                    } header: {
                        HStack {
                            Text(p)
                            Spacer()
                            ShareLink(item: liste.reversed().map(\.paylasim).joined(separator: "\n\n")) { Image(systemName: "square.and.arrow.up") }
                                .accessibilityLabel("\(p) projesini paylaş")
                        }
                    }
                }
            }
            .overlay {
                if durum.kayitlar.isEmpty {
                    ContentUnavailableView("Henüz kayıt yok", systemImage: "folder", description: Text("Hesap ekranında sağ üstteki kaydet düğmesine basın."))
                }
            }
            .navigationTitle("Kayıtlar")
            .confirmationDialog("Bu kayıt silinsin mi?", isPresented: Binding(get: { silinecek != nil }, set: { if !$0 { silinecek = nil } }), titleVisibility: .visible, presenting: silinecek) { k in
                Button("Sil", role: .destructive) { durum.sil(k) }
                Button("Vazgeç", role: .cancel) {}
            } message: { Text($0.baslik + "\nGeri alınamaz.") }
        }
    }
}

struct KayitSatiri: View {
    var kayit: Kayit
    private var tarih: String { kayit.tarih.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted, locale: Locale(identifier: "tr_TR"))) }
    var body: some View {
        let o = kayit.ozet
        VStack(alignment: .leading, spacing: 3) {
            Text(kayit.hat.isEmpty ? (kayit.tur == .kesit ? "Kesit hesabı" : "Kablo kontrolü") : kayit.hat).font(.headline)
            Text(o.metin).foregroundStyle(o.uygun ? Color.primary : Color.red)
            Text("\(kayit.veri.yuk) \(kayit.veri.birim.rawValue), \(kayit.veri.uzunluk) m, \(tarih)")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }
}

struct KayitDetayi: View {
    var kayit: Kayit
    @Environment(Durum.self) private var durum
    var body: some View {
        Form {
            Section { Text(kayit.paylasim).textSelection(.enabled) }
            Section { Button("Hesapta aç", systemImage: "pencil") { durum.ac(kayit) } }
        }
        .navigationTitle(kayit.hat.isEmpty ? kayit.proje : kayit.hat).navigationBarTitleDisplayMode(.inline)
        .toolbar { ShareLink(item: kayit.paylasim) { Label("Paylaş", systemImage: "square.and.arrow.up") } }
    }
}

struct HakkindaEkrani: View {
    @Environment(\.dismiss) private var kapat
    private var surum: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0" }
    var body: some View {
        NavigationStack {
            Form {
                Section("Ön hesap içindir") {
                    Text("Projede kablo üreticisinin kataloğu ve yürürlükteki yönetmelik esas alınır. Son karar ve sorumluluk projeyi yapan mühendisindir.")
                }
                Section("Hesabın dayandığı kaynaklar") {
                    Text("Akım taşıma: IEC 60364-5-52")
                    Text("İletken direnci: IEC 60228")
                    Text("Gerilim düşümü sınırları: Elektrik İç Tesisleri Yönetmeliği m.57")
                    Text("33 kV kablolar: 20,3/35 kV üretici katalogları")
                }
                Section("Varsayımlar") {
                    Text("Kablo tek başına döşenmiş kabul edilir.")
                    Text("Gerilim 400 V üç faz, 230 V tek faz.")
                    Text("Direnç, kablonun çalışma sıcaklığındaki değeridir. Soğuk kabloya göre yapılan hesaptan yüksek gerilim düşümü çıkar.")
                }
                Section("Gizlilik") { Text("Uygulama internete bağlanmaz ve veri toplamaz. Kayıtlarınız yalnızca bu telefonda durur.") }
                Section { LabeledContent("Sürüm", value: surum) }
            }
            .navigationTitle("Hakkında").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Kapat") { kapat() } } }
        }
    }
}
