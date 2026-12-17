import Foundation
import CoreFoundation
#if canImport(UIKit)
import UIKit
#endif
#if canImport(AVFoundation)
import AVFoundation
#endif

public enum HapticLevel: String, Codable, CaseIterable, Sendable {
    case off = "off"
    case light = "light"
    case medium = "medium"
    case tok = "tok"
    case heavy = "heavy"

    public var title: String {
        switch self {
        case .off: return "Kapalı"
        case .light: return "Hafif"
        case .medium: return "Orta"
        case .tok: return "Tok (Mekanik)"
        case .heavy: return "Güçlü"
        }
    }
}

public enum KeyboardAppearanceMode: String, Codable, CaseIterable, Sendable {
    case system = "system"
    case light = "light"
    case dark = "dark"

    public var title: String {
        switch self {
        case .system: return "Otomatik"
        case .light: return "Açık Tema"
        case .dark: return "Koyu Tema"
        }
    }
}

public enum KeyboardTheme: String, Codable, CaseIterable, Sendable {
    case iosAuto = "iosAuto"
    case softGraphite = "softGraphite"
    case minimalOLED = "minimalOLED"
    case pureOLED = "pureOLED"

    public var title: String {
        switch self {
        case .iosAuto: return "Orijinal iOS (Cam)"
        case .softGraphite: return "Derin Antrasit"
        case .minimalOLED: return "Çerçevesiz Minimal"
        case .pureOLED: return "Yüksek Kontrast (OLED)"
        }
    }

    public init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        switch raw {
        case "softGraphite": self = .softGraphite
        case "minimalOLED": self = .minimalOLED
        case "pureOLED": self = .pureOLED
        default: self = .iosAuto // seamlessly migrates legacy iosDark / iosLight -> iosAuto
        }
    }
}

public enum HeightPreset: String, Codable, CaseIterable, Sendable {
    case compact = "compact"
    case standard = "standard"
    case tall = "tall"

    public var title: String {
        switch self {
        case .compact: return "Kompakt"
        case .standard: return "Standart"
        case .tall: return "Yüksek"
        }
    }

    public var portraitKeyAreaHeight: CGFloat {
        switch self {
        case .compact: return 226
        case .standard: return 244
        case .tall: return 262
        }
    }

    public var landscapeKeyAreaHeight: CGFloat {
        switch self {
        case .compact: return 160
        case .standard: return 172
        case .tall: return 184
        }
    }
}

public enum CursorSpeed: String, Codable, CaseIterable, Sendable {
    case precise = "precise"
    case balanced = "balanced"
    case fast = "fast"

    public var title: String {
        switch self {
        case .precise: return "Hassas"
        case .balanced: return "Dengeli"
        case .fast: return "Hızlı"
        }
    }

    public var pointsPerCharacter: CGFloat {
        switch self {
        case .precise: return 10.5
        case .balanced: return 8.0
        case .fast: return 5.5
        }
    }

    public var pointsPerLine: CGFloat {
        switch self {
        case .precise: return 23.0
        case .balanced: return 17.5
        case .fast: return 12.5
        }
    }
}

public enum OneHandedMode: String, Codable, CaseIterable, Sendable {
    case off = "off"
    case right = "right"
    case left = "left"

    public var title: String {
        switch self {
        case .off: return "Tam Genişlik"
        case .right: return "Sağa Yaslı (Sağ El)"
        case .left: return "Sola Yaslı (Sol El)"
        }
    }
}

public struct TextShortcut: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var trigger: String
    public var expansion: String

    public init(id: UUID = UUID(), trigger: String, expansion: String) {
        self.id = id
        self.trigger = trigger.trimmingCharacters(in: .whitespacesAndNewlines)
        self.expansion = expansion.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

public struct ShadowKeySettings: Codable, Equatable, Sendable {
    public var haptic: HapticLevel = .tok
    public var keyClickSound: Bool = false
    public var showNumberRow: Bool = true
    public var autoCapitalize: Bool = true
    public var doubleSpacePeriod: Bool = true
    public var predictiveText: Bool = true
    public var autoCorrectOnSpace: Bool = false
    public var swipeTyping: Bool = true
    public var smartKeyHitbox: Bool = true
    public var longPressSymbols: Bool = true
    public var showSymbolHints: Bool = false
    public var showSpacebarLabel: Bool = true
    public var oneHandedMode: OneHandedMode = .off
    public var appearanceMode: KeyboardAppearanceMode = .system
    public var appAppearanceMode: KeyboardAppearanceMode = .system
    public var theme: KeyboardTheme = .iosAuto
    public var heightPreset: HeightPreset = .standard
    public var heightOffset: Double = 0
    public var cursorSpeed: CursorSpeed = .balanced
    public var maxHistoryCount: Int = 40

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        haptic = try c.decodeIfPresent(HapticLevel.self, forKey: .haptic) ?? .tok
        keyClickSound = try c.decodeIfPresent(Bool.self, forKey: .keyClickSound) ?? false
        showNumberRow = try c.decodeIfPresent(Bool.self, forKey: .showNumberRow) ?? true
        autoCapitalize = try c.decodeIfPresent(Bool.self, forKey: .autoCapitalize) ?? true
        doubleSpacePeriod = try c.decodeIfPresent(Bool.self, forKey: .doubleSpacePeriod) ?? true
        predictiveText = try c.decodeIfPresent(Bool.self, forKey: .predictiveText) ?? true
        autoCorrectOnSpace = try c.decodeIfPresent(Bool.self, forKey: .autoCorrectOnSpace) ?? false
        swipeTyping = try c.decodeIfPresent(Bool.self, forKey: .swipeTyping) ?? true
        smartKeyHitbox = try c.decodeIfPresent(Bool.self, forKey: .smartKeyHitbox) ?? true
        longPressSymbols = try c.decodeIfPresent(Bool.self, forKey: .longPressSymbols) ?? true
        showSymbolHints = try c.decodeIfPresent(Bool.self, forKey: .showSymbolHints) ?? false
        showSpacebarLabel = try c.decodeIfPresent(Bool.self, forKey: .showSpacebarLabel) ?? true
        oneHandedMode = try c.decodeIfPresent(OneHandedMode.self, forKey: .oneHandedMode) ?? .off
        appearanceMode = try c.decodeIfPresent(KeyboardAppearanceMode.self, forKey: .appearanceMode) ?? .system
        appAppearanceMode = try c.decodeIfPresent(KeyboardAppearanceMode.self, forKey: .appAppearanceMode) ?? .system
        theme = try c.decodeIfPresent(KeyboardTheme.self, forKey: .theme) ?? .iosAuto
        heightPreset = try c.decodeIfPresent(HeightPreset.self, forKey: .heightPreset) ?? .standard
        heightOffset = try c.decodeIfPresent(Double.self, forKey: .heightOffset) ?? 0
        cursorSpeed = try c.decodeIfPresent(CursorSpeed.self, forKey: .cursorSpeed) ?? .balanced
        maxHistoryCount = try c.decodeIfPresent(Int.self, forKey: .maxHistoryCount) ?? 40
    }
}

