import Foundation

enum YukBirimi: String, Codable, CaseIterable, Identifiable { case kw = "kW", amper = "A"; var id: String { rawValue }; var ad: String { self == .kw ? "kW" : "Amper" } }

enum YukTuru: String, Codable, CaseIterable, Identifiable {
    case isitici, kompanzasyon, karisik, motor, elle
    var id: String { rawValue }
    var ad: String {
        switch self {
        case .isitici: return "Isıtıcı"
        case .kompanzasyon: return "Kompanzasyonlu"
        case .karisik: return "Karışık yük"
        case .motor: return "Motor, pompa"
        case .elle: return "Elle gir"
        }
    }
    var cos: Double? {
        switch self {
        case .isitici: return 1
        case .kompanzasyon: return 0.95
        case .karisik: return 0.9
        case .motor: return 0.8
        case .elle: return nil
        }
    }
    var aciklama: String {
        switch self {
        case .isitici: return "Akımın tamamı işe dönüşür. cos φ = 1"
        case .kompanzasyon: return "Kompanzasyon panosu varsa bunu seçin. cos φ = 0,95"
        case .karisik: return "Emin değilseniz bunu seçin. cos φ = 0,9"
        case .motor: return "kW, motor etiketindeki mil gücüdür. Verim %90 alınır. cos φ = 0,8"
        case .elle: return "Etikette yazan cos φ değerini girin."
        }
    }
}

enum Besleme: String, Codable, CaseIterable, Identifiable {
    case aydinlatma, motor, trafo
    var id: String { rawValue }
    var ad: String {
        switch self {
        case .aydinlatma: return "Aydınlatma, priz"
        case .motor: return "Motor, makine"
        case .trafo: return "Trafo ile bina arası"
        }
    }
    var sinir: Double { switch self { case .aydinlatma: return 1.5; case .motor: return 3; case .trafo: return 5 } }
    var aciklama: String {
        switch self {
        case .aydinlatma: return "Gerilim düşümü sınırı %1,5. En küçük kesit 2,5 mm² alınır."
        case .motor: return "Gerilim düşümü sınırı %3."
        case .trafo: return "Kendi trafosu olan yapıda sınır %5."
        }
    }
}

enum Neden: String { case akim, dusum, kisa, min
    var ad: String { switch self { case .akim: return "akım taşıma"; case .dusum: return "gerilim düşümü"; case .kisa: return "kısa devre"; case .min: return "en küçük kesit kuralı" } }
}

struct Girdi: Equatable {
    var tip: KabloTipi = .nyy
    var ucFaz = true
    var birim: YukBirimi = .kw
    var yuk = 45.0
    var cos = 0.9
    var motor = false
    var besleme: Besleme = .motor
    var uzunluk = 50.0
    var doseme: Doseme = .e
    var sicaklik = 30
    var nemliToprak = false
    var kisaDevreKA = 0.0
    var sure = 0.1
    var nhSigorta = false

    var ucFazli: Bool { tip.ortaGerilim || ucFaz }
    var gerilim: Double { tip.ortaGerilim ? 33000 : ucFaz ? 400 : 230 }
    var verim: Double { motor ? 0.9 : 1 }
    var yukAkimi: Double {
        birim == .amper ? yuk : yuk * 1000 / ((ucFazli ? 3.0.squareRoot() : 1) * gerilim * cos * verim)
    }
    var dusumSiniri: Double? { tip.ortaGerilim ? nil : besleme.sinir }
    /// Kısa devreye dayanmak için gereken en küçük kesit
    var kisaDevreKesiti: Double { kisaDevreKA > 0 ? kisaDevreKA * 1000 * sure.squareRoot() / Tablo.kisaDevreK(tip) : 0 }
}

/// Bir kesitin verilen koşullardaki değerleri
struct Kesit {
    var sira: Int, mm2: Double, paralel: Int
    var tabloAkimi: Double, sicaklikK: Double, toprakK: Double, paralelK: Double
    var tasir: Double          // Iz (A)
    var direnc: Double, reaktans: Double
    var dusumV: Double, dusumYuzde: Double
}

struct Sonuc {
    var kesit: Kesit?
    var neden: Neden
    var yukAkimi: Double
    var sigorta: Double?
    var gerekenAkim: Double
}

