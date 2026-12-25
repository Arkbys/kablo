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
        .alert("Kayıt sorunu", isPresented: Binding(get: { durum.kayitHatasi != nil }, set: { if !$0 { durum.kayitHatasi = nil } })) {
            Button("Tamam", role: .cancel) {}
        } message: { Text(durum.kayitHatasi ?? "") }
    }
}