public struct LearnedWordEntry: Identifiable, Equatable, Sendable {
    public var id: String { word }
    public let word: String
    public let count: Int

    public init(word: String, count: Int) {
        self.word = word
        self.count = count
    }
}

public enum IBANCheckResult: Equatable, Sendable {
    case valid(compact: String)
    case invalidLength(totalChars: Int)
    case invalidChecksum
}

public struct ClipItem: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var text: String
    public var title: String?
    public var isPinned: Bool
    public var createdAt: Date

    public init(id: UUID = UUID(), text: String, title: String? = nil, isPinned: Bool = false, createdAt: Date = Date()) {
        self.id = id
        self.text = text
        let cleanTitle = title?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.title = (cleanTitle?.isEmpty == false) ? cleanTitle : nil
        self.isPinned = isPinned
        self.createdAt = createdAt
    }

    public var ibanCheck: IBANCheckResult? {
        ShadowKeyText.inspectTurkishIBAN(in: text)
    }

    public var compactIBAN: String? {
        if case .valid(let compact) = ibanCheck {
            return compact
        }
        return nil
    }

    public var hasInvalidIBAN: Bool {
        switch ibanCheck {
        case .invalidLength, .invalidChecksum:
            return true
        default:
            return false
        }
    }

    public var invalidIBANWarningText: String? {
        switch ibanCheck {
        case .invalidLength(let total):
            return "Eksik/Fazla IBAN (\(total)/26 hane)"
        case .invalidChecksum:
            return "Hatalı IBAN (MOD-97 uyuşmuyor)"
        default:
            return nil
        }
    }

    public var compactPhone: String? {
        ShadowKeyText.extractCleanTurkishPhone(from: text)
    }

    public var extractedOTP: String? {
        ShadowKeyText.extractOTPCode(from: text)
    }

    public var badgeLabel: String? {
        if let title, !title.isEmpty { return title }
        switch ibanCheck {
        case .valid:
            return "IBAN"
        case .invalidLength:
            return "⚠️ Eksik IBAN"
        case .invalidChecksum:
            return "⚠️ Hatalı IBAN"
        case .none:
            break
        }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") {
            return "Link"
        }
        if trimmed.contains("@"), trimmed.contains("."), !trimmed.contains(" ") {
            return "E-posta"
        }
        if compactPhone != nil {
            return "Telefon"
        }
        if extractedOTP != nil {
            return "Kod"
        }
        return nil
    }
}

public enum ShadowKeyText {
    public static let trLocale = Locale(identifier: "tr_TR")

    // MARK: - 1:1 Native Apple iOS Turkish Symbol Keyplanes (Extracted from iOS 27 TextInput_tr + Keyboard-default.plist)

    /// Page 1 (`123`): Exact 1:1 Apple iOS Turkish `Numbers` 3-row symbol grid (+ Row 4 ABC/Space/Return).
    public static let iosTurkishSymbols1Row1 = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
    public static let iosTurkishSymbols1Row2 = ["-", "/", ":", ";", "(", ")", "₺", "&", "@", "\""]
    public static let iosTurkishSymbols1Row3 = [".", ",", "?", "!", "'"]

    /// Page 2 (`#+=`): Exact 1:1 Apple iOS Turkish `Symbols` 3-row symbol grid (+ Row 4 ABC/±∞/Space/Return).
    public static let iosTurkishSymbols2Row1 = ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="]
    public static let iosTurkishSymbols2Row2 = ["_", "\\", "|", "~", "<", ">", "€", "$", "£", "•"]
    public static let iosTurkishSymbols2Row3 = [".", ",", "?", "!", "'"]

    /// Page 3 (`±∞`): Extra NumBoard Power Symbols page housing remaining math, arrows, crypto & legal symbols.
    public static let extraSymbols3Row1 = ["±", "×", "÷", "≈", "≠", "≤", "≥", "√", "∞", "°"]
    public static let extraSymbols3Row2 = ["←", "→", "↑", "↓", "«", "»", "₿", "¥", "¢", "₽"]
    public static let extraSymbols3Row3 = ["`", "…", "§", "‰", "©", "®", "™"]

    /// Native Apple iOS long-press popup variants on `123` and `#+=` keys (`Keyboard-tr.plist` + `Keyboard-default.plist`).
    public static func iosSymbolLongPressVariants(for key: String) -> [String] {
        switch key {
        case "0": return ["°"]
        case "-": return ["–", "—", "•"]
        case "/": return ["\\"]
        case "₺": return ["$", "€", "¥", "£", "₽", "₩"]
        case "&": return ["§"]
        case "\"": return ["”", "“", "„", "»", "«"]
        case ".": return ["…"]
        case "?": return ["¿"]
        case "!": return ["¡"]
        case "'": return ["’", "‘", "`"]
        case "%": return ["‰"]
        case "€": return ["$", "£", "¥", "₩", "₽"]
        case "$": return ["€", "£", "¥", "₩", "₽", "¢"]
        case "£": return ["€", "$", "¥", "₩", "₽"]
        case "+": return ["±"]
        case "=": return ["≠", "≈"]
        case "<": return ["≤", "«"]
        case ">": return ["≥", "»"]
        case "•": return ["°", "▪"]
        default: return []
        }
    }

