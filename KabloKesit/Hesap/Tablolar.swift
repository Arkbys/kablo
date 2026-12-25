import Foundation

// Akım taşıma değerleri: IEC 60364-5-52, 30 °C hava / 20 °C toprak, toprak 2,5 K·m/W.
// 33 kV değerleri 20,3/35 kV üretici kataloglarındandır (üçgen dizilim, toprak 1 K·m/W).

enum Iletken: String, Codable { case bakir, aluminyum }
enum Yalitim: String, Codable { case pvc, xlpe }

enum Doseme: String, Codable, CaseIterable, Identifiable {
    case b1 = "B1", b2 = "B2", c = "C", e = "E", f = "F", d1 = "D1", d2 = "D2"
    var id: String { rawValue }
    var toprakta: Bool { self == .d1 || self == .d2 }
    var ad: String {
        switch self {
        case .b1, .b2: return "Boru içi"
        case .c: return "Duvar üstü"
        case .e: return "Kablo tavası"
        case .f: return "Kablo tavası, üçgen dizili"
        case .d1: return "Toprakta boru"
        case .d2: return "Toprağa gömülü"
        }
    }
}

enum KabloTipi: String, Codable, CaseIterable, Identifiable {
    case nya = "NYA", nym = "NYM", nyy = "NYY", n2xh = "N2XH", n2xh1 = "N2XH1", n2xy = "N2XY"
    case nayy = "NAYY", na2xy = "NA2XY", n2xsy = "N2XSY", na2xsy = "NA2XSY"
    var id: String { rawValue }

    var ad: String {
        switch self {
        case .nya: return "NYA / NYAF"
        case .n2xh1: return "N2XH tek damarlı"
        case .n2xsy: return "N2XSY 33 kV"
        case .na2xsy: return "NA2XSY 33 kV"
        default: return rawValue
        }
    }
    var aciklama: String {
        switch self {
        case .nya: return "Bakır, PVC, tek damarlı. Yalnızca boru içinde."
        case .nym: return "Bakır, PVC. Bina içi tesisat, toprağa döşenmez."
        case .nyy: return "Bakır, PVC. Bina içi, tava ve toprak."
        case .n2xh: return "Bakır, halojensiz. AVM ve hastane gibi kalabalık yapılar."
        case .n2xh1: return "Bakır, halojensiz, her faz ayrı kablo. Trafo ve ana pano çıkışı. 25 mm²’den başlar."
        case .n2xy: return "Bakır, XLPE. NYY’den fazla akım taşır."
        case .nayy: return "Alüminyum, PVC. 16 mm²’den başlar."
        case .na2xy: return "Alüminyum, XLPE. 16 mm²’den başlar."
        case .n2xsy: return "Bakır, 20,3/35 kV, tek damarlı üç kablo."
        case .na2xsy: return "Alüminyum, 20,3/35 kV, tek damarlı üç kablo."
        }
    }
    var iletken: Iletken { [.nayy, .na2xy, .na2xsy].contains(self) ? .aluminyum : .bakir }
    var yalitim: Yalitim { [.nya, .nym, .nyy, .nayy].contains(self) ? .pvc : .xlpe }
    var ortaGerilim: Bool { self == .n2xsy || self == .na2xsy }
    var tekDamarli: Bool { self == .nya || self == .n2xh1 }
    var reaktans: Double { self == .n2xh1 ? 0.09 : 0.08 }
    var dosemeler: [Doseme] {
        switch self {
        case .nya: return [.b1]
        case .nym: return [.b2, .c, .e]
        case .n2xh: return [.e, .c, .b2]
        case .n2xh1: return [.f]
        case .n2xsy, .na2xsy: return [.d2, .e]
        default: return [.e, .c, .b2, .d1, .d2]
        }
    }
    /// Kesit listesindeki ilk ve son sıra
    var sinir: ClosedRange<Int> {
        switch self {
        case .nym: return 0...7
        case .n2xh1: return 6...14
        case .nayy, .na2xy: return 5...14
        case .n2xsy, .na2xsy: return 0...(Tablo.ogKesit.count - 1)
        default: return 0...14
        }
    }
    var kesitler: [Double] { let t = ortaGerilim ? Tablo.ogKesit : Tablo.kesit; return Array(t[sinir]) }
}

