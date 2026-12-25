import SwiftUI

@main
struct KabloKesitApp: App {
    @State private var durum = Durum()
    var body: some Scene {
        WindowGroup {
            AnaEkran()
                .environment(durum)
                .environment(\.locale, Locale(identifier: "tr_TR"))
        }
    }
}

struct AnaEkran: View {
    @Environment(Durum.self) private var durum
    var body: some View {
        @Bindable var durum = durum
        TabView(selection: $durum.sekme) {
            KesitEkrani().tabItem { Label("Kesit bul", systemImage: "function") }.tag(Sekme.kesit)
            KontrolEkrani().tabItem { Label("Kablo kontrol", systemImage: "checkmark.shield") }.tag(Sekme.kontrol)
            KayitlarEkrani().tabItem { Label("Kayıtlar", systemImage: "folder") }.tag(Sekme.kayitlar)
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
}