    /// Native Apple iOS Turkish Q letter diacritic long-press variants (`Keyboard-tr.plist` `Roman-Accent-*`).
    public static func iosTurkishLetterAccents(forLower letter: String) -> [String] {
        switch letter {
        case "a": return ["â"]
        case "c": return ["ç"]
        case "g": return ["ğ"]
        case "ı": return ["i", "î"]
        case "i": return ["î", "ı"]
        case "o": return ["ö", "ô"]
        case "ö": return ["ô"]
        case "s": return ["ş", "ß"]
        case "u": return ["ü", "û"]
        case "ü": return ["û"]
        default: return []
        }
    }

    public static func upper(_ text: String) -> String {
        text.uppercased(with: trLocale)
    }

    public static func lower(_ text: String) -> String {
        text.lowercased(with: trLocale)
    }

    public static func titleCase(_ text: String) -> String {
        var result = ""
        result.reserveCapacity(text.count)
        var capitalizeNext = true
        for ch in text {
            if ch.isWhitespace || ch == "-" || ch == "/" || ch == "(" {
                result.append(ch)
                capitalizeNext = true
            } else if capitalizeNext && ch.isLetter {
                result.append(contentsOf: upper(String(ch)))
                capitalizeNext = false
            } else {
                result.append(contentsOf: lower(String(ch)))
            }
        }
        return result
    }

    public static func cycleCase(_ text: String) -> String {
        let low = lower(text)
        let up = upper(text)
        if text == low {
            return titleCase(text)
        } else if text != up {
            return up
        } else {
            return low
        }
    }

    /// ISO 13616 MOD-97 IBAN checksum validator (works offline in <0.005 ms without BigInt).
    public static func validateIBANMod97(_ compactIBAN: String) -> Bool {
        let clean = compactIBAN
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")
            .uppercased()
        guard clean.count >= 15, clean.count <= 34 else { return false }
        let chars = Array(clean)
        guard chars[0].isASCII && chars[0].isLetter,
              chars[1].isASCII && chars[1].isLetter,
              chars[2].isNumber, chars[3].isNumber else { return false }

        let rearranged = Array(chars[4...]) + Array(chars[0..<4])
        var remainder = 0
        for ch in rearranged {
            guard let ascii = ch.asciiValue else { return false }
            if ascii >= 48 && ascii <= 57 {
                remainder = (remainder * 10 + Int(ascii - 48)) % 97
            } else if ascii >= 65 && ascii <= 90 {
                let val = Int(ascii - 55) // 'A'=10 ... 'Z'=35 (always 2 digits)
                remainder = (remainder * 100 + val) % 97
            } else {
                return false
            }
        }
        return remainder == 1
    }

    /// Inspects text for a Turkish IBAN (`TR` + 24 digits = 26 chars) or an accidentally truncated/mistyped TR IBAN (`TR` + 16..30 digits).
    public static func inspectTurkishIBAN(in raw: String) -> IBANCheckResult? {
        let upperRaw = raw.uppercased()
        guard upperRaw.contains("TR") else { return nil }
        let chars = Array(upperRaw)
        var firstFailure: IBANCheckResult?
        var i = 0

        while i + 1 < chars.count {
            let prevIsAlnum = (i > 0) && (chars[i - 1].isLetter || chars[i - 1].isNumber)
            if !prevIsAlnum && chars[i] == "T" && chars[i + 1] == "R" {
                var digits = ""
                var scan = i + 2
                while scan < chars.count && digits.count <= 32 {
                    let ch = chars[scan]
                    if ch.isNumber {
                        digits.append(ch)
                    } else if ch == " " || ch == "-" {
                        // skip formatting separator
                    } else {
                        break
                    }
                    scan += 1
                }
                let endedCleanly = (scan == chars.count) || (!chars[scan].isNumber && !chars[scan].isLetter)
                if endedCleanly {
                    if digits.count == 24 {
                        let candidate = "TR" + digits
                        if validateIBANMod97(candidate) {
                            return .valid(compact: candidate)
                        } else if firstFailure == nil {
                            firstFailure = .invalidChecksum
                        }
                    } else if (16...30).contains(digits.count), firstFailure == nil {
                        firstFailure = .invalidLength(totalChars: 2 + digits.count)
                    }
                }
            }
            i += 1
        }
        return firstFailure
    }

    public static func extractCompactIBAN(from raw: String) -> String? {
        if case .valid(let compact) = inspectTurkishIBAN(in: raw) {
            return compact
        }
        return nil
    }

    public static func extractCleanTurkishPhone(from raw: String) -> String? {
        if inspectTurkishIBAN(in: raw) != nil { return nil }
        let chars = Array(raw)
        let allowedSep: Set<Character> = [" ", "-", "(", ")", "."]
        var i = 0

        while i < chars.count {
            let c = chars[i]
            let prevIsAlnum = (i > 0) && (chars[i - 1].isNumber || chars[i - 1].isLetter)
            if !prevIsAlnum && (c == "+" || c.isNumber) {
                let hasPlus = (c == "+")
                var j = hasPlus ? (i + 1) : i
                var digits = ""
                while j < chars.count && digits.count <= 13 {
                    let cj = chars[j]
                    if cj.isNumber {
                        digits.append(cj)
                    } else if allowedSep.contains(cj) {
                        // skip phone formatting separator
                    } else {
                        break
                    }
                    j += 1
                }
                let nextIsAlnum = (j < chars.count) && (chars[j].isNumber || chars[j].isLetter)
                if !nextIsAlnum {
                    // Normalize +90 / 0090 / 90 / 05XX / 5XX / 02XX / 03XX / 04XX / 0850 into clean 11-digit 0XXXXXXXXXX
                    var candidate: String?
                    if digits.count == 12 && digits.hasPrefix("90") {
                        candidate = "0" + String(digits.dropFirst(2))
                    } else if !hasPlus && digits.count == 13 && digits.hasPrefix("0090") {
                        candidate = "0" + String(digits.dropFirst(4))
                    } else if !hasPlus && digits.count == 11 && digits.hasPrefix("0") {
                        candidate = digits
                    } else if !hasPlus && digits.count == 10 && digits.hasPrefix("5") {
                        candidate = "0" + digits
                    }
                    if let norm = candidate, norm.count == 11 {
                        let areaStart = Array(norm)[1]
                        if "23458".contains(areaStart) {
                            return norm
                        }
                    }
                }
            }
            i += 1
        }
        return nil
    }

