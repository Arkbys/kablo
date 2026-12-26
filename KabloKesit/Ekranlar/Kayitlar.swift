import SwiftUI

struct KayitlarEkrani: View {
    @Environment(Durum.self) private var durum
    @State private var silinecek: Kayit?
    @State private var acilan: Kayit?
    @State private var hakkinda = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Kayıtlar").font(.cizim(24, true)).foregroundStyle(.white).accessibilityAddTraits(.isHeader)
                Spacer()
                Button { hakkinda = true } label: { Text("Hakkında").font(.cizim(20, true)).foregroundStyle(Color.dokun).frame(height: 46) }.buttonStyle(Basilabilir())
            }
            .padding(.horizontal, 20)
            if durum.kayitlar.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Henüz kayıt yok").font(.cizim(38, true)).foregroundStyle(Color.kabloSari)
                    Text("Hesap ekranında sağ üstteki klasöre dokunun, hattı proje adıyla saklayın.").font(.cizim(22)).foregroundStyle(.white)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).padding(.horizontal, 20)
            } else { liste }
        }
        .background { Izgara() }
        .sheet(item: $acilan) { KayitPenceresi(kayit: $0) }
        .sheet(isPresented: $hakkinda) { HakkindaPenceresi() }
        .confirmationDialog("Bu kayıt silinsin mi?", isPresented: Binding(get: { silinecek != nil }, set: { if !$0 { silinecek = nil } }), titleVisibility: .visible, presenting: silinecek) { k in
            Button("Sil", role: .destructive) { durum.sil(k) }
            Button("Vazgeç", role: .cancel) {}
        } message: { Text($0.baslik + "\nGeri alınamaz.") }
    }

    private var liste: some View {
        List {
            ForEach(durum.projeler, id: \.self) { p in
                let hatlar = durum.kayitlari(p)
                HStack {
                    Text(p).font(.cizim(26, true)).foregroundStyle(.white)
                    Spacer()
                    ShareLink(item: hatlar.reversed().map(\.paylasim).joined(separator: "\n\n")) { Image(systemName: "square.and.arrow.up").font(.system(size: 19, weight: .medium)).foregroundStyle(.white).frame(width: 44, height: 40) }
                        .buttonStyle(.plain).accessibilityLabel("\(p) projesini paylaş")
                }
                .overlay(alignment: .bottom) { Rectangle().fill(.white).frame(height: 6) }
                .modifier(CizimSatiri()).padding(.top, 14)
                ForEach(hatlar) { k in
                    Button { acilan = k } label: { KayitSatiri(kayit: k) }
                        .buttonStyle(Basilabilir()).modifier(CizimSatiri())
                        .swipeActions { Button("Sil", systemImage: "trash") { silinecek = k }.tint(.red) }
                }
            }
        }
        .listStyle(.plain).scrollContentBackground(.hidden)
    }
}

private struct CizimSatiri: ViewModifier {
    func body(content: Content) -> some View {
        content.listRowBackground(Color.clear).listRowSeparator(.hidden).listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
    }
}

/// Baradan ayrılan bir hat gibi çizilir
struct KayitSatiri: View {
    var kayit: Kayit
    var body: some View {
        let s = SemaVerisi(kayit.veri, kontrol: kayit.tur == .kontrol), uygun = s.serit?.uygun ?? true
        HStack(spacing: 16) {
            Rectangle().fill(uygun ? Color.kabloSari : .hata).frame(width: min(20, 2.5 + (s.kesit?.mm2 ?? 1).squareRoot() * 1.2)).frame(width: 24)
            VStack(alignment: .leading, spacing: 0) {
                Text(kayit.hat.isEmpty ? (kayit.tur == .kesit ? "Kesit hesabı" : "Kablo kontrolü") : kayit.hat).font(.cizim(24, true)).foregroundStyle(.white)
                Text("\(kayit.veri.yuk) \(kayit.veri.birim.rawValue), \(kayit.veri.uzunluk) m").font(.cizim(19)).foregroundStyle(Color.soluk)
            }
            .padding(.vertical, 12)
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 0) {
                Text(s.kabloAdi).font(.cizim(30, true)).foregroundStyle(uygun ? Color.kabloSari : .hata).lineLimit(1).minimumScaleFactor(0.5)
                Text(kayit.tur == .kontrol ? s.serit?.baslik ?? "" : Yazi.tipAdi(kayit.veri.tip)).font(.cizim(19)).foregroundStyle(uygun ? Color.soluk : .koruma)
            }
        }
        .padding(.leading, 6)
        .accessibilityElement(children: .combine)
    }
}