enum Tablo {
    static let kesit: [Double] = [1.5, 2.5, 4, 6, 10, 16, 25, 35, 50, 70, 95, 120, 150, 185, 240]
    static let sigorta: [Double] = [10, 16, 20, 25, 32, 40, 50, 63, 80, 100, 125, 160, 200, 250, 315, 400, 500, 630, 800, 1000, 1250, 1600, 2000]
    private static func al(_ a: [Double]) -> [Double] { [0, 0, 0, 0, 0] + a }

    /// Anahtar: döşeme - iletken (c/a) - yalıtım (p/x) - yüklü damar
    static let akim: [String: [Double]] = [
        "B1cp3": [15.5, 21, 28, 36, 50, 68, 89, 110, 134, 171, 207, 239, 262, 296, 346],
        "B1cp2": [17.5, 24, 32, 41, 57, 76, 101, 125, 151, 192, 232, 269, 300, 341, 400],
        "B2cp3": [15, 20, 27, 34, 46, 62, 80, 99, 118, 149, 179, 206, 225, 255, 297],
        "B2cp2": [16.5, 23, 30, 38, 52, 69, 90, 111, 133, 168, 201, 232, 258, 294, 344],
        "B2cx3": [19.5, 26, 35, 44, 60, 80, 105, 128, 154, 194, 233, 268, 300, 340, 398],
        "B2cx2": [22, 30, 40, 51, 69, 91, 119, 146, 175, 221, 265, 305, 334, 384, 459],
        "B2ap3": al([48, 62, 77, 92, 116, 139, 160, 176, 199, 232]),
        "B2ax3": al([64, 84, 103, 124, 156, 188, 216, 240, 272, 318]),
        "Ccp3": [17.5, 24, 32, 41, 57, 76, 96, 119, 144, 184, 223, 259, 299, 341, 403],
        "Ccp2": [19.5, 27, 36, 46, 63, 85, 112, 138, 168, 213, 258, 299, 344, 392, 461],
        "Ccx3": [22, 30, 40, 52, 71, 96, 119, 147, 179, 229, 278, 322, 371, 424, 500],
        "Ccx2": [24, 33, 45, 58, 80, 107, 138, 171, 207, 268, 328, 382, 441, 506, 599],
        "Cap3": al([59, 73, 90, 110, 140, 170, 197, 227, 259, 305]),
        "Cax3": al([76, 90, 112, 136, 174, 211, 245, 283, 323, 382]),
        "Ecp3": [18.5, 25, 34, 43, 60, 80, 101, 126, 153, 196, 238, 276, 318, 362, 430],
        "Ecp2": [22, 30, 40, 51, 70, 94, 119, 148, 180, 232, 282, 328, 379, 434, 514],
        "Ecx3": [23, 32, 42, 54, 75, 100, 127, 158, 192, 246, 298, 346, 399, 456, 538],
        "Ecx2": [26, 36, 49, 63, 86, 115, 149, 185, 225, 289, 352, 410, 473, 542, 641],
        "Eap3": al([61, 78, 96, 117, 150, 183, 212, 245, 280, 330]),
        "Eax3": al([77, 97, 120, 146, 187, 227, 263, 304, 347, 409]),
        "Fcx3": [0, 0, 0, 0, 0, 0, 135, 169, 207, 268, 328, 383, 444, 510, 607],
        "D1cp3": [18, 24, 30, 38, 50, 64, 82, 98, 116, 143, 169, 192, 217, 243, 280],
        "D1cx3": [21, 28, 36, 44, 58, 75, 96, 115, 135, 167, 197, 223, 251, 281, 324],
        "D1ap3": al([50, 64, 77, 91, 112, 132, 150, 169, 190, 218]),
        "D1ax3": al([59, 75, 90, 106, 130, 154, 174, 197, 220, 253]),
        "D2cp3": [19, 24, 33, 41, 54, 70, 92, 110, 130, 162, 193, 220, 246, 278, 320],
        "D2cx3": [23, 30, 39, 49, 65, 84, 107, 129, 153, 188, 226, 257, 287, 324, 375],
        "D2ap3": al([53, 69, 83, 99, 122, 148, 169, 189, 214, 250]),
        "D2ax3": al([64, 82, 98, 117, 144, 172, 197, 220, 250, 290]),
    ]