    public static func extractOTPCode(from raw: String) -> String? {
        if inspectTurkishIBAN(in: raw) != nil { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if (4...8).contains(trimmed.count), trimmed.allSatisfy(\.isNumber) {
            return trimmed
        }
        let low = lower(trimmed)
        let otpKeywords = ["kod", "şifre", "sifre", "doğrulama", "dogrulama", "onay", "code", "otp", "pin", "güvenlik", "giriş"]
        guard otpKeywords.contains(where: { low.contains($0) }) else { return nil }

        // Extract standalone 4..8 digit groups
        var tokens: [String] = []
        var current = ""
        var prevWasAlpha = false
        for ch in trimmed {
            if ch.isNumber {
                if !prevWasAlpha { current.append(ch) }
            } else {
                if (4...8).contains(current.count) && !ch.isLetter {
                    tokens.append(current)
                }
                current = ""
                prevWasAlpha = ch.isLetter
            }
        }
        if (4...8).contains(current.count) { tokens.append(current) }

        // Prefer 6-digit codes first, then 5/4/7/8, filtering obvious years if other candidates exist
        if let six = tokens.first(where: { $0.count == 6 }) { return six }
        let nonYear = tokens.filter { !($0.count == 4 && ($0.hasPrefix("19") || $0.hasPrefix("20"))) }
        return nonYear.first ?? tokens.first
    }

    public static let snapBackPunctuation: Set<String> = [".", ",", "?", "!", ":", ";", "…"]
    private static let quickPunctuationClosingFollowers: Set<Character> = Set(")]}”\"'’»₺$€£¥₿%°.!?,:;…")
    private static let quickPunctuationAfterNumberAllowed: Set<String> = ["?", "!", ";", "…"]

    public static func smartInsert(
        _ value: String,
        before context: String?,
        afterDoubleSpacePeriod: Bool = false,
        quickPunctuation: Bool = false
    ) -> (deleteCount: Int, insertText: String, simulatedBefore: String) {
        let before = context ?? ""
        guard snapBackPunctuation.contains(value) else {
            return (0, value, before + value)
        }

        // Fast 2x Space (which doubleSpacePeriod turned into ". ") + punctuation -> keep 1 space ("kelime .")
        if afterDoubleSpacePeriod, before.hasSuffix(". "), before.count >= 2 {
            let base = String(before.dropLast(2))
            let inserted = " " + value
            return (2, inserted, base + inserted)
        }

        // 2 spaces ("kelime  ") + punctuation -> collapse to 1 space without snapping onto word ("kelime .")
        if before.hasSuffix("  ") {
            let oneSpace = String(before.dropLast())
            return (1, value, oneSpace + value)
        }

        // 1 space ("kelime ") + punctuation -> snap onto end of word ("kelime. ")
        if before.hasSuffix(" "),
           let prevChar = before.dropLast().last,
           (prevChar.isLetter || prevChar.isNumber || ").!?,:;\"'’…".contains(prevChar)) {
            let trimmed = String(before.dropLast())
            let inserted = value + " "
            return (1, inserted, trimmed + inserted)
        }

        // Quick punctuation ("123" hold-slide / hold-tap or letter long-press) right after a word -> append trailing space ("Merhaba, ")
        if quickPunctuation, let prevChar = before.last {
            let canFollowPrev = prevChar.isLetter
                || quickPunctuationClosingFollowers.contains(prevChar)
                || (prevChar.isNumber && quickPunctuationAfterNumberAllowed.contains(value))
            if canFollowPrev {
                let isEmailOrURLDot: Bool = {
                    guard value == "." || value == ":" else { return false }
                    let token = lower(before.split(whereSeparator: { $0.isWhitespace }).last.map(String.init) ?? "")
                    return token.contains("@") || token.contains("://") || token.hasPrefix("www.")
                }()
                if !isEmailOrURLDot {
                    let inserted = value + " "
                    return (0, inserted, before + inserted)
                }
            }
        }

        return (0, value, before + value)
    }

    public static func shouldAutoCapitalize(before context: String?) -> Bool {
        guard let context, !context.isEmpty else { return true }
        // Allow sentence-initial capitalization right after an opening quote/bracket (e.g. "\"" or "Tamam. \""), while keeping "Kader'" lowercase
        var effective = context
        while let last = effective.last,
              "\"“‘([".contains(last) || (last == "'" && effective.count == 1) {
            effective.removeLast()
        }
        if effective.isEmpty || effective.hasSuffix("\n") { return true }
        // Require a trailing space after sentence-ending punctuation so "gmail.com" and "Kader'den" stay lowercase
        guard effective.last == " " else { return false }
        let trimmed = effective.trimmingCharacters(in: .whitespaces)
        guard let lastChar = trimmed.last else { return true }
        return lastChar == "." || lastChar == "!" || lastChar == "?" || lastChar == "…"
    }

    /// Computes the character offset needed for `UITextDocumentProxy.adjustTextPosition(byCharacterOffset:)`
    /// to move the caret vertically across both explicit `\n` lines and TextKit-style word-wrapped visual lines,
    /// preserving a sticky `preferredColumn` across shorter or empty lines.
    public static func verticalCursorOffset(
        before: String?,
        after: String?,
        lineDelta: Int,
        preferredColumn: Int? = nil,
        wrapColumns: Int = 40
    ) -> (characterOffset: Int, preferredColumn: Int) {
        let bChars = Array((before ?? "").suffix(1600))
        let aChars = Array((after ?? "").prefix(1600))
        return verticalCursorOffset(
            in: bChars + aChars,
            cursorIndex: bChars.count,
            lineDelta: lineDelta,
            preferredColumn: preferredColumn,
            wrapColumns: wrapColumns
        )
    }

    public static func verticalCursorOffset(
        in chars: [Character],
        cursorIndex: Int,
        lineDelta: Int,
        preferredColumn: Int? = nil,
        wrapColumns: Int = 40
    ) -> (characterOffset: Int, preferredColumn: Int) {
        let clampedCursor = max(0, min(chars.count, cursorIndex))
        guard lineDelta != 0, !chars.isEmpty else {
            return (0, preferredColumn ?? 0)
        }
        let maxCols = max(12, wrapColumns)

        struct VisualLine {
            let start: Int
            let maxColumn: Int
        }

        var lines: [VisualLine] = []
        var pStart = 0
        let total = chars.count

        while pStart <= total {
            var pEnd = pStart
            while pEnd < total && chars[pEnd] != "\n" {
                pEnd += 1
            }

            var segStart = pStart
            while (pEnd - segStart) > maxCols {
                let hardLimit = segStart + maxCols
                var wrapEnd = hardLimit
                var probe = hardLimit
                while probe > segStart + 1 {
                    if chars[probe - 1] == " " || chars[probe - 1] == "\t" {
                        wrapEnd = probe
                        break
                    }
                    probe -= 1
                }
                lines.append(VisualLine(start: segStart, maxColumn: max(0, wrapEnd - segStart - 1)))
                segStart = wrapEnd
            }
            lines.append(VisualLine(start: segStart, maxColumn: pEnd - segStart))

            if pEnd == total {
                break
            }
            pStart = pEnd + 1
        }

        var currentLineIdx = lines.count - 1
        for (idx, line) in lines.enumerated() {
            if clampedCursor >= line.start && clampedCursor <= (line.start + line.maxColumn) {
                currentLineIdx = idx
                break
            }
        }

        let currentCol = clampedCursor - lines[currentLineIdx].start
        let activePrefCol = preferredColumn ?? currentCol

        if lineDelta < 0 && currentLineIdx == 0 {
            return (-clampedCursor, activePrefCol)
        }
        if lineDelta > 0 && currentLineIdx == lines.count - 1 {
            return (total - clampedCursor, activePrefCol)
        }

        let clampedTargetIdx = max(0, min(lines.count - 1, currentLineIdx + lineDelta))
        let targetLine = lines[clampedTargetIdx]
        let targetCol = min(activePrefCol, targetLine.maxColumn)
        let targetPos = targetLine.start + targetCol
        return (targetPos - clampedCursor, activePrefCol)
    }
}

public final class ShadowKeyStore {
    public static let appGroupID = "group.com.sahin.shadowkey"
    public static let settingsChangedDarwinNotification = "com.sahin.shadowkey.settingsChanged"
    public static let maxItemCharacters = 4_000 // shortcut: truncates >4k char copies to protect 65MB extension ceiling, raise if rich document snippets needed

