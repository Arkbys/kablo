import XCTest

final class Testler: XCTestCase {
    let app = XCUIApplication()
    override func setUp() { continueAfterFailure = true; app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]; app.launch() }
    func resim(_ ad: String) {
        let ek = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] == "iPhone14,6" ? "se-" : ""
        try? FileManager.default.createDirectory(atPath: "/tmp/resim", withIntermediateDirectories: true)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/resim/\(ek)\(ad).png"))
    }
    func gor(_ t: String, _ m: String = "") {
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", t)).firstMatch.waitForExistence(timeout: 5), "gorunmuyor: \(t) \(m)")
    }
    func bas(_ id: String) { let b = app.buttons[id].firstMatch; XCTAssertTrue(b.waitForExistence(timeout: 5), "dugme yok: \(id)"); b.tap(); usleep(600_000) }
    func yaz(_ id: String, _ d: String) { let f = app.textFields[id].firstMatch; XCTAssertTrue(f.waitForExistence(timeout: 5), "alan yok: \(id)"); f.tap(); sleep(1); f.typeText(d) }
    func secKaydir(_ ad: String) { let b = app.buttons[ad].firstMatch; for _ in 0..<5 where !(b.exists && b.isHittable) { app.swipeUp() }; b.tap(); usleep(500_000) }

    func testA() {
        gor("5×16"); resim("01-kesit")
        bas("yuk"); yaz("yukAlani", "120"); resim("02-yuk"); gor("4×95"); bas("Tamam")
        bas("uzunluk"); yaz("uzunlukAlani", "12,5"); resim("03-uzunluk"); bas("Tamam"); gor("Uzunluk 12,5 metre")
        bas("kablo"); resim("04-tipler"); secKaydir("N2XH"); bas("Tamam"); gor("4×70"); resim("05-n2xh")
        bas("doseme"); resim("06-doseme"); bas("Tamam")
        bas("koruma"); yaz("kisaDevreAlani", "16"); resim("07-koruma"); bas("Tamam"); gor("Kısa devre 16 kA")
        bas("adimlar"); resim("08-adimlar"); bas("Tamam")
        bas("Kaydet"); yaz("Proje adı", "Örnek Sitesi"); yaz("Hat ya da pano adı", "ADP"); app.typeText("\n"); sleep(1); resim("09-kaydet"); secKaydir("kaydetDugmesi")

        bas("yuk"); yaz("yukAlani", "45"); bas("Tamam"); bas("Kaydet"); gor("Hattı kaydet"); yaz("Hat ya da pano adı", "Asansör panosu"); app.typeText("\n"); sleep(1); secKaydir("kaydetDugmesi")

        bas("sekme-Kontrol"); gor("Uygun"); resim("10-kontrol-uygun")
        bas("kablo"); app.buttons["6"].firstMatch.tap(); resim("11-kesit-sec"); secKaydir("N2XH"); bas("Tamam")
        bas("yuk"); yaz("yukAlani", "10"); bas("Tamam"); bas("uzunluk"); yaz("uzunlukAlani", "31"); bas("Tamam")
        bas("koruma"); yaz("salterAlani", "63"); bas("Tamam"); gor("En fazla 50 A şalter takın ya da kabloyu 5×10 yapın."); resim("12-kontrol-hata")
        bas("adimlar"); resim("13-kontroller"); bas("Tamam")
        bas("Kaydet"); gor("Hattı kaydet"); yaz("Hat ya da pano adı", "K1 priz panosu"); app.typeText("\n"); sleep(1); secKaydir("kaydetDugmesi")
        bas("sekme-Kayıtlar"); gor("K1 priz panosu"); resim("14-kayitlar")
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'ADP'")).firstMatch.tap(); sleep(1); resim("15-kayit"); bas("Şemada aç"); gor("4×70", "kayit acma")
    }
    func testB() {
        bas("sekme-Kesit bul"); bas("kablo"); secKaydir("N2XH tek damarlı"); bas("Tamam"); bas("yuk"); yaz("yukAlani", "500"); bas("Tamam"); resim("20-paralel")
        bas("kablo"); secKaydir("N2XSY 33 kV"); bas("Tamam"); bas("yuk"); yaz("yukAlani", "8000"); bas("Tamam"); resim("21-33kv")
        bas("kablo"); secKaydir("NYM"); bas("Tamam"); resim("22-yok")
        app.terminate(); app.launch(); bas("sekme-Kayıtlar"); bas("Hakkında"); gor("Gizlilik politikası"); gor("Destek ve iletişim"); resim("23-hakkinda"); app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Gizlilik politikası")).firstMatch.tap(); XCTAssertTrue(XCUIApplication(bundleIdentifier: "com.apple.mobilesafari").wait(for: .runningForeground, timeout: 20), "Safari acilmadi"); sleep(4); resim("24-safari")
    }
}