struct KayitPenceresi: View {
    var kayit: Kayit
    @Environment(Durum.self) private var durum
    @Environment(\.dismiss) private var kapat
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ScrollView { Text(kayit.paylasim).font(.cizim(22)).lineSpacing(3).foregroundStyle(.white).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading) }
            HStack(spacing: 10) {
                Button { durum.ac(kayit); kapat() } label: { dugme("Şemada aç", .koyu, .kabloSari) }.buttonStyle(Basilabilir())
                ShareLink(item: kayit.paylasim) { dugme("Paylaş", .white, .zemin) }
            }
        }
        .padding(20).padding(.top, 10).background(Color.koyu)
        .presentationDetents([.fraction(0.62), .large]).presentationBackground(Color.koyu).presentationDragIndicator(.visible)
    }
    private func dugme(_ t: String, _ yazi: Color, _ zemin: Color) -> some View {
        Text(t).font(.cizim(23, true)).foregroundStyle(yazi).frame(maxWidth: .infinity, minHeight: 54).background(zemin)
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
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    Text("Hattı kaydet").font(.cizim(28, true)).foregroundStyle(.white)
                    Spacer()
                    Button { kapat() } label: { Text("Vazgeç").font(.cizim(21, true)).foregroundStyle(Color.dokun).frame(height: 44) }.buttonStyle(Basilabilir())
                }
                alan("Proje adı", $proje)
                alan("Hat ya da pano adı", $hat)
                if !durum.projeler.isEmpty {
                    Liste(baslik: "Projelerim", secenekler: durum.projeler.map { ($0, $0, "") }, secili: $proje)
                }
                Button {
                    let p = temiz(proje)
                    durum.ekle(Kayit(proje: p, hat: temiz(hat), tur: tur, veri: veri)); sonProje = p; kapat()
                } label: { Text("Kaydet").font(.cizim(24, true)).foregroundStyle(Color.koyu).frame(maxWidth: .infinity, minHeight: 56).background(Color.kabloSari) }
                .buttonStyle(Basilabilir()).disabled(temiz(proje).isEmpty).opacity(temiz(proje).isEmpty ? 0.4 : 1).accessibilityIdentifier("kaydetDugmesi")
                Text("Kayıtlar yalnızca bu telefonda durur.").font(.cizim(18)).foregroundStyle(Color.soluk)
            }
            .padding(20).padding(.top, 8)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.koyu).presentationDetents([.fraction(0.62), .large]).presentationBackground(Color.koyu).presentationDragIndicator(.visible)
        .onAppear { if proje.isEmpty { proje = sonProje } }
    }
    private func alan(_ ad: String, _ m: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Baslik(ad)
            TextField("", text: m).font(.cizim(30, true)).foregroundStyle(Color.dokun).frame(minHeight: 44).accessibilityLabel(ad).accessibilityIdentifier(ad)
            Rectangle().fill(Color.dokun).frame(height: 2.5)
        }
    }
    private func temiz(_ s: String) -> String { s.trimmingCharacters(in: .whitespacesAndNewlines) }
}

struct HakkindaPenceresi: View {
    @Environment(\.dismiss) private var kapat
    private var surum: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0" }
    private let bolumler: [(String, String)] = [
        ("Ön hesap içindir", "Projede kablo üreticisinin kataloğu ve yürürlükteki yönetmelik esas alınır. Son karar ve sorumluluk projeyi yapan mühendisindir."),
        ("Kaynaklar", "Akım taşıma: IEC 60364-5-52\nİletken direnci: IEC 60228\nGerilim düşümü sınırları: Elektrik İç Tesisleri Yönetmeliği m.57\n33 kV kablolar: 20,3/35 kV üretici katalogları"),
        ("Varsayımlar", "Kablo tek başına döşenmiş kabul edilir. Gerilim 400 V üç faz, 230 V tek fazdır. Direnç, kablonun çalışma sıcaklığındaki değeridir. Soğuk kabloya göre yapılan hesaptan yüksek gerilim düşümü çıkar."),
        ("Gizlilik", "Uygulama internete bağlanmaz ve veri toplamaz. Kayıtlarınız yalnızca bu telefonda durur."),
        ("Yazı tipi", "Saira Condensed, SIL Open Font License 1.1"),
    ]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    Text("Kablo Kesit \(surum)").font(.cizim(30, true)).foregroundStyle(Color.kabloSari)
                    Spacer()
                    Button { kapat() } label: { Text("Kapat").font(.cizim(21, true)).foregroundStyle(Color.dokun).frame(height: 44) }.buttonStyle(Basilabilir())
                }
                VStack(spacing: 2) {
                    baglanti("Gizlilik politikası", "https://arkbys.github.io/kablo/gizlilik.html")
                    baglanti("Destek ve iletişim", "https://arkbys.github.io/kablo/destek.html")
                }
                ForEach(bolumler, id: \.0) { b in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(b.0).font(.cizim(23, true)).foregroundStyle(.white)
                        Text(b.1).font(.cizim(20)).foregroundStyle(Color.soluk).lineSpacing(2)
                    }
                }
            }
            .padding(20).padding(.top, 8)
        }
        .background(Color.koyu).presentationBackground(Color.koyu).presentationDragIndicator(.visible)
    }
    /// Sayfa Safari'de açılır, uygulamanın kendisi internete bağlanmaz
    @ViewBuilder private func baglanti(_ ad: String, _ adres: String) -> some View {
        if let u = URL(string: adres) {
            Link(destination: u) {
                HStack {
                    Text(ad).font(.cizim(23, true))
                    Spacer()
                    Image(systemName: "arrow.up.right").font(.system(size: 17, weight: .medium)).accessibilityHidden(true)
                }
                .foregroundStyle(Color.dokun).padding(.horizontal, 14).frame(maxWidth: .infinity, minHeight: 52).background(Color.zemin)
            }
            .buttonStyle(Basilabilir())
        }
    }
}