    private static let settingsKey = "shadowkey.settings.v1"
    private static let clipsKey = "shadowkey.clips.v1"
    private static let shortcutsKey = "shadowkey.shortcuts.v1"
    private static let consumedOTPKey = "shadowkey.otp.consumed"
    private static let changeCountKey = "shadowkey.pasteboard.changeCount"
    private static let learnedStampKey = "shadowkey.learned.stamp.v1"
    public static let learnedLanguageKey = "shadowkey.learned.tr.v1"

    private let defaults: UserDefaults
    private let isSharedAppGroupStore: Bool
    public private(set) var shortcutGeneration: Int = 0

    public static let shared = ShadowKeyStore()

    public init(defaults: UserDefaults? = nil) {
        self.isSharedAppGroupStore = (defaults == nil)
        self.defaults = defaults ?? UserDefaults(suiteName: Self.appGroupID) ?? .standard
    }

    public func loadSettings() -> ShadowKeySettings {
        guard let data = defaults.data(forKey: Self.settingsKey),
              let decoded = try? JSONDecoder().decode(ShadowKeySettings.self, from: data) else {
            return ShadowKeySettings()
        }
        return decoded
    }

    private func postDarwinSyncIfNeeded() {
        guard isSharedAppGroupStore else { return }
        let name = CFNotificationName(Self.settingsChangedDarwinNotification as CFString)
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), name, nil, nil, true)
    }

    public func saveSettings(_ settings: ShadowKeySettings) {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        defaults.set(data, forKey: Self.settingsKey)
        postDarwinSyncIfNeeded()
    }

    public func loadClips() -> [ClipItem] {
        guard let data = defaults.data(forKey: Self.clipsKey),
              let decoded = try? JSONDecoder().decode([ClipItem].self, from: data) else {
            return []
        }
        return sortClips(decoded)
    }

    public func saveClips(_ items: [ClipItem]) {
        let sorted = sortClips(items)
        guard let data = try? JSONEncoder().encode(sorted) else { return }
        defaults.set(data, forKey: Self.clipsKey)
    }

    public var lastPasteboardChangeCount: Int {
        get { defaults.integer(forKey: Self.changeCountKey) }
        set { defaults.set(newValue, forKey: Self.changeCountKey) }
    }

    @discardableResult
    public func captureClipboardString(_ raw: String, changeCount: Int? = nil) -> Bool {
        if let changeCount {
            if changeCount == lastPasteboardChangeCount { return false }
            lastPasteboardChangeCount = changeCount
        }
        guard !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        let bounded = raw.count > Self.maxItemCharacters ? String(raw.prefix(Self.maxItemCharacters)) : raw

        var items = loadClips()
        if let existingIndex = items.firstIndex(where: { $0.text == bounded }) {
            var existing = items.remove(at: existingIndex)
            existing.createdAt = Date()
            items.insert(existing, at: 0)
            saveClips(items)
            return true
        }

        let maxHistory = max(10, loadSettings().maxHistoryCount)
        items.insert(ClipItem(text: bounded, isPinned: false), at: 0)
        items = enforceHistoryLimit(items, maxUnpinned: maxHistory)
        saveClips(items)
        return true
    }

    public func upsertSnippet(id: UUID? = nil, title: String?, text: String, isPinned: Bool = true) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let bounded = trimmed.count > Self.maxItemCharacters ? String(trimmed.prefix(Self.maxItemCharacters)) : trimmed

        var items = loadClips()
        if let id, let idx = items.firstIndex(where: { $0.id == id }) {
            items[idx].text = bounded
            let cleanTitle = title?.trimmingCharacters(in: .whitespacesAndNewlines)
            items[idx].title = (cleanTitle?.isEmpty == false) ? cleanTitle : nil
            items[idx].isPinned = isPinned
        } else if let idx = items.firstIndex(where: { $0.text == bounded }) {
            let cleanTitle = title?.trimmingCharacters(in: .whitespacesAndNewlines)
            items[idx].title = (cleanTitle?.isEmpty == false) ? cleanTitle : items[idx].title
            items[idx].isPinned = isPinned
            items[idx].createdAt = Date()
        } else {
            items.insert(ClipItem(text: bounded, title: title, isPinned: isPinned), at: 0)
        }
        items = enforceHistoryLimit(items, maxUnpinned: max(10, loadSettings().maxHistoryCount))
        saveClips(items)
    }

    public func togglePin(id: UUID) {
        var items = loadClips()
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        items[idx].isPinned.toggle()
        saveClips(items)
    }

    public func deleteClip(id: UUID) {
        var items = loadClips()
        items.removeAll { $0.id == id }
        saveClips(items)
    }

    public func clearUnpinned() {
        let pinnedOnly = loadClips().filter(\.isPinned)
        saveClips(pinnedOnly)
    }

    public func currentLearnedStamp() -> Int {
        defaults.integer(forKey: Self.learnedStampKey)
    }

    public func loadLearnedData() -> Data? {
        defaults.data(forKey: Self.learnedLanguageKey)
    }

    public func saveLearnedData(_ data: Data) {
        defaults.set(data, forKey: Self.learnedLanguageKey)
        defaults.set(currentLearnedStamp() &+ 1, forKey: Self.learnedStampKey)
        postDarwinSyncIfNeeded()
    }

    public func resetLearnedWords() {
        defaults.removeObject(forKey: Self.learnedLanguageKey)
        defaults.set(currentLearnedStamp() &+ 1, forKey: Self.learnedStampKey)
        postDarwinSyncIfNeeded()
    }

    public func loadLearnedWords() -> [LearnedWordEntry] {
        guard let raw = loadLearnedData(),
              let mem = try? JSONDecoder().decode(LearnedMemory.self, from: raw) else {
            return []
        }
        return mem.unigrams
            .filter { $0.value > 0 && !$0.key.isEmpty }
            .map { LearnedWordEntry(word: $0.key, count: $0.value) }
            .sorted { lhs, rhs in
                if lhs.count != rhs.count { return lhs.count > rhs.count }
                return lhs.word.compare(rhs.word, locale: ShadowKeyText.trLocale) == .orderedAscending
            }
    }

    @discardableResult
    public func deleteLearnedWord(_ rawWord: String) -> Bool {
        let trimmed = rawWord.trimmingCharacters(in: .whitespacesAndNewlines)
        let key = ShadowKeyText.lower(trimmed)
        guard !key.isEmpty,
              let raw = loadLearnedData(),
              var mem = try? JSONDecoder().decode(LearnedMemory.self, from: raw) else {
            return false
        }
        let existed = (mem.unigrams.removeValue(forKey: key) != nil)
        var bigramTouched = (mem.bigrams.removeValue(forKey: key) != nil)
        for ctx in Array(mem.bigrams.keys) {
            if var followers = mem.bigrams[ctx], followers.removeValue(forKey: key) != nil {
                bigramTouched = true
                if followers.isEmpty {
                    mem.bigrams.removeValue(forKey: ctx)
                } else {
                    mem.bigrams[ctx] = followers
                }
            }
        }
        guard existed || bigramTouched else { return false }
        #if canImport(UIKit)
        if UITextChecker.hasLearnedWord(trimmed) {
            UITextChecker.unlearnWord(trimmed)
        }
        if UITextChecker.hasLearnedWord(key) {
            UITextChecker.unlearnWord(key)
        }
        #endif
        if let encoded = try? JSONEncoder().encode(mem) {
            saveLearnedData(encoded)
        }
        return true
    }

    @discardableResult
    public func addLearnedWord(_ rawWord: String, boost: Int = 5) -> Bool {
        let trimmed = rawWord.trimmingCharacters(in: .whitespacesAndNewlines)
        guard TurkishPredictor.isValidLearnableWord(trimmed) else { return false }
        let key = ShadowKeyText.lower(trimmed)
        var mem = (loadLearnedData().flatMap { try? JSONDecoder().decode(LearnedMemory.self, from: $0) }) ?? LearnedMemory()
        mem.unigrams[key, default: 0] += max(1, boost)
        guard let encoded = try? JSONEncoder().encode(mem) else { return false }
        saveLearnedData(encoded)
        return true
    }

    // MARK: - Text Shortcut Macros (e.g. @@, /iban, /adr)

    public func loadShortcuts() -> [TextShortcut] {
        guard let data = defaults.data(forKey: Self.shortcutsKey),
              let decoded = try? JSONDecoder().decode([TextShortcut].self, from: data) else {
            return []
        }
        return decoded
    }

    public func saveShortcuts(_ shortcuts: [TextShortcut]) {
        guard let data = try? JSONEncoder().encode(shortcuts) else { return }
        defaults.set(data, forKey: Self.shortcutsKey)
        shortcutGeneration &+= 1
    }

    public func upsertShortcut(id: UUID? = nil, trigger: String, expansion: String) {
        let cleanTrigger = trigger.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanExpansion = expansion.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTrigger.isEmpty, !cleanExpansion.isEmpty else { return }

        var list = loadShortcuts()
        if let id, let idx = list.firstIndex(where: { $0.id == id }) {
            list[idx].trigger = cleanTrigger
            list[idx].expansion = cleanExpansion
        } else if let idx = list.firstIndex(where: { ShadowKeyText.lower($0.trigger) == ShadowKeyText.lower(cleanTrigger) }) {
            list[idx].trigger = cleanTrigger
            list[idx].expansion = cleanExpansion
        } else {
            list.insert(TextShortcut(trigger: cleanTrigger, expansion: cleanExpansion), at: 0)
        }
        saveShortcuts(list)
    }

    public func deleteShortcut(id: UUID) {
        var list = loadShortcuts()
        list.removeAll { $0.id == id }
        saveShortcuts(list)
    }

    // MARK: - Fresh Smart OTP Helper

    public func activeFreshOTP(maxAgeSeconds: TimeInterval = 240) -> String? {
        guard let latest = loadClips().first(where: { !$0.isPinned }) ?? loadClips().first else { return nil }
        guard Date().timeIntervalSince(latest.createdAt) <= maxAgeSeconds,
              let otp = latest.extractedOTP else { return nil }
        let lastConsumed = defaults.string(forKey: Self.consumedOTPKey)
        if lastConsumed == "\(latest.id.uuidString):\(otp)" { return nil }
        return otp
    }

    public func markOTPConsumed(_ otp: String) {
        if let latest = loadClips().first(where: { $0.extractedOTP == otp }) {
            defaults.set("\(latest.id.uuidString):\(otp)", forKey: Self.consumedOTPKey)
        }
    }

    // MARK: - Full Offline Backup Export & Non-Destructive Restore

    public struct BackupPayload: Codable {
        public var formatVersion: Int = 1
        public var exportedAt: Date
        public var settings: ShadowKeySettings
        public var clips: [ClipItem]
        public var shortcuts: [TextShortcut]
        public var learnedLanguageBase64: String?
    }

    public enum BackupError: LocalizedError {
        case invalidFormat

        public var errorDescription: String? {
            switch self {
            case .invalidFormat:
                return "Seçilen dosya geçerli bir NumBoard yedek dosyası değil."
            }
        }
    }

    public func exportBackupData() throws -> Data {
        let payload = BackupPayload(
            formatVersion: 1,
            exportedAt: Date(),
            settings: loadSettings(),
            clips: loadClips(),
            shortcuts: loadShortcuts(),
            learnedLanguageBase64: loadLearnedData()?.base64EncodedString()
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(payload)
    }

    @discardableResult
    public func importBackupData(_ data: Data) throws -> (clipsCount: Int, shortcutsCount: Int, learnedWordsCount: Int) {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let payload = try? decoder.decode(BackupPayload.self, from: data),
              payload.formatVersion >= 1 else {
            throw BackupError.invalidFormat
        }

        saveSettings(payload.settings)

        // Non-destructive merge of clips (keep existing items + imported items deduplicated by text)
        var mergedClips = loadClips()
        for incoming in payload.clips {
            let trimmed = incoming.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            let bounded = trimmed.count > Self.maxItemCharacters ? String(trimmed.prefix(Self.maxItemCharacters)) : trimmed
            if let idx = mergedClips.firstIndex(where: { $0.text == bounded }) {
                mergedClips[idx].isPinned = mergedClips[idx].isPinned || incoming.isPinned
                if mergedClips[idx].title == nil, let t = incoming.title, !t.isEmpty {
                    mergedClips[idx].title = t
                }
            } else {
                mergedClips.append(ClipItem(id: incoming.id, text: bounded, title: incoming.title, isPinned: incoming.isPinned, createdAt: incoming.createdAt))
            }
        }
        mergedClips = enforceHistoryLimit(mergedClips, maxUnpinned: max(10, payload.settings.maxHistoryCount))
        saveClips(mergedClips)

        // Non-destructive merge of shortcuts (incoming updates matching trigger or inserts)
        var mergedShortcuts = loadShortcuts()
        for sc in payload.shortcuts {
            let trig = sc.trigger.trimmingCharacters(in: .whitespacesAndNewlines)
            let exp = sc.expansion.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trig.isEmpty, !exp.isEmpty else { continue }
            if let idx = mergedShortcuts.firstIndex(where: { ShadowKeyText.lower($0.trigger) == ShadowKeyText.lower(trig) }) {
                mergedShortcuts[idx].trigger = trig
                mergedShortcuts[idx].expansion = exp
            } else {
                mergedShortcuts.append(TextShortcut(id: sc.id, trigger: trig, expansion: exp))
            }
        }
        saveShortcuts(mergedShortcuts)

        // Merge personal learned unigrams & bigrams without losing local words
        var learnedTotal = 0
        if let b64 = payload.learnedLanguageBase64,
           let rawLearned = Data(base64Encoded: b64),
           let incomingMem = try? JSONDecoder().decode(LearnedMemory.self, from: rawLearned) {
            var currentMem = (loadLearnedData().flatMap { try? JSONDecoder().decode(LearnedMemory.self, from: $0) }) ?? LearnedMemory()
            for (word, count) in incomingMem.unigrams where count > 0 {
                currentMem.unigrams[word] = max(currentMem.unigrams[word] ?? 0, count)
            }
            for (ctx, followers) in incomingMem.bigrams {
                var dest = currentMem.bigrams[ctx] ?? [:]
                for (w, c) in followers where c > 0 {
                    dest[w] = max(dest[w] ?? 0, c)
                }
                currentMem.bigrams[ctx] = dest
            }
            learnedTotal = currentMem.unigrams.count
            if let encodedMem = try? JSONEncoder().encode(currentMem) {
                saveLearnedData(encodedMem)
            }
        } else if let existingRaw = loadLearnedData(),
                  let existingMem = try? JSONDecoder().decode(LearnedMemory.self, from: existingRaw) {
            learnedTotal = existingMem.unigrams.count
        }

        return (mergedClips.count, mergedShortcuts.count, learnedTotal)
    }

    private func enforceHistoryLimit(_ items: [ClipItem], maxUnpinned: Int) -> [ClipItem] {
        let pinned = items.filter(\.isPinned)
        let unpinned = Array(items.filter { !$0.isPinned }.prefix(maxUnpinned))
        return sortClips(pinned + unpinned)
    }

    private func sortClips(_ items: [ClipItem]) -> [ClipItem] {
        let pinned = items.filter(\.isPinned).sorted { $0.createdAt > $1.createdAt }
        let unpinned = items.filter { !$0.isPinned }.sorted { $0.createdAt > $1.createdAt }
        return pinned + unpinned
    }
}