    // 20 °C direnç (Ω/km), IEC 60228: c bakır, f ince telli bakır, a alüminyum
    static let direnc: [String: [Double]] = [
        "c": [12.1, 7.41, 4.61, 3.08, 1.83, 1.15, 0.727, 0.524, 0.387, 0.268, 0.193, 0.153, 0.124, 0.0991, 0.0754],
        "f": [13.3, 7.98, 4.95, 3.3, 1.91, 1.21, 0.78, 0.554, 0.386, 0.272, 0.206, 0.161, 0.129, 0.106, 0.0801],
        "a": al([1.91, 1.2, 0.868, 0.641, 0.443, 0.32, 0.253, 0.206, 0.164, 0.125]),
    ]
    /// Büyük kesitte alternatif akım direnci daha yüksektir (deri etkisi)
    static let deriBakir: [Double: Double] = [120: 1.011, 150: 1.012, 185: 1.014, 240: 1.03, 300: 1.047, 400: 1.07]
    static let deriAluminyum: [Double: Double] = [185: 1.006, 240: 1.013, 300: 1.018, 400: 1.018]

    // 20,3/35 kV
    static let ogKesit: [Double] = [35, 50, 70, 95, 120, 150, 185, 240, 300, 400]
    static let ogEkran: [Double] = [16, 16, 16, 16, 16, 25, 25, 25, 25, 35]
    static let ogEnduktans: [Double] = [0.51, 0.49, 0.46, 0.44, 0.42, 0.41, 0.39, 0.38, 0.37, 0.35]
    static let ogAkim: [String: [Double]] = [
        "cD2": [190, 225, 275, 330, 375, 420, 470, 550, 586, 660], "cE": [198, 238, 296, 361, 417, 473, 543, 641, 735, 845],
        "aD2": [135, 175, 210, 255, 290, 320, 365, 425, 475, 540], "aE": [154, 184, 230, 280, 324, 368, 424, 502, 565, 660],
    ]
    static let ogDirenc: [String: [Double]] = [
        "c": [0.524, 0.387, 0.268, 0.193, 0.153, 0.124, 0.0991, 0.0754, 0.0601, 0.047],
        "a": [0.868, 0.641, 0.443, 0.32, 0.253, 0.206, 0.164, 0.125, 0.1, 0.0788],
    ]

    // Sıcaklık katsayısı: (PVC, XLPE)
    static let hava: [Int: (Double, Double)] = [10: (1.22, 1.15), 15: (1.17, 1.12), 20: (1.12, 1.08), 25: (1.06, 1.04), 30: (1, 1), 35: (0.94, 0.96), 40: (0.87, 0.91), 45: (0.79, 0.87), 50: (0.71, 0.82), 55: (0.61, 0.76), 60: (0.5, 0.71)]
    static let toprak: [Int: (Double, Double)] = [10: (1.1, 1.07), 15: (1.05, 1.04), 20: (1, 1), 25: (0.95, 0.96), 30: (0.89, 0.93), 35: (0.84, 0.89), 40: (0.77, 0.85)]
    static func sicakliklar(_ d: Doseme) -> [Int] { (d.toprakta ? toprak : hava).keys.sorted() }

    /// Paralel kabloların birbirini ısıtması
    static func paralel(_ d: Doseme, _ n: Int) -> Double {
        let t: [Double]
        switch d {
        case .b1, .b2: t = [1, 0.8, 0.7, 0.65, 0.6, 0.57, 0.54, 0.52, 0.5]
        case .c: t = [1, 0.85, 0.79, 0.75, 0.73, 0.72, 0.72, 0.71, 0.7]
        case .e, .f: t = [1, 0.88, 0.82, 0.77, 0.75, 0.73, 0.73, 0.72, 0.72]
        case .d1: t = [1, 0.85, 0.75, 0.7, 0.65, 0.6, 0.57, 0.54, 0.52]
        case .d2: t = [1, 0.75, 0.65, 0.6, 0.55, 0.5, 0.45, 0.43, 0.41]
        }
        return t[min(max(n, 1), 9) - 1]
    }
    /// Normal, nemli toprak çarpanı (1 K·m/W). D2 için üretici toprak tablolarını aşmayacak değer.
    static func nemli(_ d: Doseme, _ y: Yalitim) -> Double {
        switch d {
        case .d1: return 1.18
        case .d2: return y == .pvc ? 1.39 : 1.3
        default: return 1
        }
    }
    static func kisaDevreK(_ t: KabloTipi) -> Double {
        switch (t.iletken, t.yalitim) {
        case (.bakir, .pvc): return 115
        case (.bakir, .xlpe): return 143
        case (.aluminyum, .pvc): return 76
        case (.aluminyum, .xlpe): return 94
        }
    }
}
