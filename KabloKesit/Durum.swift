import Foundation
import Observation

enum Sekme: Hashable { case kesit, kontrol, kayitlar }

/// Uygulamanın ortak durumu. Kayıtlar yalnızca telefonda, bir JSON dosyasında tutulur.
@MainActor @Observable
final class Durum {
    var sekme: Sekme = .kesit
    var kesit = FormVeri() { didSet { sakla(kesit, "kesitFormu") } }
    var kontrol = FormVeri() { didSet { sakla(kontrol, "kontrolFormu") } }
    private(set) var kayitlar: [Kayit] = []
    var kayitHatasi: String?

    init() {
        kesit = Self.oku("kesitFormu") ?? FormVeri()
        kontrol = Self.oku("kontrolFormu") ?? FormVeri()
        kayitlariYukle()
    }

    var projeler: [String] { Array(Set(kayitlar.map(\.proje))).sorted { $0.localizedStandardCompare($1) == .orderedAscending } }
    func kayitlari(_ proje: String) -> [Kayit] { kayitlar.filter { $0.proje == proje }.sorted { $0.tarih > $1.tarih } }

    func ekle(_ k: Kayit) { kayitlar.append(k); kaydet() }
    func sil(_ k: Kayit) { kayitlar.removeAll { $0.id == k.id }; kaydet() }

    /// Kaydı ilgili ekranda yeniden açar
    func ac(_ k: Kayit) {
        switch k.tur {
        case .kesit: kesit = k.veri; sekme = .kesit
        case .kontrol: kontrol = k.veri; sekme = .kontrol
        }
    }

    // MARK: Saklama

    private static var dosya: URL { URL.applicationSupportDirectory.appending(path: "kayitlar.json") }

    private func kayitlariYukle() {
        guard let d = try? Data(contentsOf: Self.dosya) else { return }
        do { kayitlar = try JSONDecoder().decode([Kayit].self, from: d) }
        catch {
            // Okunamayan dosyanın üzerine yazılmaz, yedeğe alınır
            try? FileManager.default.moveItem(at: Self.dosya, to: Self.dosya.appendingPathExtension("yedek-\(Int(Date().timeIntervalSince1970))"))
            kayitHatasi = "Eski kayıtlar okunamadı. Dosya yedeklendi."
        }
    }
    private func kaydet() {
        do {
            try FileManager.default.createDirectory(at: URL.applicationSupportDirectory, withIntermediateDirectories: true)
            try JSONEncoder().encode(kayitlar).write(to: Self.dosya, options: .atomic)
        } catch { kayitHatasi = "Kaydedilemedi: \(error.localizedDescription)" }
    }
    private func sakla(_ v: FormVeri, _ ad: String) { UserDefaults.standard.set(try? JSONEncoder().encode(v), forKey: ad) }
    private static func oku(_ ad: String) -> FormVeri? { UserDefaults.standard.data(forKey: ad).flatMap { try? JSONDecoder().decode(FormVeri.self, from: $0) } }
}