// MARK: - Constant-Loudness Apple Key Click Engine (Zero SystemSoundServer Volume Spikes)

public enum KeySoundKind: Sendable {
    case click
    case delete
    case modifier
}

public final class StableKeySoundEngine {
    public static let shared = StableKeySoundEngine()

    /// Reference effective speaker loudness (`outputVolume * player.volume`).
    /// Keeps key clicks strictly constant even when device media/notification volume is at 50%..100%,
    /// while naturally getting quieter if the user dims device volume below `standardTargetGain`.
    public static let standardTargetGain: Float = 0.34

    public static func normalizedPlayerVolume(
        forOutputVolume outputVolume: Float,
        targetGain: Float = StableKeySoundEngine.standardTargetGain,
        scale: Float = 1.0
    ) -> Float {
        let clampedOut = max(0.0, min(1.0, outputVolume))
        guard clampedOut > 0.001 else { return 0.0 }
        let base = min(1.0, targetGain / max(clampedOut, targetGain))
        return max(0.0, min(1.0, base * scale))
    }

    #if canImport(AVFoundation)
    private var clickPlayers: [AVAudioPlayer] = []
    private var deletePlayers: [AVAudioPlayer] = []
    private var modifierPlayers: [AVAudioPlayer] = []
    private var voiceCursor: Int = 0
    private var lastPlayTimestamp: TimeInterval = 0
    private var lastPlayedPlayer: AVAudioPlayer?
    private var isSessionConfigured = false
    #endif

