import SwiftUI

/// Kesit bul ve Kontrol ekranları aynı şemayı kullanır
struct HesapEkrani: View {
    var kontrol: Bool
    @Binding var veri: FormVeri
    @State private var acik: Duzenle?

    var body: some View {
        let s = SemaVerisi(veri, kontrol: kontrol)
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                Text(kontrol ? "Kablo kontrol" : "Kesit bul").font(.cizim(24, true)).foregroundStyle(.white).accessibilityAddTraits(.isHeader)
                Spacer()
                if let p = s.paylasim {
                    ShareLink(item: p) { simge("square.and.arrow.up") }.accessibilityLabel("Paylaş")
                    Button { acik = .kaydet } label: { simge("folder.badge.plus") }.accessibilityLabel("Kaydet")
                }
            }
            .padding(.leading, 20).padding(.trailing, 10)
            GeometryReader { g in
                ScrollView {
                    VStack(spacing: 0) {
                        SemaGorunumu(s: s) { acik = $0 }
                        Button { acik = .adimlar } label: {
                            Text(kontrol ? "Bütün kontrolleri göster" : "Nasıl hesaplandı?").font(.cizim(20, true)).foregroundStyle(Color.dokun).frame(maxWidth: .infinity, minHeight: 50)
                        }
                        .buttonStyle(Basilabilir()).disabled(s.kesit == nil).opacity(s.kesit == nil ? 0.4 : 1).accessibilityIdentifier("adimlar")
                    }
                    .padding(.horizontal, 20)
                    .frame(minHeight: g.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            if let t = s.serit { serit(t) }
        }
        .background { Izgara() }
        .animation(.snappy(duration: 0.25), value: veri)
        .sheet(item: $acik) { y in
            if y == .kaydet { KaydetPenceresi(tur: kontrol ? .kontrol : .kesit, veri: veri) }
            else if y == .adimlar { AdimlarPenceresi(s: s) }
            else { DuzenlePenceresi(yer: y, kontrol: kontrol, v: $veri) }
        }
    }
    private func simge(_ ad: String) -> some View {
        Image(systemName: ad).font(.system(size: 20, weight: .medium)).foregroundStyle(.white).frame(width: 46, height: 46).contentShape(Rectangle())
    }
    private func serit(_ t: (baslik: String, alt: String, uygun: Bool)) -> some View {
        VStack(alignment: .leading, spacing: -5) {
            Text(t.baslik).font(.cizim(29, true))
            Text(t.alt).font(.cizim(20, true)).lineSpacing(-4).fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(Color.koyu)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20).padding(.vertical, 5)
        .background(t.uygun ? Color.uygunYesil : .hata)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .combine)
    }
}
