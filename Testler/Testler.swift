import XCTest

final class Testler: XCTestCase {
    let app = XCUIApplication()
    override func setUp() { continueAfterFailure = true; app.launch() }

    func resim(_ ad: String) {
        try? FileManager.default.createDirectory(atPath: "/tmp/resim", withIntermediateDirectories: true)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/resim/\(ad).png"))
    }
    func var_(_ t: String, _ sure: TimeInterval = 5) -> Bool {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", t)).firstMatch.waitForExistence(timeout: sure)
    }
    func yaz(_ alan: String, _ deger: String) {
        let f = app.textFields[alan].firstMatch
        for _ in 0..<4 where !f.isHittable { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(f.waitForExistence(timeout: 5), "alan yok: \(alan)")
        f.tap(); sleep(1); f.typeText(deger)
    }

    func testAkis() {
        XCTAssertTrue(var_("5×16 mm²"), "varsayilan sonuc"); resim("1-kesit")
        yaz("Yük, kW", "120"); XCTAssertTrue(var_("4×95 mm²"), "120 kW sonucu"); resim("2-klavye")
        app.buttons["Bitti"].firstMatch.tap()
        yaz("Uzunluk, m", "12,5"); XCTAssertTrue(var_("4×95 mm²")); app.buttons["Bitti"].firstMatch.tap()
        app.swipeUp(); app.swipeUp(); resim("3-sonuc")
        XCTAssertTrue(var_("Kablonun taşıyabildiği")); app.buttons.matching(NSPredicate(format: "label CONTAINS 'Nasıl'")).firstMatch.tap(); app.swipeUp(); resim("3b-adimlar")
        app.buttons["Kaydet"].firstMatch.tap()
        let p = app.textFields["Proje adı"]; XCTAssertTrue(p.waitForExistence(timeout: 5)); p.tap(); p.typeText("Samsun")
        let h = app.textFields["Hat ya da pano adı"]; h.tap(); h.typeText("K1"); resim("4-kaydet")
        app.navigationBars["Kaydet"].buttons["Kaydet"].tap()

        app.tabBars.buttons["Kablo kontrol"].tap(); XCTAssertTrue(var_("Uygun"))
        yaz("Şalter ya da sigorta, A", "100"); XCTAssertTrue(var_("en fazla 80 A"), "salter uyarisi"); resim("5-kontrol")
        app.buttons["Bitti"].firstMatch.tap()
        app.swipeUp(); app.swipeUp(); resim("6-kontroller")

        app.tabBars.buttons["Kayıtlar"].tap(); XCTAssertTrue(var_("K1"), "kayit"); resim("7-kayitlar")
        app.staticTexts["K1"].firstMatch.tap(); XCTAssertTrue(var_("Samsun, K1")); resim("8-kayit")
        app.buttons["Hesapta aç"].firstMatch.tap(); XCTAssertTrue(var_("4×95 mm²"), "hesapta ac")
        app.tabBars.buttons["Kayıtlar"].tap(); if app.buttons["Paylaş"].exists == false { app.staticTexts["K1"].firstMatch.tap() }
        app.buttons["Paylaş"].firstMatch.tap(); sleep(3); resim("9-paylas")
    }

    func testKoyu() {
        XCUIDevice.shared.appearance = .dark; sleep(2); resim("14-koyu")
        app.swipeUp(); app.swipeUp(); app.swipeUp(); resim("15-koyu-sonuc")
        app.tabBars.buttons["Kablo kontrol"].tap(); sleep(1); app.swipeUp(); app.swipeUp(); resim("16-koyu-kontrol")
        XCUIDevice.shared.appearance = .light
    }
    /// Uygulama kapanıp açılınca değerler ve kayıtlar durmalı
    func testZHatirla() {
        yaz("Yük, kW", "77"); app.buttons["Bitti"].firstMatch.tap(); app.terminate(); app.launch()
        XCTAssertEqual(app.textFields["Yük, kW"].firstMatch.value as? String, "77")
        app.tabBars.buttons["Kayıtlar"].tap(); XCTAssertTrue(var_("Samsun"), "kayitlar kalici")
    }

    func testKabloTipi() {
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Kablo tipi'")).firstMatch.tap(); sleep(1); resim("10-tipler")
        app.buttons["N2XH tek damarlı"].firstMatch.tap(); XCTAssertTrue(var_("(1×"), "tek damarli sonuc"); resim("11-tek-damarli")
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Kablo tipi'")).firstMatch.tap(); sleep(1)
        app.buttons["N2XSY 33 kV"].firstMatch.tap(); XCTAssertTrue(var_("3×(1×"), "33 kV sonuc"); resim("12-33kv")
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Kablo tipi'")).firstMatch.tap(); sleep(1); app.buttons["NYY"].firstMatch.tap()
        app.buttons["Hakkında"].firstMatch.tap(); XCTAssertTrue(var_("Ön hesap içindir")); resim("13-hakkinda")
    }
}