enum Hesaplayici {
    static func kesit(_ g: Girdi, sira i: Int, paralel n: Int) -> Kesit {
        let t = g.tip, og = t.ortaGerilim, c = t.iletken == .bakir ? "c" : "a", y = t.yalitim == .pvc ? "p" : "x"
        let s = og ? Tablo.ogKesit[i] : Tablo.kesit[i]
        let isi = 1 + (t.iletken == .aluminyum ? 0.00403 : 0.00393) * ((t.yalitim == .pvc ? 70.0 : 90.0) - 20)
        let r20 = og ? Tablo.ogDirenc[c]![i] : Tablo.direnc[t == .nya ? "f" : c]![i]
        let r = r20 * isi * ((t.iletken == .bakir ? Tablo.deriBakir : Tablo.deriAluminyum)[s] ?? 1)
        let x = og ? Tablo.ogEnduktans[i] * 0.31416 : t.reaktans
        let d = g.doseme.rawValue
        let ref: Double
        if og { ref = Tablo.ogAkim[c + d]![i] }
        else { ref = ((g.ucFaz ? nil : Tablo.akim[d + c + y + "2"]) ?? Tablo.akim[d + c + y + "3"]!)[i] }
        let st = (g.doseme.toprakta ? Tablo.toprak : Tablo.hava)[g.sicaklik] ?? (1, 1)
        let ft = t.yalitim == .pvc ? st.0 : st.1
        let nt = g.nemliToprak && !og ? Tablo.nemli(g.doseme, t.yalitim) : 1
        let fg = Tablo.paralel(g.doseme, n)
        let sin = max(0, 1 - g.cos * g.cos).squareRoot()
        let dv = (g.ucFazli ? 3.0.squareRoot() : 2) * g.yukAkimi * (g.uzunluk / 1000) * (r * g.cos + x * sin) / Double(n)
        return Kesit(sira: i, mm2: s, paralel: n, tabloAkimi: ref, sicaklikK: ft, toprakK: nt, paralelK: fg,
                     tasir: ref * ft * nt * fg * Double(n), direnc: r, reaktans: x, dusumV: dv, dusumYuzde: dv / g.gerilim * 100)
    }

    /// Yük için en küçük uygun kesiti bulur
    static func kesitBul(_ g: Girdi) -> Sonuc {
        let og = g.tip.ortaGerilim, ib = g.yukAkimi, lim = g.dusumSiniri, sk = g.kisaDevreKesiti
        let sig = og ? nil : Tablo.sigorta.first { $0 >= ib - 1e-9 }
        let gereken = og ? ib : (sig ?? 0) * (g.nhSigorta ? 1.6 / 1.45 : 1)
        let yok = Int.max
        var son: [Neden: Int] = [:]
        for n in 1...9 {
            let liste = g.tip.sinir.map { kesit(g, sira: $0, paralel: n) }
            func ilk(_ f: (Kesit) -> Bool) -> Int { liste.first(where: f)?.sira ?? yok }
            var m: [Neden: Int] = [
                .akim: ilk { (og || sig != nil) && $0.tasir >= gereken - 1e-6 },
                .dusum: ilk { lim == nil || $0.dusumYuzde <= lim! + 1e-9 },
                .kisa: ilk { $0.mm2 >= sk },
                .min: ilk { g.besleme != .aydinlatma || og || $0.mm2 >= 2.5 },
            ]
            let ix = m.values.max()!
            // Paralel kablo ancak 50 mm² ve üstünde kullanılır
            if n > 1, ix != yok, (og ? Tablo.ogKesit : Tablo.kesit)[ix] < 50 { break }
            son = m
            // Yalnızca gerilim düşümü için ikiden fazla kablo önerilmez
            if ix != yok, n > 2, m[.dusum] == ix, m[.akim]! < ix { m[.dusum] = yok; son = m; break }
            if ix != yok {
                let neden = [Neden.akim, .dusum, .kisa, .min].first { m[$0] == ix }!
                return Sonuc(kesit: kesit(g, sira: ix, paralel: n), neden: neden, yukAkimi: ib, sigorta: sig, gerekenAkim: gereken)
            }
            if m[.kisa] == yok { break }
        }
        let neden: Neden = son[.kisa] == yok ? .kisa : (!og && sig == nil) || son[.akim] == yok ? .akim : .dusum
        return Sonuc(kesit: nil, neden: neden, yukAkimi: ib, sigorta: sig, gerekenAkim: gereken)
    }
}

/// Var olan bir kablonun kontrolü
struct KontrolGirdi: Equatable {
    var hat = Girdi()
    var mm2 = 16.0
    var paralel = 1
    var salter: Double?        // nil ise şalter kontrol edilmez
}

struct KontrolSatiri: Identifiable {
    enum Durum { case uygun, degil, bakilmadi }
    var id: String { baslik }
    var baslik: String, aciklama: String, durum: Durum
}

struct KontrolSonuc {
    var kesit: Kesit
    var yukAkimi: Double
    var satirlar: [KontrolSatiri]
    var enBuyukSalter: Double?
    var uygun: Bool { !satirlar.contains { $0.durum == .degil } }
}