    private init() {}

    public func prepareIfNeeded(enabled: Bool) {
        #if canImport(AVFoundation) && os(iOS)
        guard enabled else {
            deactivateSession()
            return
        }
        let session = AVAudioSession.sharedInstance()
        if !isSessionConfigured {
            // .ambient + .mixWithOthers:
            // 1) Obeys physical Silent Mode / Action Button Mute automatically,
            // 2) Never interrupts or ducks Spotify / Apple Music / YouTube,
            // 3) Bypasses SystemSoundServer's Ringer/Alert notification volume-spike compressor.
            try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try? session.setActive(true)
            isSessionConfigured = true
        }
        if clickPlayers.isEmpty {
            let clickData = Self.loadSystemCAF("key_press_click.caf", fallbackFreq: 1480)
            let deleteData = Self.loadSystemCAF("key_press_delete.caf", fallbackFreq: 960)
            let modData = Self.loadSystemCAF("key_press_modifier.caf", fallbackFreq: 1140)
            clickPlayers = Self.makeVoicePair(from: clickData)
            deletePlayers = Self.makeVoicePair(from: deleteData)
            modifierPlayers = Self.makeVoicePair(from: modData)
        }
        #endif
    }

    public func deactivateSession() {
        #if canImport(AVFoundation) && os(iOS)
        guard isSessionConfigured else { return }
        lastPlayedPlayer?.stop()
        lastPlayedPlayer = nil
        isSessionConfigured = false
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
        #endif
    }

