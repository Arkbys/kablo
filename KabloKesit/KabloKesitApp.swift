import SwiftUI

@main
struct KabloKesitApp: App {
    @State private var durum = Durum()
    var body: some Scene {
        WindowGroup {
            AnaEkran()
                .environment(durum)
                .environment(\.locale, Locale(identifier: "tr_TR"))
                .preferredColorScheme(.dark)
                .tint(.dokun)
        }
    }
}

struct AnaEkran: View {
    @Environment(Durum.self) private var durum
    var body: some View {
        @Bindable var durum = durum
        VStack(spacing: 0) {
            Group {
                switch durum.sekme {
                case .kesit: HesapEkrani(kontrol: false, veri: $durum.kesit)
                case .kontrol: HesapEkrani(kontrol: true, veri: $durum.kontrol)
                case .kayitlar: KayitlarEkrani()
                }
            }
            .frame(maxHeight: .infinity)
            HStack(spacing: 0) {
                sekme("Kesit bul", .kesit); sekme("Kontrol", .kontrol); sekme("Kayıtlar", .kayitlar)
            }
            .background { Color.koyu.ignoresSafeArea() }
        }
        // Kutuya dokununca eski değer seçilir, yazılan sayı onun yerine geçer
        .onReceive(NotificationCenter.default.publisher(for: UITextField.textDidBeginEditingNotification)) { n in
            guard let alan = n.object as? UITextField else { return }
            DispatchQueue.main.async { alan.selectAll(nil) }
        }
        .alert("Kayıt sorunu", isPresented: Binding(get: { durum.kayitHatasi != nil }, set: { if !$0 { durum.kayitHatasi = nil } })) {
            Button("Tamam", role: .cancel) {}
        } message: { Text(durum.kayitHatasi ?? "") }
    }
    private func sekme(_ ad: String, _ s: Sekme) -> some View {
        let bu = durum.sekme == s
        return Button { durum.sekme = s } label: {
            Text(ad).font(.cizim(21, true)).foregroundStyle(bu ? Color.koyu : .white).frame(maxWidth: .infinity, minHeight: 62).background(bu ? Color.kabloSari : .koyu)
        }
        .buttonStyle(Basilabilir()).accessibilityAddTraits(bu ? [.isButton, .isSelected] : .isButton).accessibilityIdentifier("sekme-\(ad)").dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}