extension Hesaplayici {
    static func kontrol(_ k: KontrolGirdi) -> KontrolSonuc? {
        let g = k.hat, og = g.tip.ortaGerilim, liste = og ? Tablo.ogKesit : Tablo.kesit
        guard let i = liste.firstIndex(of: k.mm2), g.tip.sinir.contains(i) else { return nil }
        let s = kesit(g, sira: i, paralel: k.paralel), ib = g.yukAkimi
        var r: [KontrolSatiri] = []
        func ekle(_ b: String, _ a: String, _ d: Bool?) { r.append(.init(baslik: b, aciklama: a, durum: d == nil ? .bakilmadi : d! ? .uygun : .degil)) }
        let tasir = Yazi.sayi(s.tasir, 0), yuk = Yazi.sayi(ib)
        ekle("Kablo yükü taşıyor mu?", "Yük \(yuk) A, kablo \(tasir) A taşır.", ib <= s.tasir + 1e-6)
        let kat = g.nhSigorta ? 1.6 / 1.45 : 1
        let enBuyuk = og ? nil : Tablo.sigorta.last { $0 * kat <= s.tasir + 1e-6 }
        if !og {
            if let sal = k.salter {
                ekle("Şalter kabloyu koruyor mu?", "Şalter \(Yazi.sayi(sal)) A. " + (enBuyuk.map { "Bu kabloya en fazla \(Yazi.sayi($0)) A konur." } ?? "Bu kablo için uygun şalter yok."), sal * kat <= s.tasir + 1e-6)
                ekle("Şalter yüke yetiyor mu?", "Yük \(yuk) A, şalter \(Yazi.sayi(sal)) A.", sal >= ib - 1e-6)
            } else { ekle("Şalter kabloyu koruyor mu?", "Şalter değeri girilmedi.", nil) }
        }
        if let lim = g.dusumSiniri {
            ekle("Gerilim düşümü sınırda mı?", "Düşüm \(Yazi.yuzde(s.dusumYuzde)), sınır %\(Yazi.sayi(lim)).", s.dusumYuzde <= lim + 1e-9)
        } else { ekle("Gerilim düşümü", "Düşüm \(Yazi.yuzde(s.dusumYuzde)). 33 kV için sınır uygulanmaz.", nil) }
        if g.besleme == .aydinlatma && !og && k.mm2 < 2.5 { ekle("En küçük kesit", "Aydınlatma ve priz hattında en az 2,5 mm² alınır.", false) }
        // Paralel kabloda akımın tamamının tek kablodan geçtiği kabul edilir, güvenli taraftır
        if g.kisaDevreKesiti > 0 { ekle("Kısa devreye dayanıyor mu?", "En az \(Yazi.sayi(g.kisaDevreKesiti)) mm² gerekir.", k.mm2 >= g.kisaDevreKesiti) }
        else { ekle("Kısa devre", "Kısa devre akımı girilmedi.", nil) }
        return KontrolSonuc(kesit: s, yukAkimi: ib, satirlar: r, enBuyukSalter: enBuyuk)
    }
}

extension Hesaplayici {
    /// Aynı sayıda kabloyla bütün kontrolleri geçen en küçük kesit
    static func uygunKesit(_ k: KontrolGirdi) -> Kesit? {
        for s in k.hat.tip.kesitler {
            var y = k; y.mm2 = s
            if let r = kontrol(y), r.uygun { return r.kesit }
        }
        return nil
    }

    /// Uygun olmayan hat için ne yapılacağını söyler
    static func cozum(_ k: KontrolGirdi) -> String {
        guard let s = kontrol(k), !s.uygun else { return "" }
        func ad(_ x: Kesit) -> String { Yazi.kabloKisa(k.hat.tip, ucFaz: k.hat.ucFazli, x) }
        guard !k.hat.tip.ortaGerilim, let sal = k.salter else {
            return uygunKesit(k).map { "Kabloyu \(ad($0)) yapın." } ?? "Başka kablo tipi ya da paralel kablo deneyin."
        }
        // Yalnızca şalteri değiştirmek yetiyor mu?
        let aday = Tablo.sigorta.filter { $0 >= s.yukAkimi - 1e-6 }
        let salter = (sal > (s.enBuyukSalter ?? 0) ? aday.reversed() : aday).first { a in
            var y = k; y.salter = a
            return kontrol(y)?.uygun == true
        }
        var yeni = k
        if sal < s.yukAkimi, let a = aday.first { yeni.salter = a }
        let kablo = uygunKesit(yeni)
        if let salter {
            let bas = sal > salter ? "En fazla \(Yazi.sayi(salter)) A şalter takın" : "Şalteri \(Yazi.sayi(salter)) A yapın"
            if sal > salter, let kablo { return bas + " ya da kabloyu \(ad(kablo)) yapın." }
            return bas + "."
        }
        if let kablo {
            return yeni.salter == sal ? "Kabloyu \(ad(kablo)) yapın." : "Şalteri \(Yazi.sayi(yeni.salter!)) A, kabloyu \(ad(kablo)) yapın."
        }
        return "Başka kablo tipi ya da paralel kablo deneyin."
    }
}
