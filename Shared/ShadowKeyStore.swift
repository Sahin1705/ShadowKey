import Foundation
import CoreFoundation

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
        theme = try c.decodeIfPresent(KeyboardTheme.self, forKey: .theme) ?? .iosAuto
        heightPreset = try c.decodeIfPresent(HeightPreset.self, forKey: .heightPreset) ?? .standard
        heightOffset = try c.decodeIfPresent(Double.self, forKey: .heightOffset) ?? 0
        cursorSpeed = try c.decodeIfPresent(CursorSpeed.self, forKey: .cursorSpeed) ?? .balanced
        maxHistoryCount = try c.decodeIfPresent(Int.self, forKey: .maxHistoryCount) ?? 40
    }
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

    public var compactIBAN: String? {
        ShadowKeyText.extractCompactIBAN(from: text)
    }

    public var compactPhone: String? {
        ShadowKeyText.extractCleanTurkishPhone(from: text)
    }

    public var extractedOTP: String? {
        ShadowKeyText.extractOTPCode(from: text)
    }

    public var badgeLabel: String? {
        if let title, !title.isEmpty { return title }
        if compactIBAN != nil { return "IBAN" }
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

    public static func extractCompactIBAN(from raw: String) -> String? {
        // Finds Turkish IBAN (TR + 24 digits) even inside longer copied messages or formatted with spaces
        let upperRaw = raw.uppercased()
        guard let trRange = upperRaw.range(of: "TR") else { return nil }
        var idx = trRange.lowerBound
        while idx < upperRaw.endIndex {
            if upperRaw[idx] == "T" {
                let nextIdx = upperRaw.index(after: idx)
                if nextIdx < upperRaw.endIndex && upperRaw[nextIdx] == "R" {
                    var digits = ""
                    var scan = upperRaw.index(after: nextIdx)
                    while scan < upperRaw.endIndex && digits.count < 24 {
                        let ch = upperRaw[scan]
                        if ch.isNumber {
                            digits.append(ch)
                        } else if ch == " " || ch == "-" {
                            // skip separator
                        } else {
                            break
                        }
                        scan = upperRaw.index(after: scan)
                    }
                    if digits.count == 24 {
                        let afterValid = (scan == upperRaw.endIndex) || (!upperRaw[scan].isNumber && !upperRaw[scan].isLetter)
                        if afterValid { return "TR" + digits }
                    }
                }
            }
            idx = upperRaw.index(after: idx)
        }
        return nil
    }

    public static func extractCleanTurkishPhone(from raw: String) -> String? {
        if extractCompactIBAN(from: raw) != nil { return nil }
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
        if extractCompactIBAN(from: raw) != nil { return nil }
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

    public static func smartInsert(
        _ value: String,
        before context: String?,
        afterDoubleSpacePeriod: Bool = false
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

    public func saveSettings(_ settings: ShadowKeySettings) {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        defaults.set(data, forKey: Self.settingsKey)
        if isSharedAppGroupStore {
            let name = CFNotificationName(Self.settingsChangedDarwinNotification as CFString)
            CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), name, nil, nil, true)
        }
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
    }

    public func resetLearnedWords() {
        defaults.removeObject(forKey: Self.learnedLanguageKey)
        defaults.set(currentLearnedStamp() &+ 1, forKey: Self.learnedStampKey)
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