    public func play(_ kind: KeySoundKind, scale: Float = 1.0) {
        #if canImport(AVFoundation) && os(iOS)
        if !isSessionConfigured || clickPlayers.isEmpty {
            prepareIfNeeded(enabled: true)
        }
        let pool: [AVAudioPlayer]
        switch kind {
        case .click: pool = clickPlayers
        case .delete: pool = deletePlayers
        case .modifier: pool = modifierPlayers
        }
        guard !pool.isEmpty else { return }

        let session = AVAudioSession.sharedInstance()
        let vol = Self.normalizedPlayerVolume(forOutputVolume: session.outputVolume, scale: scale)
        guard vol > 0.001 else { return }

        // Prevent +6 dB constructive volume spikes when two thumbs strike within 14 ms of each other
        let now = ProcessInfo.processInfo.systemUptime
        if (now - lastPlayTimestamp) < 0.014, let prev = lastPlayedPlayer, prev.isPlaying {
            prev.stop()
        }

        voiceCursor = (voiceCursor + 1) % pool.count
        let player = pool[voiceCursor]
        if player.isPlaying {
            player.stop()
        }
        player.currentTime = 0
        player.volume = vol
        player.play()
        lastPlayedPlayer = player
        lastPlayTimestamp = now
        #endif
    }

    #if canImport(AVFoundation)
    private static func makeVoicePair(from data: Data) -> [AVAudioPlayer] {
        var pair: [AVAudioPlayer] = []
        for _ in 0..<2 {
            if let p = try? AVAudioPlayer(data: data) {
                p.prepareToPlay()
                pair.append(p)
            }
        }
        return pair
    }

    private static func loadSystemCAF(_ filename: String, fallbackFreq: Double) -> Data {
        let primaryURL = URL(fileURLWithPath: "/System/Library/Audio/UISounds/\(filename)")
        if let d = try? Data(contentsOf: primaryURL), d.count > 128 {
            return d
        }
        let tockURL = URL(fileURLWithPath: "/System/Library/Audio/UISounds/Tock.caf")
        if let d = try? Data(contentsOf: tockURL), d.count > 128 {
            return d
        }
        return synthesizeFallbackClickWAV(frequency: fallbackFreq)
    }

    private static func synthesizeFallbackClickWAV(frequency: Double) -> Data {
        let sampleRate = 44_100
        let frameCount = 260
        var pcm = [Int16](repeating: 0, count: frameCount)
        for i in 0..<frameCount {
            let t = Double(i) / Double(sampleRate)
            let env = exp(-t * 620.0)
            let sample = sin(2.0 * .pi * frequency * t) * env * 0.36
            pcm[i] = Int16(max(-32767.0, min(32767.0, sample * 32767.0)))
        }
        let dataBytes = frameCount * 2
        var wav = Data(capacity: 44 + dataBytes)
        wav.append(contentsOf: "RIFF".utf8)
        var chunkSize = UInt32(36 + dataBytes).littleEndian
        withUnsafeBytes(of: &chunkSize) { wav.append(contentsOf: $0) }
        wav.append(contentsOf: "WAVEfmt ".utf8)
        var subchunk1Size = UInt32(16).littleEndian
        var audioFormat = UInt16(1).littleEndian
        var numChannels = UInt16(1).littleEndian
        var sr = UInt32(sampleRate).littleEndian
        var byteRate = UInt32(sampleRate * 2).littleEndian
        var blockAlign = UInt16(2).littleEndian
        var bitsPerSample = UInt16(16).littleEndian
        withUnsafeBytes(of: &subchunk1Size) { wav.append(contentsOf: $0) }
        withUnsafeBytes(of: &audioFormat) { wav.append(contentsOf: $0) }
        withUnsafeBytes(of: &numChannels) { wav.append(contentsOf: $0) }
        withUnsafeBytes(of: &sr) { wav.append(contentsOf: $0) }
        withUnsafeBytes(of: &byteRate) { wav.append(contentsOf: $0) }
        withUnsafeBytes(of: &blockAlign) { wav.append(contentsOf: $0) }
        withUnsafeBytes(of: &bitsPerSample) { wav.append(contentsOf: $0) }
        wav.append(contentsOf: "data".utf8)
        var subchunk2Size = UInt32(dataBytes).littleEndian
        withUnsafeBytes(of: &subchunk2Size) { wav.append(contentsOf: $0) }
        pcm.withUnsafeBufferPointer { buf in
            wav.append(UnsafeBufferPointer(start: UnsafeRawPointer(buf.baseAddress)?.assumingMemoryBound(to: UInt8.self), count: dataBytes))
        }
        return wav
    }
    #endif
}
