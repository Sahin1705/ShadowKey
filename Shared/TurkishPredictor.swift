import Foundation
#if canImport(UIKit)
import UIKit
#endif

public struct PredictionSlot: Equatable, Sendable {
    public let display: String
    public let insertion: String
    public let replaceCount: Int
    public let isPrimary: Bool
    public let isLiteralKeep: Bool
    public let consumedOTP: String?

    public init(display: String, insertion: String, replaceCount: Int, isPrimary: Bool = false, isLiteralKeep: Bool = false, consumedOTP: String? = nil) {
        self.display = display
        self.insertion = insertion
        self.replaceCount = replaceCount
        self.isPrimary = isPrimary
        self.isLiteralKeep = isLiteralKeep
        self.consumedOTP = consumedOTP
    }
}

public struct ContextTokens: Equatable, Sendable {
    public let previousWord: String?
    public let currentPrefix: String
    public let capitalizeSuggestion: Bool
    public let allCapsSuggestion: Bool
}

struct LearnedMemory: Codable {
    var unigrams: [String: Int] = [:]
    var bigrams: [String: [String: Int]] = [:]
}

// MARK: - Memory-Mapped 277,000-Word Turkish Frequency & TDK Corpus (0 KB dirty mmap pages)

final class MappedTurkishCorpus {
    private let data: Data
    // Packed UInt32 = (byteOffset << 6) | byteLength (supports up to 64 MB file & 63-byte UTF-8 words)
    private var buckets: [UInt16: [UInt32]] = [:]
    private var firstByteAll: [UInt8: [UInt32]] = [:]
    private var firstByteTop: [UInt8: [UInt32]] = [:]
    let wordCount: Int

    init(fileURL: URL? = nil) {
        let resolvedURL = fileURL
            ?? Bundle(for: MappedTurkishCorpus.self).url(forResource: "tr_50k", withExtension: "txt")
            ?? Bundle.main.url(forResource: "tr_50k", withExtension: "txt")

        guard let url = resolvedURL,
              let mapped = try? Data(contentsOf: url, options: .mappedIfSafe),
              !mapped.isEmpty else {
            self.data = Data()
            self.wordCount = 0
            return
        }

        self.data = mapped
        var tempBuckets: [UInt16: [UInt32]] = [:]
        tempBuckets.reserveCapacity(640)
        var tempFirstAll: [UInt8: [UInt32]] = [:]
        tempFirstAll.reserveCapacity(32)
        var tempFirst: [UInt8: [UInt32]] = [:]
        var count = 0

        mapped.withUnsafeBytes { rawBuf in
            guard let base = rawBuf.bindMemory(to: UInt8.self).baseAddress else { return }
            let total = rawBuf.count
            var lineStart = 0
            var i = 0

            while i <= total {
                if i == total || base[i] == 0x0A || base[i] == 0x0D {
                    let len = i - lineStart
                    if len >= 2 && len < 64 {
                        var idx = lineStart
                        let f0 = Self.readFoldedChar(base: base, index: &idx, end: i)
                        let f1 = idx < i ? Self.readFoldedChar(base: base, index: &idx, end: i) : 0
                        if f0 != 0 && f1 != 0 {
                            let packed = (UInt32(lineStart) << 6) | UInt32(len)
                            let key = (UInt16(f0) << 8) | UInt16(f1)
                            tempBuckets[key, default: []].append(packed)
                            tempFirstAll[f0, default: []].append(packed)
                            if (tempFirst[f0]?.count ?? 0) < 12 {
                                tempFirst[f0, default: []].append(packed)
                            }
                            count += 1
                        }
                    }
                    lineStart = i + 1
                }
                i += 1
            }
        }

        self.buckets = tempBuckets
        self.firstByteAll = tempFirstAll
        self.firstByteTop = tempFirst
        self.wordCount = count
    }

    /// Iterates frequency-ranked words starting with any of `startFoldedBytes` and ending with `endFoldedSet` without String allocations until filter passes
    func enumerateSwipeCandidates(
        startFoldedBytes: [UInt8],
        endFoldedSet: Set<UInt8>,
        maxRankPerStart: Int = 4200,
        visitor: (_ utf8Ptr: UnsafePointer<UInt8>, _ byteLen: Int, _ rankIndex: Int) -> Void
    ) {
        guard wordCount > 0 else { return }
        data.withUnsafeBytes { rawBuf in
            guard let base = rawBuf.bindMemory(to: UInt8.self).baseAddress else { return }
            for sb in startFoldedBytes {
                guard let spans = firstByteAll[sb] else { continue }
                let cap = min(spans.count, maxRankPerStart)
                for rankIdx in 0..<cap {
                    let packed = spans[rankIdx]
                    let len = Int(packed & 0x3F)
                    let offset = Int(packed >> 6)
                    let lastFolded = Self.readLastFoldedChar(base: base, start: offset, end: offset + len)
                    if endFoldedSet.contains(lastFolded) {
                        visitor(base.advanced(by: offset), len, rankIdx)
                    }
                }
            }
        }
    }

    @inline(__always)
    private static func readLastFoldedChar(base: UnsafePointer<UInt8>, start: Int, end: Int) -> UInt8 {
        guard end > start else { return 0 }
        let lastByte = base[end - 1]
        if lastByte < 0x80 {
            return (lastByte >= 0x41 && lastByte <= 0x5A) ? (lastByte + 32) : lastByte
        }
        guard end - 2 >= start else { return 0 }
        var idx = end - 2
        return readFoldedChar(base: base, index: &idx, end: end)
    }

    func containsExact(_ wordLower: String) -> Bool {
        let utf8 = Array(wordLower.utf8)
        guard utf8.count >= 2, utf8.count < 64 else { return false }
        let folded = Array(TurkishPredictor.foldASCII(wordLower).utf8)
        guard folded.count >= 2 else { return false }
        let key = (UInt16(folded[0]) << 8) | UInt16(folded[1])
        guard let spans = buckets[key] else { return false }

        return data.withUnsafeBytes { rawBuf in
            guard let base = rawBuf.bindMemory(to: UInt8.self).baseAddress else { return false }
            let targetLen = utf8.count
            for packed in spans {
                let len = Int(packed & 0x3F)
                guard len == targetLen else { continue }
                let offset = Int(packed >> 6)
                if memcmp(base.advanced(by: offset), utf8, targetLen) == 0 {
                    return true
                }
            }
            return false
        }
    }

    func matchPrefix(prefixLower: String, foldedPrefix: String, limit: Int) -> (exact: [String], folded: [String]) {
        guard wordCount > 0 else { return ([], []) }
        let exactBytes = Array(prefixLower.utf8)
        let foldedBytes = Array(foldedPrefix.utf8)
        guard !foldedBytes.isEmpty else { return ([], []) }

        let spans: [UInt32]
        if foldedBytes.count == 1 {
            spans = firstByteTop[foldedBytes[0]] ?? []
        } else {
            let key = (UInt16(foldedBytes[0]) << 8) | UInt16(foldedBytes[1])
            spans = buckets[key] ?? []
        }
        guard !spans.isEmpty else { return ([], []) }

        var exactOut: [String] = []
        var foldedOut: [String] = []

        data.withUnsafeBytes { rawBuf in
            guard let base = rawBuf.bindMemory(to: UInt8.self).baseAddress else { return }
            let exactLen = exactBytes.count

            for packed in spans {
                let len = Int(packed & 0x3F)
                let offset = Int(packed >> 6)

                // 1. Exact UTF-8 byte prefix check (excluding identical length so prefix completes to longer words)
                if len > exactLen && memcmp(base.advanced(by: offset), exactBytes, exactLen) == 0 {
                    if exactOut.count < limit,
                       let str = String(bytes: UnsafeBufferPointer(start: base.advanced(by: offset), count: len), encoding: .utf8) {
                        exactOut.append(str)
                        if exactOut.count >= limit && foldedOut.count >= limit { break }
                        continue
                    }
                }

                // 2. Diacritic-insensitive folded byte prefix check ("gorusu" -> "görüşürüz")
                if foldedOut.count < limit && foldedBytes.count >= 2 {
                    if Self.matchesFoldedPrefix(base: base, start: offset, end: offset + len, foldedPrefix: foldedBytes) {
                        if let str = String(bytes: UnsafeBufferPointer(start: base.advanced(by: offset), count: len), encoding: .utf8),
                           str != prefixLower {
                            foldedOut.append(str)
                            if exactOut.count >= limit && foldedOut.count >= limit { break }
                        }
                    }
                }
            }
        }

        return (exactOut, foldedOut)
    }

    /// Zero-allocation UTF-8 byte scan returning the highest frequency rank (0 == most common) and match count (up to 8) for dynamic key hitbox scoring
    func prefixEvidence(prefixLower: String) -> (bestBucketRank: Int?, matchCount: Int) {
        guard wordCount > 0 else { return (nil, 0) }
        let exactBytes = Array(prefixLower.utf8)
        let foldedBytes = Array(TurkishPredictor.foldASCII(prefixLower).utf8)
        guard foldedBytes.count >= 2 else { return (nil, 0) }

        let key = (UInt16(foldedBytes[0]) << 8) | UInt16(foldedBytes[1])
        guard let spans = buckets[key], !spans.isEmpty else { return (nil, 0) }

        var bestRank: Int?
        var matches = 0
        let exactLen = exactBytes.count

        data.withUnsafeBytes { rawBuf in
            guard let base = rawBuf.bindMemory(to: UInt8.self).baseAddress else { return }
            exactBytes.withUnsafeBufferPointer { exactPtr in
                guard let exactBase = exactPtr.baseAddress else { return }
                spans.withUnsafeBufferPointer { spanBuf in
                    let scanLimit = min(spanBuf.count, 3000)
                    for rankIdx in 0..<scanLimit {
                        let packed = spanBuf[rankIdx]
                        let len = Int(packed & 0x3F)
                        guard len >= exactLen else { continue }
                        let offset = Int(packed >> 6)
                        if memcmp(base.advanced(by: offset), exactBase, exactLen) == 0 {
                            if bestRank == nil { bestRank = rankIdx }
                            matches += 1
                            if matches >= 8 { break }
                        }
                    }
                }
            }
        }
        return (bestRank, matches)
    }

    @inline(__always)
    private static func readFoldedChar(base: UnsafePointer<UInt8>, index: inout Int, end: Int) -> UInt8 {
        let b0 = base[index]
        if b0 < 0x80 {
            index += 1
            return (b0 >= 0x41 && b0 <= 0x5A) ? (b0 + 32) : b0
        }
        guard index + 1 < end else {
            index += 1
            return 0
        }
        let b1 = base[index + 1]
        index += 2
        switch (b0, b1) {
        case (0xC3, 0xA7), (0xC3, 0x87): return 0x63 // ç -> c
        case (0xC4, 0x9F), (0xC4, 0x9E): return 0x67 // ğ -> g
        case (0xC4, 0xB1), (0xC4, 0xB0): return 0x69 // ı/İ -> i
        case (0xC3, 0xB6), (0xC3, 0x96): return 0x6F // ö -> o
        case (0xC5, 0x9F), (0xC5, 0x9E): return 0x73 // ş -> s
        case (0xC3, 0xBC), (0xC3, 0x9C): return 0x75 // ü -> u
        case (0xC3, 0xA2), (0xC3, 0x82): return 0x61 // â -> a
        case (0xC3, 0xAE), (0xC3, 0x8E): return 0x69 // î -> i
        case (0xC3, 0xBB), (0xC3, 0x9B): return 0x75 // û -> u
        default: return 0
        }
    }

    @inline(__always)
    private static func matchesFoldedPrefix(base: UnsafePointer<UInt8>, start: Int, end: Int, foldedPrefix: [UInt8]) -> Bool {
        var idx = start
        for expected in foldedPrefix {
            guard idx < end else { return false }
            let actual = readFoldedChar(base: base, index: &idx, end: end)
            if actual != expected { return false }
        }
        return idx < end // Strictly longer than prefix (completion) or full word replacement
    }
}

// MARK: - Hybrid 277,000-Word + 15,000-Word Personal Learning Turkish Predictor

public final class TurkishPredictor {
    public static let maxPersonalWords = 15_000
    public static let maxPersonalBigramContexts = 8_000

    private let store: ShadowKeyStore
    private let corpus: MappedTurkishCorpus
    private var memory = LearnedMemory()
    private var personalBuckets: [String: Set<String>] = [:]
    private var loadedLearnedStamp: Int = -1
    private var cachedShortcuts: [TextShortcut] = []
    private var loadedShortcutGeneration: Int = -1
    private var cachedFreshOTP: String?
    private var isDirty = false
    private var unsavedTicks = 0

    private var textReplacements: [(inputLower: String, output: String)] = []
    private var contactWords: [(inputLower: String, output: String)] = []

    #if canImport(UIKit)
    private let textChecker = UITextChecker()
    private let checkerLanguage: String
    #endif

    private static let sharedCorpus = MappedTurkishCorpus()

    public init(store: ShadowKeyStore = .shared, corpusFileURL: URL? = nil) {
        self.store = store
        self.corpus = corpusFileURL.map { MappedTurkishCorpus(fileURL: $0) } ?? Self.sharedCorpus
        #if canImport(UIKit)
        let langs = UITextChecker.availableLanguages
        self.checkerLanguage = langs.first(where: { $0.hasPrefix("tr") }) ?? "tr_TR"
        #endif
        reloadMemory()
    }

    public var loadedCorpusWordCount: Int { corpus.wordCount }
    var internalCorpus: MappedTurkishCorpus { corpus }
    var personalUnigramsSnapshot: [String: Int] { memory.unigrams }

    public func reloadMemory() {
        ensureShortcutsFresh()
        cachedFreshOTP = store.activeFreshOTP()
        if isDirty {
            flushIfNeeded(force: true)
        }
        let currentStamp = store.currentLearnedStamp()
        if loadedLearnedStamp == currentStamp {
            return
        }
        loadedLearnedStamp = currentStamp
        guard let data = store.loadLearnedData(),
              let decoded = try? JSONDecoder().decode(LearnedMemory.self, from: data) else {
            memory = LearnedMemory()
            personalBuckets.removeAll()
            return
        }
        memory = decoded
        memory.unigrams = memory.unigrams.filter { Self.isValidLearnableWord($0.key) }
        for (k, v) in memory.bigrams {
            let cleaned = v.filter { Self.isValidLearnableWord($0.key) }
            if cleaned.isEmpty {
                memory.bigrams.removeValue(forKey: k)
            } else {
                memory.bigrams[k] = cleaned
            }
        }
        rebuildPersonalBuckets()
    }

    public func flushIfNeeded(force: Bool = false) {
        guard isDirty else { return }
        if !force && unsavedTicks < 3 { return }
        trimMemoryIfNeeded()
        if let data = try? JSONEncoder().encode(memory) {
            store.saveLearnedData(data)
            loadedLearnedStamp = store.currentLearnedStamp()
            isDirty = false
            unsavedTicks = 0
        }
    }

    private func rebuildPersonalBuckets() {
        var map: [String: Set<String>] = [:]
        map.reserveCapacity(min(512, memory.unigrams.count))
        for word in memory.unigrams.keys where word.count >= 2 {
            map[String(word.prefix(2)), default: []].insert(word)
        }
        personalBuckets = map
    }

    private func hasPersonalPrefix(_ lowerPrefix: String) -> Bool {
        guard lowerPrefix.count >= 2 else {
            return personalBuckets.keys.contains { $0.hasPrefix(lowerPrefix) }
        }
        guard let bucket = personalBuckets[String(lowerPrefix.prefix(2))] else { return false }
        if lowerPrefix.count == 2 { return !bucket.isEmpty }
        return bucket.contains { $0.hasPrefix(lowerPrefix) }
    }

    public func setSupplementaryEntries(_ pairs: [(String, String)]) {
        var replacements: [(String, String)] = []
        var contacts: [(String, String)] = []
        for (rawIn, rawOut) in pairs {
            let cleanIn = ShadowKeyText.lower(rawIn.trimmingCharacters(in: .whitespacesAndNewlines))
            let cleanOut = rawOut.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleanIn.isEmpty, !cleanOut.isEmpty else { continue }
            if cleanIn == ShadowKeyText.lower(cleanOut) {
                contacts.append((cleanIn, cleanOut))
            } else {
                replacements.append((cleanIn, cleanOut))
            }
        }
        self.textReplacements = replacements
        self.contactWords = contacts
    }

    // MARK: - Context Tokenization

    public static func parseContext(_ beforeInput: String?) -> ContextTokens {
        guard let text = beforeInput, !text.isEmpty else {
            return ContextTokens(previousWord: nil, currentPrefix: "", capitalizeSuggestion: true, allCapsSuggestion: false)
        }

        var idx = text.endIndex
        while idx > text.startIndex {
            let prev = text.index(before: idx)
            let ch = text[prev]
            if ch.isLetter || ch == "'" || ch == "’" {
                idx = prev
            } else {
                break
            }
        }

        let currentPrefix = String(text[idx..<text.endIndex])
        let head = String(text[text.startIndex..<idx])

        if !currentPrefix.isEmpty {
            let firstUpper = currentPrefix.first.map {
                String($0) == ShadowKeyText.upper(String($0)) && String($0) != ShadowKeyText.lower(String($0))
            } ?? false
            let allUpper = currentPrefix.count >= 2
                && currentPrefix == ShadowKeyText.upper(currentPrefix)
                && currentPrefix != ShadowKeyText.lower(currentPrefix)
            let prevWord = extractLastWordBeforeBoundary(in: head)
            return ContextTokens(
                previousWord: prevWord,
                currentPrefix: currentPrefix,
                capitalizeSuggestion: firstUpper,
                allCapsSuggestion: allUpper
            )
        } else {
            let shouldCap = ShadowKeyText.shouldAutoCapitalize(before: text)
            let prevWord = shouldCap ? nil : extractLastWordBeforeBoundary(in: text)
            return ContextTokens(
                previousWord: prevWord,
                currentPrefix: "",
                capitalizeSuggestion: shouldCap,
                allCapsSuggestion: false
            )
        }
    }

    private static func extractLastWordBeforeBoundary(in text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, let lastChar = trimmed.last else { return nil }
        if ".!?\n,;:)".contains(lastChar) { return nil }

        let end = trimmed.endIndex
        var start = end
        while start > trimmed.startIndex {
            let prev = trimmed.index(before: start)
            let ch = trimmed[prev]
            if ch.isLetter || ch == "'" || ch == "’" {
                start = prev
            } else {
                break
            }
        }
        let word = String(trimmed[start..<end])
        return word.isEmpty ? nil : word
    }

    // MARK: - Shortcut Macro Helper (supports symbol-prefixed triggers like @@, /iban, /adr)

    public static func extractTrailingToken(_ beforeInput: String?) -> String {
        guard let text = beforeInput, !text.isEmpty else { return "" }
        var idx = text.endIndex
        while idx > text.startIndex {
            let prev = text.index(before: idx)
            if text[prev].isWhitespace { break }
            idx = prev
        }
        return String(text[idx..<text.endIndex])
    }

    public func refreshClipboardOTP() {
        cachedFreshOTP = store.activeFreshOTP()
    }

    public func consumeOTP(_ otp: String) {
        store.markOTPConsumed(otp)
        cachedFreshOTP = nil
    }

    private func ensureShortcutsFresh() {
        if loadedShortcutGeneration != store.shortcutGeneration {
            cachedShortcuts = store.loadShortcuts()
            loadedShortcutGeneration = store.shortcutGeneration
        }
    }

    public func resolveMacroTemplate(_ rawExpansion: String, now: Date = Date()) -> String {
        guard rawExpansion.contains("{") else { return rawExpansion }
        var out = rawExpansion
        if out.range(of: "{pano}", options: .caseInsensitive) != nil {
            let latestClip = store.loadClips().first?.text.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            out = out.replacingOccurrences(of: "{pano}", with: latestClip, options: .caseInsensitive)
        }
        if out.range(of: "{saat}", options: .caseInsensitive) != nil {
            let tf = DateFormatter()
            tf.locale = ShadowKeyText.trLocale
            tf.dateFormat = "HH:mm"
            out = out.replacingOccurrences(of: "{saat}", with: tf.string(from: now), options: .caseInsensitive)
        }
        if out.range(of: "{tarih}", options: .caseInsensitive) != nil {
            let df = DateFormatter()
            df.locale = ShadowKeyText.trLocale
            df.dateFormat = "dd.MM.yyyy"
            out = out.replacingOccurrences(of: "{tarih}", with: df.string(from: now), options: .caseInsensitive)
        }
        return out
    }

    public func exactMacroExpansion(beforeInput: String?) -> (triggerLength: Int, expansion: String)? {
        ensureShortcutsFresh()
        let token = Self.extractTrailingToken(beforeInput)
        guard !token.isEmpty else { return nil }
        let tokenLow = ShadowKeyText.lower(token)
        if let matched = cachedShortcuts.first(where: { ShadowKeyText.lower($0.trigger) == tokenLow }) {
            let resolved = resolveMacroTemplate(matched.expansion).trimmingCharacters(in: .whitespaces)
            guard !resolved.isEmpty else { return nil }
            return (token.count, resolved)
        }
        if let builtIn = Self.builtInDynamicMacros(now: Date()).first(where: { $0.trigger == tokenLow || $0.altTrigger == tokenLow }) {
            return (token.count, builtIn.expansion)
        }
        return nil
    }

    // MARK: - Main 3-Slot Prediction API

    public func predict(beforeInput: String?) -> [PredictionSlot] {
        ensureShortcutsFresh()
        // 0. Check User Text Shortcut Macros + Built-in Live Date/Time Macros ("/saat", "/tarih", "/bugün", "/şimdi")
        let trailingToken = Self.extractTrailingToken(beforeInput)
        if !trailingToken.isEmpty {
            let tokenLow = ShadowKeyText.lower(trailingToken)
            if !cachedShortcuts.isEmpty {
                let matchingShortcuts = cachedShortcuts.filter { sc in
                    let trigLow = ShadowKeyText.lower(sc.trigger)
                    return trigLow == tokenLow || (tokenLow.count >= 2 && trigLow.hasPrefix(tokenLow)) || (trigLow.hasPrefix("/") && trigLow.hasPrefix(tokenLow))
                }
                if let topMacro = matchingShortcuts.first {
                    let topResolved = resolveMacroTemplate(topMacro.expansion)
                    let preview = Self.compactMacroPreview(topResolved)
                    let secondMacro = matchingShortcuts.count > 1 ? matchingShortcuts[1] : nil
                    let secondResolved = secondMacro.map { resolveMacroTemplate($0.expansion) }
                    let rightDisplay = secondResolved.map { Self.compactMacroPreview($0) } ?? ""
                    let rightInsertion = secondResolved.map { $0 + " " } ?? ""
                    return [
                        PredictionSlot(display: "\"\(trailingToken)\"", insertion: " ", replaceCount: 0, isLiteralKeep: true),
                        PredictionSlot(display: "⚡ \(preview)", insertion: topResolved + " ", replaceCount: trailingToken.count, isPrimary: true),
                        PredictionSlot(display: rightDisplay, insertion: rightInsertion, replaceCount: secondMacro == nil ? 0 : trailingToken.count)
                    ]
                }
            }
            if tokenLow.hasPrefix("/") && tokenLow.count >= 2 {
                let matchingBuiltIns = Self.builtInDynamicMacros(now: Date()).filter {
                    $0.trigger.hasPrefix(tokenLow) || $0.altTrigger.hasPrefix(tokenLow)
                }
                if let topBuiltIn = matchingBuiltIns.first {
                    let preview = Self.compactMacroPreview(topBuiltIn.expansion)
                    let secondBuiltIn = matchingBuiltIns.count > 1 ? matchingBuiltIns[1] : nil
                    let rightDisplay = secondBuiltIn.map { Self.compactMacroPreview($0.expansion) } ?? ""
                    let rightInsertion = secondBuiltIn.map { $0.expansion + " " } ?? ""
                    return [
                        PredictionSlot(display: "\"\(trailingToken)\"", insertion: " ", replaceCount: 0, isLiteralKeep: true),
                        PredictionSlot(display: "🕒 \(preview)", insertion: topBuiltIn.expansion + " ", replaceCount: trailingToken.count, isPrimary: true),
                        PredictionSlot(display: rightDisplay, insertion: rightInsertion, replaceCount: secondBuiltIn == nil ? 0 : trailingToken.count)
                    ]
                }
            }
        }

        // 0b. Inline Instant Calculator ("450+320=", "1450*1.20=", "(250+150)/4=", "1000+20%=")
        if let math = Self.evaluateMathToken(trailingToken) {
            if math.hasTrailingEquals {
                return [
                    PredictionSlot(display: "\"\(trailingToken)\"", insertion: " ", replaceCount: 0, isLiteralKeep: true),
                    PredictionSlot(display: "🧮 \(math.formatted)", insertion: math.formatted + " ", replaceCount: 0, isPrimary: true),
                    PredictionSlot(display: "↻ \(math.formatted)", insertion: math.formatted + " ", replaceCount: trailingToken.count)
                ]
            } else {
                return [
                    PredictionSlot(display: "\"\(trailingToken)\"", insertion: " ", replaceCount: 0, isLiteralKeep: true),
                    PredictionSlot(display: "= \(math.formatted)", insertion: "=" + math.formatted + " ", replaceCount: 0, isPrimary: true),
                    PredictionSlot(display: math.formatted, insertion: math.formatted + " ", replaceCount: trailingToken.count)
                ]
            }
        }

        let ctx = Self.parseContext(beforeInput)

        if ctx.currentPrefix.isEmpty {
            let freshOTP = cachedFreshOTP

            if ctx.previousWord == nil && (memory.bigrams["^"]?.isEmpty ?? true) {
                if let otp = freshOTP {
                    return [
                        PredictionSlot(display: "Tamam", insertion: "Tamam ", replaceCount: 0),
                        PredictionSlot(display: "🔑 \(otp)", insertion: otp, replaceCount: 0, isPrimary: true, consumedOTP: otp),
                        PredictionSlot(display: "Ben", insertion: "Ben ", replaceCount: 0)
                    ]
                }
                return [
                    PredictionSlot(display: "Ben", insertion: "Ben ", replaceCount: 0),
                    PredictionSlot(display: "Tamam", insertion: "Tamam ", replaceCount: 0, isPrimary: true),
                    PredictionSlot(display: "Sen", insertion: "Sen ", replaceCount: 0)
                ]
            }

            let rawNext = suggestNextWords(after: ctx.previousWord)
            var pool: [String] = []
            for word in rawNext {
                let formatted = applyCase(word, capitalize: ctx.capitalizeSuggestion, allCaps: false)
                if !formatted.isEmpty,
                   !pool.contains(where: { ShadowKeyText.lower($0) == ShadowKeyText.lower(formatted) }) {
                    pool.append(formatted)
                }
                if pool.count == 3 { break }
            }

            let fallbacks = ctx.previousWord == nil ? ["Tamam", "Ben", "Sen", "Selam"] : ["bir", "de", "mi", "ama"]
            for fb in fallbacks where pool.count < 3 {
                let formatted = applyCase(fb, capitalize: ctx.capitalizeSuggestion, allCaps: false)
                if !pool.contains(where: { ShadowKeyText.lower($0) == ShadowKeyText.lower(formatted) }) {
                    pool.append(formatted)
                }
            }

            if let otp = freshOTP {
                return [
                    PredictionSlot(display: pool[0], insertion: pool[0] + " ", replaceCount: 0),
                    PredictionSlot(display: "🔑 \(otp)", insertion: otp, replaceCount: 0, isPrimary: true, consumedOTP: otp),
                    PredictionSlot(display: pool[1], insertion: pool[1] + " ", replaceCount: 0)
                ]
            }

            if let phrase = Self.lookupProverbOrIdiom(beforeInput: beforeInput) {
                let formattedPhrase = applyCase(phrase, capitalize: ctx.capitalizeSuggestion, allCaps: false)
                return [
                    PredictionSlot(display: pool[0], insertion: pool[0] + " ", replaceCount: 0),
                    PredictionSlot(display: formattedPhrase, insertion: formattedPhrase + " ", replaceCount: 0, isPrimary: true),
                    PredictionSlot(display: pool[1], insertion: pool[1] + " ", replaceCount: 0)
                ]
            }

            if let prev = ctx.previousWord,
               let emoji = Self.lookupEmoji(for: prev) {
                return [
                    PredictionSlot(display: pool[1], insertion: pool[1] + " ", replaceCount: 0),
                    PredictionSlot(display: pool[0], insertion: pool[0] + " ", replaceCount: 0, isPrimary: true),
                    PredictionSlot(display: emoji, insertion: emoji + " ", replaceCount: 0)
                ]
            }

            return [
                PredictionSlot(display: pool[1], insertion: pool[1] + " ", replaceCount: 0),
                PredictionSlot(display: pool[0], insertion: pool[0] + " ", replaceCount: 0, isPrimary: true),
                PredictionSlot(display: pool[2], insertion: pool[2] + " ", replaceCount: 0)
            ]
        }

        let rawPrefix = ctx.currentPrefix
        let prefixLower = ShadowKeyText.lower(rawPrefix)
        let replaceLen = rawPrefix.count

        let candidates = rankCompletions(prefixLower: prefixLower, rawPrefix: rawPrefix, previousWord: ctx.previousWord)
            .map { applyCase($0, capitalize: ctx.capitalizeSuggestion, allCaps: ctx.allCapsSuggestion) }

        let primary = candidates.first ?? rawPrefix
        let secondary: String = {
            if candidates.count >= 2 { return candidates[1] }
            if let alt = siblingPreview(for: ShadowKeyText.lower(primary), excluding: prefixLower) {
                return applyCase(alt, capitalize: ctx.capitalizeSuggestion, allCaps: ctx.allCapsSuggestion)
            }
            return ""
        }()

        let primaryLower = ShadowKeyText.lower(primary)
        let isCorrection = primaryLower != prefixLower && !primaryLower.hasPrefix(prefixLower)
        let literalDisplay = isCorrection ? "\"\(rawPrefix)\"" : rawPrefix

        if let emoji = Self.lookupEmoji(for: rawPrefix) {
            return [
                PredictionSlot(display: literalDisplay, insertion: " ", replaceCount: 0, isPrimary: false, isLiteralKeep: true),
                PredictionSlot(display: primary, insertion: primary + " ", replaceCount: replaceLen, isPrimary: true),
                PredictionSlot(display: emoji, insertion: emoji + " ", replaceCount: replaceLen, isPrimary: false)
            ]
        }

        return [
            PredictionSlot(display: literalDisplay, insertion: " ", replaceCount: 0, isPrimary: false, isLiteralKeep: true),
            PredictionSlot(display: primary, insertion: primary + " ", replaceCount: replaceLen, isPrimary: true),
            PredictionSlot(display: secondary, insertion: secondary.isEmpty ? "" : secondary + " ", replaceCount: secondary.isEmpty ? 0 : replaceLen, isPrimary: false)
        ]
    }

    // MARK: - Multi-Stage 277,000-Word Ranking Engine

    private func rankCompletions(prefixLower: String, rawPrefix: String, previousWord: String?) -> [String] {
        var results: [String] = []
        var seen = Set<String>()
        let foldedPrefix = Self.foldASCII(prefixLower)

        func appendUnique(_ word: String, allowSameAsPrefix: Bool = false) {
            let trimmed = word.trimmingCharacters(in: .whitespacesAndNewlines)
            guard trimmed.count >= 2 else { return }
            let low = ShadowKeyText.lower(trimmed)
            if !allowSameAsPrefix && low == prefixLower { return }
            guard !seen.contains(low) else { return }
            seen.insert(low)
            results.append(trimmed)
        }

        // 1. Genuine iOS Text Replacements (where shortcut != phrase, e.g. "omw" -> "Geliyorum")
        for pair in textReplacements where pair.inputLower == prefixLower || (prefixLower.count >= 2 && pair.inputLower.hasPrefix(prefixLower)) {
            appendUnique(pair.output)
            if results.count >= 3 { return results }
        }

        // 1b. TDK Turkish Misspelling & Joined-Word Fixer ("yalnış" -> "yanlış", "herşey" -> "her şey", "malesef" -> "maalesef")
        // Respects user personal dictionary if user explicitly taught/kept the literal word (>= 3 uses)
        if (memory.unigrams[prefixLower] ?? 0) < 3,
           let fixed = Self.commonMisspellings[prefixLower] ?? Self.commonMisspellings[foldedPrefix] {
            appendUnique(fixed)
        }

        // 2. Direct SMS/WhatsApp Turkish Abbreviations
        if let shorthands = Self.abbreviations[prefixLower] ?? Self.abbreviations[foldedPrefix] {
            for s in shorthands { appendUnique(s) }
            if results.count >= 2 { return results }
        }

        // 3. Vowel-Dropped & Spoken Turkish Verb Resolver ("hallediyrm" -> "hallediyorum", "yapıcam" -> "yapacağım")
        for resolved in Self.resolveSpokenOrDroppedVerb(prefixLower) {
            if isKnownOrValidTurkishWord(resolved) {
                appendUnique(resolved)
            }
        }

        // 3b. Turkish Proper Noun & 81-Province Apostrophe Resolver ("istanbula" -> "İstanbul'a", "turkiyenin" -> "Türkiye'nin")
        if let properSplit = resolveProperNounApostrophe(rawPrefix: rawPrefix, prefixLower: prefixLower, foldedPrefix: foldedPrefix) {
            appendUnique(properSplit)
        }

        // 4. Contextual Bigram Prefix Match
        if let prev = previousWord {
            let prevKey = ShadowKeyText.lower(prev)
            if let userNext = memory.bigrams[prevKey] {
                for (w, _) in userNext.sorted(by: { $0.value > $1.value }) {
                    if w.hasPrefix(prefixLower) || Self.foldASCII(w).hasPrefix(foldedPrefix) {
                        appendUnique(w)
                    }
                }
            }
            if let coreNext = Self.coreBigrams[prevKey] {
                for w in coreNext where w.hasPrefix(prefixLower) || Self.foldASCII(w).hasPrefix(foldedPrefix) {
                    appendUnique(w)
                }
            }
        }

        // 5. 15,000-Word Personal Learned Pool (2-char bucket lookup: O(bucket) instead of 15k linear scan)
        let matchingPersonal: [String]
        if prefixLower.count >= 2 {
            let key = String(prefixLower.prefix(2))
            matchingPersonal = personalBuckets[key]?.filter { prefixLower.count == 2 || $0.hasPrefix(prefixLower) } ?? []
        } else {
            matchingPersonal = personalBuckets
                .filter { $0.key.hasPrefix(prefixLower) }
                .flatMap(\.value)
        }
        let userSorted = matchingPersonal.sorted { (memory.unigrams[$0] ?? 0) > (memory.unigrams[$1] ?? 0) }
        for w in userSorted {
            appendUnique(w)
            if results.count >= 3 { break }
        }

        // 6. 277,000-Word Memory-Mapped Frequency & TDK Corpus (2-char bucket lookup: <0.05 ms!)
        let corpusMatches = corpus.matchPrefix(prefixLower: prefixLower, foldedPrefix: foldedPrefix, limit: 4)
        for w in corpusMatches.exact {
            appendUnique(w)
            if results.count >= 3 { break }
        }
        if results.count < 3 {
            for w in corpusMatches.folded {
                appendUnique(w)
                if results.count >= 3 { break }
            }
        }

        // If user already typed an exact complete 50k word with no longer extensions, preserve it cleanly
        if results.isEmpty && corpus.containsExact(prefixLower) {
            appendUnique(prefixLower, allowSameAsPrefix: true)
        }

        // 6b. Phonebook Contact names ONLY as fallback or when typing >=3 chars with uppercase initial (never hijack "b", "gü", "m"!)
        if results.count < 3 && rawPrefix.count >= 3 {
            for pair in contactWords where pair.inputLower.hasPrefix(prefixLower) {
                appendUnique(ShadowKeyText.lower(pair.output))
                if results.count >= 3 { break }
            }
        }

        #if canImport(UIKit)
        // 7. Only invoke UITextChecker when our 50k mmap corpus found 0 matches (avoids 25ms main-thread morphology stalls during fast typing!)
        if results.isEmpty && rawPrefix.count >= 3 {
            let ns = rawPrefix as NSString
            let range = NSRange(location: 0, length: ns.length)
            let miss = textChecker.rangeOfMisspelledWord(in: rawPrefix, range: range, startingAt: 0, wrap: false, language: checkerLanguage)
            if miss.location != NSNotFound,
               let guesses = textChecker.guesses(forWordRange: range, in: rawPrefix, language: checkerLanguage) {
                for g in guesses.prefix(3) {
                    appendUnique(g)
                    if results.count >= 2 { break }
                }
            }
        }
        #endif

        return results
    }

    private func isKnownOrValidTurkishWord(_ word: String) -> Bool {
        let low = ShadowKeyText.lower(word)
        if corpus.containsExact(low) { return true }
        #if canImport(UIKit)
        let ns = low as NSString
        let miss = textChecker.rangeOfMisspelledWord(
            in: low,
            range: NSRange(location: 0, length: ns.length),
            startingAt: 0,
            wrap: false,
            language: checkerLanguage
        )
        return miss.location == NSNotFound
        #else
        return true
        #endif
    }

    private func siblingPreview(for primaryLower: String, excluding prefixLower: String) -> String? {
        guard primaryLower.count >= 4 else { return nil }
        let stemLen = min(5, max(3, primaryLower.count - 2))
        let stem = String(primaryLower.prefix(stemLen))
        let matches = corpus.matchPrefix(prefixLower: stem, foldedPrefix: Self.foldASCII(stem), limit: 4)
        for m in (matches.exact + matches.folded) where m != primaryLower && m != prefixLower {
            return m
        }
        return nil
    }

    private func suggestNextWords(after previousWord: String?) -> [String] {
        var results: [String] = []
        var seen = Set<String>()

        func appendUnique(_ w: String) {
            let trimmed = w.trimmingCharacters(in: .whitespacesAndNewlines)
            guard trimmed.count >= 2 else { return }
            let low = ShadowKeyText.lower(trimmed)
            guard !seen.contains(low) else { return }
            seen.insert(low)
            results.append(trimmed)
        }

        let key = previousWord.map { ShadowKeyText.lower($0) } ?? "^"

        if let learned = memory.bigrams[key] {
            for (word, _) in learned.sorted(by: { $0.value > $1.value }).prefix(3) {
                appendUnique(word)
            }
        }

        if let core = Self.coreBigrams[key] ?? Self.coreBigrams[Self.foldASCII(key)] {
            for w in core {
                appendUnique(w)
                if results.count >= 3 { return results }
            }
        }

        let connectors = (key == "^")
            ? ["Tamam", "Ben", "Sen", "Selam"]
            : ["bir", "de", "mi", "ama", "için", "var"]
        for c in connectors {
            appendUnique(c)
            if results.count >= 3 { break }
        }
        return results
    }

    // MARK: - Turkish Proverbs & Idioms Multi-Word Completion Engine

    public static func lookupProverbOrIdiom(beforeInput: String?) -> String? {
        guard let raw = beforeInput, !raw.isEmpty else { return nil }
        // Only trigger after trailing whitespace (user finished typing the trigger words)
        guard let lastCh = raw.last, lastCh.isWhitespace else { return nil }

        // Extract last up to 4 alphabetic word tokens before trailing space
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        var tokens: [String] = []
        var current = ""
        for ch in trimmed.reversed() {
            if ch.isLetter || ch == "'" || ch == "’" {
                current.append(ch)
            } else if ch.isWhitespace {
                if !current.isEmpty {
                    tokens.append(String(current.reversed()))
                    current.removeAll(keepingCapacity: true)
                    if tokens.count == 4 { break }
                }
            } else {
                // Punctuation boundary breaks phrase context
                if !current.isEmpty {
                    tokens.append(String(current.reversed()))
                }
                break
            }
        }
        if !current.isEmpty && tokens.count < 4 {
            tokens.append(String(current.reversed()))
        }
        guard tokens.count >= 2 else { return nil }
        let ordered = tokens.reversed().map { foldASCII(ShadowKeyText.lower($0)) }

        // Longest-first lookup (4 words -> 3 words -> 2 words)
        for length in stride(from: min(4, ordered.count), through: 2, by: -1) {
            let key = ordered.suffix(length).joined(separator: " ")
            if let completion = proverbAndIdiomCompletions[key] {
                return completion
            }
        }
        return nil
    }

    /// ASCII-folded 2..4 word Turkish proverbs & idioms -> natural Turkish completion
    private static let proverbAndIdiomCompletions: [String: String] = [
        // Atasözleri (Proverbs)
        "gec olsun": "güç olmasın",
        "erken kalkan": "yol alır",
        "erken kalkan erken": "yol alır",
        "sakla samani": "gelir zamanı",
        "damlaya damlaya": "göl olur",
        "ayagini yorganina": "göre uzat",
        "agac yasken": "eğilir",
        "acele ise": "şeytan karışır",
        "azicik asim": "kaygısız başım",
        "bir elin nesi": "var iki elin sesi var",
        "bir elin nesi var": "iki elin sesi var",
        "ne ekersen": "onu biçersin",
        "gozden irak": "gönülden de ırak olur",
        "gozden irak olan": "gönülden de ırak olur",
        "sabreden dervis": "muradına ermiş",
        "gulu seven": "dikenine katlanır",
        "bal tutan": "parmağını yalar",
        "lafla peynir": "gemisi yürümez",
        "lafla peynir gemisi": "yürümez",
        "komsu komsunun": "külüne muhtaçtır",
        "can bogazdan": "gelir",
        "dost kara gunde": "belli olur",
        "isleyen demir": "pas tutmaz",
        "tatli dil": "yılanı deliğinden çıkarır",
        "uzum uzume": "baka baka kararır",
        "ak akce": "kara gün içindir",
        "bakarsan bag": "bakmazsan dağ olur",
        "besle kargayi": "oysun gözünü",
        "bugunun isini": "yarına bırakma",
        "davulun sesi": "uzaktan hoş gelir",
        "denize dusen": "yılana sarılır",
        "evdeki hesap": "çarşıya uymaz",
        "gunes girmeyen": "eve doktor girer",
        "hamama giren": "terler",
        "her iste": "bir hayır vardır",
        "her yigidin": "bir yoğurt yiyişi vardır",
        "iyilik yap": "denize at",
        "keskin sirke": "küpüne zarar",
        "korkunun ecele": "faydası yoktur",
        "minareyi calan": "kılıfını hazırlar",
        "mum dibine": "ışık vermez",
        "para parayi": "çeker",
        "ruzgar eken": "fırtına biçer",
        "sutten agzi": "yanan yoğurdu üfleyerek yer",
        "sutten agzi yanan": "yoğurdu üfleyerek yer",
        "tasima su": "ile değirmen dönmez",
        "tasima su ile": "değirmen dönmez",
        "ummadigin tas": "baş yarar",
        "yalancinin mumu": "yatsıya kadar yanar",
        "zararin neresinden": "dönülse kârdır",
        "zaman her": "şeyin ilacıdır",
        "zaman her seyin": "ilacıdır",
        "ates dustugu": "yeri yakar",
        "ates olmayan": "yerden duman çıkmaz",
        "ates olmayan yerden": "duman çıkmaz",
        "bin bilsen": "de bir bilene danış",
        "bin bilsen de": "bir bilene danış",
        "can cikmayinca": "huy çıkmaz",
        "civi civiyi": "söker",
        "degirmen iki": "taştan muhabbet iki baştan",
        "dikensiz gul": "olmaz",
        "dost aci": "söyler",
        "el elden": "üstündür",
        "elma agacindan": "uzağa düşmez",
        "emek olmadan": "yemek olmaz",
        "eski dost": "düşman olmaz",
        "fazla mal": "göz çıkarmaz",
        "gulme komsuna": "gelir başına",
        "gun dogmadan": "neler doğar",
        "hatasiz kul": "olmaz",
        "her horoz": "kendi çöplüğünde öter",
        "her koyun": "kendi bacağından asılır",
        "her seyin": "başı sağlık",
        "iki karpuz": "bir koltuğa sığmaz",
        "insan yedisinde": "ne ise yetmişinde de odur",
        "it urur": "kervan yürür",
        "kedi uzanamadigi": "ciğere mundar der",
        "kendi dusen": "ağlamaz",
        "kizim sana": "söylüyorum gelinim sen anla",
        "kurt kocayinca": "köpeklerin maskarası olur",
        "ne oldum": "dememeli ne olacağım demeli",
        "nerede hareket": "orada bereket",
        "ofke ile": "kalkan zararla oturur",
        "ofke ile kalkan": "zararla oturur",
        "olacakla olecege": "çare bulunmaz",
        "olmaz olmaz": "deme olmaz olmaz",
        "sabrin sonu": "selamettir",
        "saglam kafa": "sağlam vücutta bulunur",
        "saman altindan": "su yürütmek",
        "son pismanlik": "fayda vermez",
        "soz gumusse": "sükût altındır",
        "su akar": "yolunu bulur",
        "su uyur": "düşman uyumaz",
        "tas yerinde": "ağırdır",
        "tekerlek donunce": "yol açılır",
        "ucuz etin": "yahnisi yavan olur",
        "vakitsiz oten": "horozun başını keserler",
        "yalniz tas": "duvar olmaz",
        "yanlis hesap": "Bağdat'tan döner",
        "yuvarlanan tas": "yosun tutmaz",

        // Günlük Deyimler ve Kalıplar (Idioms & Everyday Phrases)
        "goz kulak": "ol",
        "lafi agzimdan": "aldın",
        "eline koluna": "sağlık",
        "allah razi": "olsun",
        "canin sag": "olsun",
        "bas goz": "üstüne",
        "icim rahat": "etti",
        "gonlun rahat": "olsun",
        "kulak misafiri": "oldum",
        "etekleri zil": "çalıyor",
        "agzi kulaklarina": "vardı",
        "kili kirk": "yarar",
        "pireyi deve": "yapma",
        "suya sabuna": "dokunmadan",
        "tuz biber": "ekti",
        "yuzu suyu": "hürmetine",
        "dili damagi": "kurudu",
        "eli kulaginda": "gelmek üzere",
        "goz acip": "kapayıncaya kadar",
        "igne atsan": "yere düşmez",
        "kas yapayim": "derken göz çıkardı",
        "nabza gore": "şerbet",
        "sacini supurge": "etti",
        "tas ustunde": "taş bırakmadı",
        "yuregim agzima": "geldi",
        "hayirli isler": "bol kazançlar",
        "iyi ki": "varsın",
        "eline emegine": "sağlık",
        "agzina yuregine": "sağlık",
        "allah kolaylik": "versin",
        "allah uzun": "ömürler versin",
        "allah sifalar": "versin",
        "allah rahmet": "eylesin",
        "basin sag": "olsun",
        "basiniz sag": "olsun",
        "gozun aydin": "olsun",
        "hayirli olsun": "güle güle kullan",
        "gule gule": "kullan",
        "afiyet olsun": "eline sağlık",
        "cok tesekkur": "ederim",
        "rica ederim": "ne demek",
        "ozur dilerim": "kusura bakma",
        "kusura bakma": "geç kaldım",
        "haber ver": "bekliyorum",
        "kendine iyi": "bak",
        "gorusmek uzere": "hoşça kal"
    ]

    // MARK: - 15,000-Word Personal Learning Engine

    public func recordWord(_ rawWord: String, previousWord: String?, boost: Int = 1, teachSystemChecker: Bool = false) {
        let trimmed = rawWord.trimmingCharacters(in: .whitespacesAndNewlines)
        guard Self.isValidLearnableWord(trimmed) else { return }

        let wordLower = ShadowKeyText.lower(trimmed)
        let isNewWord = (memory.unigrams[wordLower] == nil)
        memory.unigrams[wordLower, default: 0] += boost
        if isNewWord {
            personalBuckets[String(wordLower.prefix(2)), default: []].insert(wordLower)
        }

        let prevKey = previousWord.flatMap { Self.isValidLearnableWord($0) ? ShadowKeyText.lower($0) : nil } ?? "^"
        var followers = memory.bigrams[prevKey] ?? [:]
        followers[wordLower, default: 0] += boost
        memory.bigrams[prevKey] = followers

        #if canImport(UIKit)
        if teachSystemChecker && !UITextChecker.hasLearnedWord(trimmed) {
            UITextChecker.learnWord(trimmed)
        }
        #endif

        isDirty = true
        unsavedTicks += 1
        flushIfNeeded(force: false)
    }

    public func recordCompletedBeforeSpace(_ contextBeforeSpace: String?) {
        guard let ctx = contextBeforeSpace, !ctx.isEmpty else { return }
        let parsed = Self.parseContext(ctx)
        guard !parsed.currentPrefix.isEmpty else { return }
        recordWord(parsed.currentPrefix, previousWord: parsed.previousWord)
    }

    public static func isValidLearnableWord(_ word: String) -> Bool {
        guard (2...28).contains(word.count),
              let first = word.first, first.isLetter,
              let last = word.last, last.isLetter else { return false }
        var letterCount = 0
        for ch in word {
            if ch.isLetter {
                letterCount += 1
            } else if ch != "'" && ch != "’" {
                return false
            }
        }
        return letterCount >= 2
    }

    private func trimMemoryIfNeeded() {
        if memory.unigrams.count > Self.maxPersonalWords {
            let keepCount = Self.maxPersonalWords - 1_000
            let top = memory.unigrams.sorted { $0.value > $1.value }.prefix(keepCount)
            memory.unigrams = Dictionary(uniqueKeysWithValues: top.map { ($0.key, $0.value) })
            rebuildPersonalBuckets()
        }
        if memory.bigrams.count > Self.maxPersonalBigramContexts {
            let keepKeys = Self.maxPersonalBigramContexts - 600
            let topKeys = memory.bigrams.sorted {
                $0.value.values.reduce(0, +) > $1.value.values.reduce(0, +)
            }.prefix(keepKeys)
            memory.bigrams = Dictionary(uniqueKeysWithValues: topKeys.map { ($0.key, $0.value) })
        }
        for (k, followers) in memory.bigrams where followers.count > 12 {
            let topF = followers.sorted { $0.value > $1.value }.prefix(12)
            memory.bigrams[k] = Dictionary(uniqueKeysWithValues: topF.map { ($0.key, $0.value) })
        }
    }

    // MARK: - Case & Phonetic Helpers

    private func applyCase(_ word: String, capitalize: Bool, allCaps: Bool) -> String {
        guard !word.isEmpty else { return word }
        if allCaps { return ShadowKeyText.upper(word) }
        // Preserve already-capitalized proper nouns (e.g. "İstanbul'a", "Türkiye'nin", "WhatsApp") even mid-sentence
        if let first = word.first {
            let fStr = String(first)
            if fStr == ShadowKeyText.upper(fStr) && fStr != ShadowKeyText.lower(fStr) {
                return word
            }
        }
        if capitalize {
            let first = String(word.prefix(1))
            let rest = String(word.dropFirst())
            return ShadowKeyText.upper(first) + rest
        }
        return word
    }

    private static func compactMacroPreview(_ text: String) -> String {
        let single = text.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        return single.count > 15 ? String(single.prefix(14)) + "…" : single
    }

    public static func foldASCII(_ text: String) -> String {
        var out = String.UnicodeScalarView()
        out.reserveCapacity(text.unicodeScalars.count)
        for ch in ShadowKeyText.lower(text) {
            switch ch {
            case "ç": out.append("c")
            case "ğ": out.append("g")
            case "ı": out.append("i")
            case "ö": out.append("o")
            case "ş": out.append("s")
            case "ü": out.append("u")
            case "â": out.append("a")
            case "î": out.append("i")
            case "û": out.append("u")
            default:
                for sc in ch.unicodeScalars { out.append(sc) }
            }
        }
        return String(out)
    }

    // MARK: - Spoken & Vowel-Dropped Turkish Verb Resolver

    private static func resolveSpokenOrDroppedVerb(_ wordLower: String) -> [String] {
        var candidates: [String] = []

        func fourWayVowel(for stem: String) -> String {
            guard let v = stem.last(where: { "aeıioöuü".contains($0) }) else { return "i" }
            switch v {
            case "a", "ı": return "ı"
            case "e", "i": return "i"
            case "o", "u": return "u"
            case "ö", "ü": return "ü"
            default: return "i"
            }
        }

        func twoWayFront(for stem: String) -> Bool {
            guard let v = stem.last(where: { "aeıioöuü".contains($0) }) else { return true }
            return "eiöü".contains(v)
        }

        let yorumEndings = ["iyrm", "ıyrm", "uyrm", "üyrm", "iyom", "ıyom", "uyom", "üyom", "yrm", "yom"]
        for ending in yorumEndings where wordLower.count > ending.count + 1 && wordLower.hasSuffix(ending) {
            let rawStem = String(wordLower.dropLast(ending.count))
            for stem in candidateTurkishStems(rawStem) {
                let iv = fourWayVowel(for: stem)
                let base = stemEndsWithVowel(stem) ? String(stem.dropLast()) : stem
                let v2 = fourWayVowel(for: base.isEmpty ? stem : base)
                candidates.append(base + v2 + "yorum")
                candidates.append(stem + (twoWayFront(for: stem) ? "eyim" : "ayım"))
                candidates.append(base + iv + "yor")
            }
            break
        }

        let yorsunEndings = ["iyrsn", "ıyrsn", "uyrsn", "üyrsn", "iyosun", "ıyosun", "uyosun", "üyosun", "yrsn", "iyon", "ıyon", "uyon", "üyon"]
        for ending in yorsunEndings where wordLower.count > ending.count + 1 && wordLower.hasSuffix(ending) {
            let rawStem = String(wordLower.dropLast(ending.count))
            for stem in candidateTurkishStems(rawStem) {
                let base = stemEndsWithVowel(stem) ? String(stem.dropLast()) : stem
                let iv = fourWayVowel(for: base.isEmpty ? stem : base)
                candidates.append(base + iv + "yorsun")
            }
            break
        }

        let yoruzEndings = ["iyrz", "ıyrz", "uyrz", "üyrz", "yrz", "iyoz", "ıyoz", "uyoz", "üyoz"]
        for ending in yoruzEndings where wordLower.count > ending.count + 1 && wordLower.hasSuffix(ending) {
            let rawStem = String(wordLower.dropLast(ending.count))
            for stem in candidateTurkishStems(rawStem) {
                let base = stemEndsWithVowel(stem) ? String(stem.dropLast()) : stem
                let iv = fourWayVowel(for: base.isEmpty ? stem : base)
                candidates.append(base + iv + "yoruz")
            }
            break
        }

        let yorEndings = ["iyr", "ıyr", "uyr", "üyr"]
        for ending in yorEndings where wordLower.count > ending.count + 1 && wordLower.hasSuffix(ending) {
            let rawStem = String(wordLower.dropLast(ending.count))
            for stem in candidateTurkishStems(rawStem) {
                let base = stemEndsWithVowel(stem) ? String(stem.dropLast()) : stem
                let iv = fourWayVowel(for: base.isEmpty ? stem : base)
                candidates.append(base + iv + "yor")
                candidates.append(base + iv + "yorum")
            }
            break
        }

        let futureEndings = ["icem", "ıcam", "ucam", "ücem", "ecem", "acam", "cem", "cam"]
        for ending in futureEndings where wordLower.count > ending.count + 1 && wordLower.hasSuffix(ending) {
            let rawStem = String(wordLower.dropLast(ending.count))
            for stem in candidateTurkishStems(rawStem) {
                let front = twoWayFront(for: stem)
                let buffer = stemEndsWithVowel(stem) ? "y" : ""
                candidates.append(stem + buffer + (front ? "eceğim" : "acağım"))
                candidates.append(stem + buffer + (front ? "ecek" : "acak"))
            }
            break
        }

        return candidates
    }

    private static func stemEndsWithVowel(_ s: String) -> Bool {
        guard let last = s.last else { return false }
        return "aeıioöuü".contains(last)
    }

    private static let commonVerbSoftStems: [String: String] = [
        "halled": "halled", "hallet": "halled", "gel": "gel", "gid": "gid", "git": "gid",
        "yap": "yap", "bak": "bak", "bil": "bil", "gor": "gör", "gorus": "görüş",
        "calis": "çalış", "konus": "konuş", "dusun": "düşün", "ogren": "öğren", "ode": "öde",
        "gonder": "gönder", "gotur": "götür", "cik": "çık", "ac": "aç", "sec": "seç",
        "gec": "geç", "don": "dön", "cek": "çek", "birak": "bırak", "hazirla": "hazırla",
        "yukle": "yükle", "degistir": "değiştir", "duzenle": "düzenle", "paylas": "paylaş",
        "katil": "katıl", "ayril": "ayrıl", "bulus": "buluş", "yetis": "yetiş", "uzul": "üzül",
        "guven": "güven", "kayded": "kayded", "kaydet": "kayded", "bekl": "bekle", "ist": "iste",
        "soyl": "söyle", "soyle": "söyle", "basl": "başla", "basla": "başla", "anl": "anla"
    ]

    private static func candidateTurkishStems(_ raw: String) -> [String] {
        var out = [raw]
        let folded = foldASCII(raw)
        if let mapped = commonVerbSoftStems[folded], !out.contains(mapped) {
            out.insert(mapped, at: 0)
        }
        return out
    }

    // MARK: - Everyday Abbreviations & Bigrams

    private static let abbreviations: [String: [String]] = [
        "slm": ["selam", "selamlar"],
        "slmlr": ["selamlar", "selam"],
        "mrb": ["merhaba", "merhabalar"],
        "mrblar": ["merhabalar", "merhaba"],
        "nbr": ["ne haber", "nasılsın"],
        "nsl": ["nasıl", "nasılsın"],
        "nslsn": ["nasılsın", "nasılsınız"],
        "naslsn": ["nasılsın", "nasılsınız"],
        "nasilsin": ["nasılsın", "nasılsınız"],
        "tmm": ["tamam", "tamamdır"],
        "tm": ["tamam", "tamamdır"],
        "tmmdr": ["tamamdır", "tamam"],
        "tsk": ["teşekkürler", "teşekkür ederim"],
        "tşk": ["teşekkürler", "teşekkür ederim"],
        "tsklr": ["teşekkürler", "teşekkür ederim"],
        "tesekkurler": ["teşekkürler", "teşekkür ederim"],
        "saol": ["sağ ol", "teşekkürler"],
        "sgl": ["sağ ol", "teşekkürler"],
        "eyv": ["eyvallah", "sağ ol"],
        "eyw": ["eyvallah", "sağ ol"],
        "grsrz": ["görüşürüz", "görüşelim"],
        "grs": ["görüşürüz", "görüşelim"],
        "gorusuruz": ["görüşürüz", "görüşelim"],
        "ins": ["inşallah", "umarım"],
        "inslh": ["inşallah", "umarım"],
        "msj": ["mesaj", "mesajı"],
        "knk": ["kanka", "kankam"],
        "hg": ["hoş geldin", "hoş geldiniz"],
        "hb": ["hoş bulduk", "haber"],
        "ig": ["iyi geceler", "ilgili"],
        "kg": ["kolay gelsin", "kardeşim"],
        "kib": ["kendine iyi bak"],
        "dgko": ["doğum günün kutlu olsun"],
        "aeo": ["Allaha emanet ol"],
        "kb": ["kusura bakma", "kusura bakmayın"],
        "ozr": ["özür dilerim", "özür"],
        "tbr": ["tebrikler", "tebrik ederim"],
        "lütfn": ["lütfen"],
        "lutfen": ["lütfen"],
        "evt": ["evet", "elbette"],
        "hyr": ["hayır", "hayırlısı"],
        "bisi": ["bir şey", "birisi"],
        "bisey": ["bir şey", "bir şeyler"],
        "fln": ["falan", "filan"],
        "ztn": ["zaten", "zaman"],
        "bnc": ["bence", "bunu"],
        "glba": ["galiba", "güzel"],
        "hrld": ["herhalde", "harika"],
        "krdsm": ["kardeşim", "kusura"],
        "arkdslr": ["arkadaşlar", "arkadaş"],
        "dk": ["dakika", "direkt"],
        "sn": ["saniye", "sen"],
        "tlf": ["telefon", "taraf"],
        "pc": ["bilgisayar", "parça"],
        "wp": ["WhatsApp", "mesaj"],
        "napiyon": ["ne yapıyorsun", "nasılsın"],
        "napıyosun": ["ne yapıyorsun", "nasılsın"],
        "napiyosun": ["ne yapıyorsun", "nasılsın"]
    ]

    private static let coreBigrams: [String: [String]] = [
        "^": ["tamam", "ben", "sen"],
        // Selamlaşma & Nezaket Kalıpları
        "selam": ["kanka", "nasılsın", "abi", "canım", "arkadaşlar"],
        "selamün": ["aleyküm"],
        "aleyküm": ["selam"],
        "merhaba": ["nasılsınız", "arkadaşlar", "efendim", "hocam"],
        "günaydın": ["canım", "arkadaşlar", "nasılsın", "herkese"],
        "tünaydın": ["arkadaşlar", "efendim"],
        "iyi": ["geceler", "akşamlar", "günler", "ki", "çalışmalar", "yolculuklar"],
        "hayırlı": ["olsun", "işler", "geceler", "cumalar", "sabahlar", "ramazanlar"],
        "kolay": ["gelsin", "değil", "olsun"],
        "teşekkür": ["ederim", "ediyorum", "ederiz"],
        "teşekkürler": ["abi", "canım", "efendim", "hocam"],
        "rica": ["ederim", "ediyorum", "edeceğim"],
        "kusura": ["bakma", "bakmayın", "kalma"],
        "özür": ["dilerim", "diliyorum"],
        "allah": ["razı", "korusun", "emanet", "kabul", "rahmet", "yardımcın"],
        "allaha": ["emanet", "şükür"],
        "inşallah": ["olur", "güzel", "yakında", "hayırlısı"],
        "maşallah": ["çok", "sana", "nazar"],
        "afiyet": ["olsun", "şeker"],
        "eline": ["sağlık", "emeğine", "koluna"],
        "ellerine": ["sağlık"],
        "emeğine": ["sağlık"],
        "yüreğine": ["sağlık"],
        "ağzına": ["sağlık"],
        "geçmiş": ["olsun", "zaman"],
        "başınız": ["sağ", "sağolsun"],
        "gözün": ["aydın", "arkada"],
        "doğum": ["günün", "günü", "gününü"],
        "günün": ["kutlu", "nasıl", "aydın"],
        "kutlu": ["olsun"],
        "nice": ["mutlu", "senelere", "yıllara"],
        "mutlu": ["yıllar", "ol", "günler"],
        "yeni": ["bir", "yıl", "iş", "geldi"],
        "hoş": ["geldin", "bulduk", "geldiniz", "oldu"],
        "güle": ["güle", "kullan"],
        "kendine": ["iyi", "dikkat", "çok"],
        "dikkat": ["et", "edin", "çekici"],
        "sağ": ["ol", "olun", "salim"],
        // Zamirler & Kişi Bağlamları
        "ben": ["de", "şimdi", "geliyorum", "sana", "hallediyorum"],
        "sen": ["de", "ne", "nasılsın", "misin", "bilirsin"],
        "biz": ["de", "şimdi", "geliyoruz", "buradayız"],
        "siz": ["de", "nasılsınız", "ne"],
        "bana": ["göre", "bir", "da", "haber", "konum"],
        "sana": ["da", "bir", "haber", "kolay", "söyledim"],
        "ona": ["göre", "da", "söyle"],
        "bize": ["göre", "de", "haber"],
        "size": ["de", "iyi", "kolay", "nasıl"],
        "benim": ["için", "de", "aklıma", "haberim"],
        "senin": ["için", "de", "gibi", "le"],
        "onun": ["için", "da", "yerine"],
        "bizim": ["için", "evde", "tarafta"],
        "bunu": ["da", "nasıl", "bana"],
        "şunu": ["bir", "da", "söyleyeyim"],
        "onu": ["da", "ben", "sonra"],
        "böyle": ["bir", "olmaz", "daha", "devam"],
        "şöyle": ["bir", "yapalım", "olsun"],
        "öyle": ["mi", "bir", "olsun", "değil"],
        "burada": ["mısın", "bekliyorum", "çok", "yok"],
        "orada": ["mısın", "ne", "havalar"],
        "buraya": ["gel", "kadar", "bıraktım"],
        "oraya": ["geliyorum", "geçeceğim", "yakın"],
        // Soru & Bağlaç Kalıpları
        "ne": ["yapıyorsun", "zaman", "oldu", "var", "kadar", "dersin"],
        "nasıl": ["gidiyor", "oldu", "yani", "bir", "yapacağız"],
        "neden": ["olmasın", "böyle", "acaba", "gelmedin"],
        "niye": ["öyle", "böyle", "gelmedin", "ki"],
        "kim": ["var", "geldi", "bilir", "dedi"],
        "hangi": ["gün", "saatte", "tarafta", "konuda"],
        "kaç": ["gün", "kişi", "lira", "saat", "dakika"],
        "kaçta": ["geleceksin", "çıkarız", "başlıyor", "buluşalım"],
        "nerede": ["kaldın", "buluşalım", "oldun", "oturuyorsun"],
        "nereye": ["gidiyorsun", "gidelim", "bırakayım"],
        "nereden": ["geliyorsun", "biliyorsun", "çıktı"],
        "acaba": ["ne", "olur", "müsait"],
        "belki": ["de", "yarın", "sonra"],
        "galiba": ["öyle", "biraz", "ben"],
        "sanırım": ["öyle", "bu", "biraz"],
        "bence": ["de", "çok", "gayet", "olur"],
        "sence": ["nasıl", "olur", "ne"],
        "zaten": ["ben", "öyle", "var", "biliyorum"],
        "aslında": ["çok", "ben", "öyle", "güzel"],
        "ama": ["ben", "yine", "çok", "sonra"],
        "fakat": ["bu", "yine", "çok"],
        "ancak": ["bu", "o", "yarın"],
        "çünkü": ["çok", "ben", "daha"],
        "yani": ["ben", "öyle", "ne", "tam"],
        "mesela": ["yani", "ben", "yarın"],
        "özellikle": ["de", "bu", "akşam"],
        "kesinlikle": ["katılıyorum", "öyle", "doğru"],
        "tabii": ["ki", "olur", "efendim"],
        "elbette": ["olur", "ki"],
        "maalesef": ["yok", "olmadı", "gelemiyorum"],
        "keşke": ["olsa", "sen", "daha"],
        "umarım": ["iyisindir", "her", "güzel"],
        "lütfen": ["bana", "biraz", "dikkat"],
        // Zaman & Miktar İfadeleri
        "çok": ["güzel", "iyi", "teşekkürler", "sağol", "mutlu", "fazla"],
        "bir": ["şey", "az", "daha", "dakika", "bakayım", "türlü"],
        "biraz": ["sonra", "bekle", "daha", "geç"],
        "birazdan": ["geliyorum", "çıkarım", "ararım"],
        "az": ["önce", "sonra", "kaldı"],
        "daha": ["sonra", "iyi", "fazla", "önce", "güzel"],
        "en": ["kısa", "iyi", "son", "az", "çok"],
        "hiç": ["bir", "yok", "sorma", "gerek", "fark"],
        "her": ["şey", "zaman", "gün", "türlü", "ihtimale"],
        "hep": ["birlikte", "beraber", "aynı"],
        "o": ["zaman", "kadar", "yüzden", "halde"],
        "bu": ["arada", "kadar", "akşam", "gün", "konuda", "hafta"],
        "şu": ["an", "anda", "işi", "konuyu"],
        "bugün": ["çok", "müsait", "ne", "akşam"],
        "yarın": ["sabah", "akşam", "görüşürüz", "müsait"],
        "dün": ["akşam", "gece", "konuştuk"],
        "şimdi": ["geliyorum", "çıktım", "gördüm", "ne", "müsait"],
        "hemen": ["geliyorum", "bakıyorum", "hallediyorum", "dönüyorum"],
        "sabah": ["erkenden", "görüşürüz", "kahvaltı"],
        "öğleden": ["sonra"],
        "akşam": ["görüşürüz", "müsait", "konuşuruz", "yemeği"],
        "gece": ["geç", "yarısı", "uyuyamadım"],
        "hafta": ["sonu", "içi", "boyunca"],
        "haftaya": ["görüşürüz", "bakarız", "inşallah"],
        "gelecek": ["hafta", "ay", "misin"],
        "geçen": ["hafta", "gün", "ay"],
        "saat": ["kaçta", "kaç", "gibi", "sonra"],
        // Günlük Mesajlaşma, İş & Lojistik
        "tamam": ["kanka", "o", "zaman", "hallediyorum", "olur", "canım"],
        "evet": ["ya", "doğru", "olur", "abi"],
        "hayır": ["ya", "yok", "değil"],
        "peki": ["o", "zaman", "tamam", "sen"],
        "haber": ["ver", "var", "ederim", "bekliyorum", "verirsin"],
        "mesaj": ["attım", "geldi", "at", "yazdım"],
        "telefon": ["açtım", "çekmiyor", "numarası", "şarjda"],
        "konum": ["at", "attım", "atar", "gönder"],
        "adres": ["bilgisi", "at", "neresi"],
        "iban": ["at", "attım", "gönder", "numarası"],
        "hesap": ["numarası", "özeti", "ödeme"],
        "para": ["gönderdim", "çektim", "yatırdım", "üstü"],
        "kargo": ["geldi", "takip", "teslim"],
        "sipariş": ["verdim", "geldi", "numarası"],
        "toplantı": ["var", "bitti", "saati", "halindeyim"],
        "eve": ["geldim", "gidiyorum", "geçiyorum", "yaklaştım"],
        "evde": ["misin", "yok", "var", "bekliyorum"],
        "evden": ["çıktım", "çıkıyorum", "çalışıyorum"],
        "işe": ["gidiyorum", "geldim", "başladım"],
        "işten": ["çıktım", "çıkıyorum", "sonra"],
        "yola": ["çıktım", "çıkıyorum", "devam"],
        "yolda": ["kaldım", "geliyorum", "trafik"],
        "var": ["mı", "ama", "tabii", "benim"],
        "yok": ["ya", "mu", "vallahi", "daha"],
        "olur": ["mu", "tabii", "inşallah", "öyle"],
        "olmaz": ["öyle", "mı", "ki"],
        "oldu": ["mu", "bu", "o", "tamam"],
        "lazım": ["olursa", "bana", "değil", "ama"],
        "gerek": ["yok", "var", "kalmadı", "duymadım"],
        "müsait": ["misin", "olunca", "değilim", "zaman"],
        "uygun": ["mudur", "olursa", "zaman", "fiyat"],
        "hazır": ["mısın", "olunca", "değil"],
        "anladım": ["tamam", "abi", "çok", "ben"],
        "biliyorum": ["ama", "zaten", "ben"],
        "bilmiyorum": ["ki", "vallahi", "ama"],
        "bakalım": ["ne", "olacak", "artık"],
        "fark": ["etmez", "ettiysen", "var"],
        "sorun": ["değil", "yok", "olmaz", "var"],
        "sıkıntı": ["yok", "değil", "olmaz"],
        "ister": ["misin", "istemez"],
        "canım": ["benim", "ya", "çok"],
        "kanka": ["ne", "müsait", "bak"],
        "kardeşim": ["benim", "ne", "nasılsın"],
        "abi": ["ne", "müsait", "ben", "tamam"],
        "abla": ["nasılsın", "müsait", "tamam"],
        "arkadaşlar": ["merhaba", "iyi", "bugün"]
    ]

    // MARK: - iPhone-Style Dynamic Hitbox Language & Turkish Phonotactic Scorer (<0.01ms/tap)

    public func nextLetterLogBoost(beforeInput: String?, candidateLower: String) -> Double {
        guard let ch = candidateLower.first, candidateLower.count == 1 else { return 0.0 }
        let ctx = Self.parseContext(beforeInput)

        // 1. Word-initial position: use bigram context + Turkish word-start rules ('ğ' never starts a word)
        if ctx.currentPrefix.isEmpty {
            if ch == "ğ" { return -1.05 }
            var boost = ("qwx".contains(ch)) ? -0.25 : 0.0
            if let prev = ctx.previousWord {
                let prevKey = ShadowKeyText.lower(prev)
                if let userNext = memory.bigrams[prevKey] {
                    let topUser = userNext.sorted { $0.value > $1.value }.prefix(3)
                    for (idx, item) in topUser.enumerated() where item.key.first == ch {
                        boost = max(boost, idx == 0 ? 0.65 : 0.42)
                    }
                }
                if let coreNext = Self.coreBigrams[prevKey] ?? Self.coreBigrams[Self.foldASCII(prevKey)] {
                    for (idx, word) in coreNext.prefix(3).enumerated() where word.first == ch {
                        boost = max(boost, idx == 0 ? 0.60 : 0.38)
                    }
                }
            }
            return boost
        }

        // 2. Intra-word continuation
        let prefixLower = ShadowKeyText.lower(ctx.currentPrefix)
        if prefixLower.contains("'") || prefixLower.contains("’") {
            return Self.turkishPhonotacticBoost(prefixLower: prefixLower, nextChar: ch)
        }

        let candidatePrefix = prefixLower + candidateLower
        let hasPersonal = hasPersonalPrefix(candidatePrefix)
        let ev = corpus.prefixEvidence(prefixLower: candidatePrefix)

        if let rank = ev.bestBucketRank {
            let base: Double
            if rank == 0 {
                base = 1.15
            } else if rank < 5 {
                base = 0.95
            } else if rank < 20 {
                base = 0.72
            } else if rank < 80 {
                base = 0.48
            } else if rank < 250 {
                base = 0.28
            } else {
                base = 0.14
            }
            let density = min(0.25, Double(ev.matchCount) * 0.035)
            return min(1.42, base + density + (hasPersonal ? 0.28 : 0.0))
        }

        if hasPersonal {
            return 0.75
        }
        if !Self.resolveSpokenOrDroppedVerb(candidatePrefix).isEmpty {
            return 0.55
        }
        // Long agglutinated Turkish stems (>5 chars) continue via vowel harmony & syllable phonotactics
        if prefixLower.count >= 6 {
            return Self.turkishPhonotacticBoost(prefixLower: prefixLower, nextChar: ch)
        }

        // Short prefix (2..6 chars) with ZERO matches in 277,000 Turkish words
        let phono = Self.turkishPhonotacticBoost(prefixLower: prefixLower, nextChar: ch)
        return -0.72 + min(0.0, phono * 0.32)
    }

    private static let trVowels: Set<Character> = ["a", "ı", "o", "u", "e", "i", "ö", "ü", "â", "î", "û"]
    private static let trFrontVowels: Set<Character> = ["e", "i", "ö", "ü"]
    private static let trValidClusters: Set<String> = [
        "rk", "rt", "rp", "rs", "rş", "rm", "rn", "rl", "rz", "rc", "rç", "rd", "rg",
        "nk", "nt", "nd", "ns", "nc", "nç", "nz", "nl", "nm",
        "st", "şt", "sk", "şk", "sp", "sl", "sm", "sn",
        "lm", "ln", "lt", "lk", "lp", "ls", "lş", "ld", "lc", "lç", "lg",
        "ft", "çt", "kt", "pt", "ht", "ks", "ps", "kl", "kr", "tr", "pr", "br", "gr", "dr", "fr"
    ]

    private static func turkishPhonotacticBoost(prefixLower: String, nextChar: Character) -> Double {
        if "qwx".contains(nextChar) { return -0.85 }
        let cleanLetters = prefixLower.filter { $0 != "'" && $0 != "’" }
        guard let prevLetter = cleanLetters.last else { return 0.0 }
        let lastVowel = cleanLetters.last { trVowels.contains($0) }
        let isFrontContext = lastVowel.map { trFrontVowels.contains($0) } ?? true

        // Immediately after apostrophe ("kader'" + 'd'/'e', "ankara'" + 'y'/'d'/'n')
        if let rawLast = prefixLower.last, (rawLast == "'" || rawLast == "’") {
            let stemEndsWithVowel = trVowels.contains(prevLetter)
            if stemEndsWithVowel {
                if "yndslm".contains(nextChar) { return 0.82 }
                if trVowels.contains(nextChar) || nextChar == "ğ" { return -0.70 }
                return -0.25
            } else {
                if "dtlçc".contains(nextChar) { return 0.80 }
                if trVowels.contains(nextChar) {
                    let nextIsFront = trFrontVowels.contains(nextChar)
                    return (nextIsFront == isFrontContext) ? 0.85 : -0.45
                }
                if nextChar == "ğ" { return -0.90 }
                return -0.35
            }
        }

        var trailingConsonants = 0
        for c in cleanLetters.reversed() {
            if trVowels.contains(c) { break }
            trailingConsonants += 1
        }

        if trVowels.contains(nextChar) {
            if trailingConsonants == 0 {
                return -0.55 // Vowel hiatus is rare in native Turkish suffixes
            }
            if prevLetter == "y" && nextChar == "o" {
                return 0.80 // "-yor" progressive tense exception
            }
            let nextIsFront = trFrontVowels.contains(nextChar)
            if nextIsFront != isFrontContext {
                return -0.50
            }
            let isRoundedContext = lastVowel.map { "ouöüû".contains($0) } ?? false
            if isRoundedContext && (nextChar == "ı" || nextChar == "i") {
                return -0.55 // Küçük ünlü uyumu: rounded stem takes u/ü, not ı/i ("geliyorum" vs *"geliyorım")
            }
            if !isRoundedContext && (nextChar == "u" || nextChar == "ü") {
                return -0.45
            }
            // Disfavor unrounded-stem followed by 'o'/'ö' in non-initial syllables
            if nextChar == "o" || nextChar == "ö" {
                return -0.45
            }
            return 0.88
        } else {
            // nextChar is a consonant
            if nextChar == "ğ" && trailingConsonants > 0 { return -0.95 }
            if trailingConsonants >= 2 { return -0.88 }
            if trailingConsonants == 1 {
                let pair = String(prevLetter) + String(nextChar)
                return trValidClusters.contains(pair) ? 0.25 : -0.68
            }
            return "nrmlkdystşz".contains(nextChar) ? 0.45 : 0.25
        }
    }

    // MARK: - Inline Turkish Arithmetic Calculator ("450+320=" -> "770", "1450*1,20=" -> "1.740")

    private static let mathFormatter: NumberFormatter = {
        let nf = NumberFormatter()
        nf.locale = ShadowKeyText.trLocale
        nf.numberStyle = .decimal
        nf.maximumFractionDigits = 4
        nf.minimumFractionDigits = 0
        nf.usesGroupingSeparator = true
        return nf
    }()

    public static func evaluateMathToken(_ rawToken: String) -> (formatted: String, hasTrailingEquals: Bool)? {
        guard rawToken.count >= 3, rawToken.count <= 40 else { return nil }
        let hasEquals = rawToken.hasSuffix("=")
        let body = hasEquals ? String(rawToken.dropLast()) : rawToken
        guard !body.isEmpty else { return nil }

        // Require digits and valid math characters only; without '=' require +, *, ×, or ÷ so dates (07/12/2026) and ranges (10-15) never misfire
        let validMathChars = Set("0123456789.,+-*×xX/÷()% ")
        if !body.allSatisfy({ validMathChars.contains($0) }) { return nil }
        let explicitOps: Set<Character> = hasEquals ? ["+", "-", "*", "×", "x", "X", "/", "÷"] : ["+", "*", "×", "÷"]
        guard body.contains(where: { explicitOps.contains($0) }) else { return nil }

        // Normalize operators and per-number Turkish/decimal separators ("1.000+2.000", "1.250,50", "1450*1.20", "0.125*8")
        var normalized = ""
        let chars = Array(body)
        var idx = 0
        while idx < chars.count {
            let ch = chars[idx]
            if ch.isNumber || ch == "." || ch == "," {
                let start = idx
                while idx < chars.count, (chars[idx].isNumber || chars[idx] == "." || chars[idx] == ",") {
                    idx += 1
                }
                normalized.append(normalizeMathNumberRun(String(chars[start..<idx])))
                continue
            }
            switch ch {
            case "×", "x", "X": normalized.append("*")
            case "÷": normalized.append("/")
            case " ": break
            default: normalized.append(ch)
            }
            idx += 1
        }

        guard var parser = MathParser(normalized),
              let result = parser.parseFull(),
              result.isFinite,
              abs(result) < 1e15 else { return nil }

        // Skip trivial single-number identity (e.g. "+50" without a binary operation)
        if Double(normalized) != nil { return nil }

        let cleanResult = abs(result) < 1e-10 ? 0.0 : result
        guard let formatted = mathFormatter.string(from: NSNumber(value: cleanResult)) else { return nil }
        return (formatted, hasEquals)
    }

    private static func normalizeMathNumberRun(_ raw: String) -> String {
        if raw.contains(",") {
            return raw.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
        }
        guard raw.contains(".") else { return raw }
        let parts = raw.split(separator: ".", omittingEmptySubsequences: false)
        if parts.count >= 2,
           (1...3).contains(parts[0].count),
           parts[0].first != "0",
           parts[0].allSatisfy(\.isNumber),
           parts.dropFirst().allSatisfy({ $0.count == 3 && $0.allSatisfy(\.isNumber) }) {
            return parts.joined()
        }
        return raw
    }

    private struct MathParser {
        let chars: [Character]
        var pos: Int = 0

        init?(_ input: String) {
            guard !input.isEmpty else { return nil }
            self.chars = Array(input)
        }

        mutating func parseFull() -> Double? {
            guard let val = parseAddSub(), pos == chars.count else { return nil }
            return val
        }

        private mutating func parseAddSub() -> Double? {
            guard var lhs = parseMulDiv() else { return nil }
            var hadBinaryOp = false
            while pos < chars.count, (chars[pos] == "+" || chars[pos] == "-") {
                let op = chars[pos]
                pos += 1
                let mark = pos
                guard var rhs = parseMulDiv() else { return nil }
                // Pocket-calculator percentage: "1000+20%" -> 1000 + (1000 * 0.20)
                if mark < pos, chars[pos - 1] == "%" {
                    rhs = lhs * rhs
                }
                lhs = (op == "+") ? (lhs + rhs) : (lhs - rhs)
                hadBinaryOp = true
            }
            _ = hadBinaryOp
            return lhs
        }

        private mutating func parseMulDiv() -> Double? {
            guard var lhs = parseUnary() else { return nil }
            while pos < chars.count, (chars[pos] == "*" || chars[pos] == "/") {
                let op = chars[pos]
                pos += 1
                guard let rhs = parseUnary() else { return nil }
                if op == "/" {
                    guard abs(rhs) > 1e-12 else { return nil }
                    lhs /= rhs
                } else {
                    lhs *= rhs
                }
            }
            return lhs
        }

        private mutating func parseUnary() -> Double? {
            if pos < chars.count {
                if chars[pos] == "+" { pos += 1; return parseUnary() }
                if chars[pos] == "-" { pos += 1; return parseUnary().map { -$0 } }
            }
            return parsePrimary()
        }

        private mutating func parsePrimary() -> Double? {
            guard pos < chars.count else { return nil }
            var val: Double?
            if chars[pos] == "(" {
                pos += 1
                val = parseAddSub()
                guard pos < chars.count, chars[pos] == ")" else { return nil }
                pos += 1
            } else {
                let start = pos
                var dotCount = 0
                while pos < chars.count, (chars[pos].isNumber || chars[pos] == ".") {
                    if chars[pos] == "." { dotCount += 1; if dotCount > 1 { return nil } }
                    pos += 1
                }
                guard pos > start else { return nil }
                val = Double(String(chars[start..<pos]))
            }
            if pos < chars.count, chars[pos] == "%" {
                pos += 1
                val = val.map { $0 / 100.0 }
            }
            return val
        }
    }

    // MARK: - Turkish Proper Noun & 81-Province Apostrophe Splitter ("istanbula" -> "İstanbul'a")

    private static let alwaysProperNouns: [String] = [
        // Unambiguous Turkish Provinces, Major Districts & Countries
        "Adana", "Adıyaman", "Afyonkarahisar", "Aksaray", "Amasya", "Ankara", "Antalya", "Ardahan", "Artvin",
        "Balıkesir", "Bartın", "Bayburt", "Bilecik", "Bingöl", "Bitlis", "Bolu", "Burdur", "Bursa",
        "Çanakkale", "Çankırı", "Çorum", "Diyarbakır", "Düzce", "Edirne", "Elazığ", "Erzincan", "Erzurum",
        "Eskişehir", "Gaziantep", "Giresun", "Gümüşhane", "Hakkari", "Hatay", "Iğdır", "Isparta", "İstanbul",
        "İzmir", "Kahramanmaraş", "Karabük", "Karaman", "Kars", "Kastamonu", "Kayseri", "Kırıkkale",
        "Kırklareli", "Kırşehir", "Kilis", "Kocaeli", "Konya", "Kütahya", "Malatya", "Manisa", "Mardin",
        "Mersin", "Muğla", "Nevşehir", "Niğde", "Osmaniye", "Rize", "Sakarya", "Samsun", "Siirt", "Sinop",
        "Sivas", "Şanlıurfa", "Şırnak", "Tekirdağ", "Tokat", "Trabzon", "Tunceli", "Yalova", "Yozgat", "Zonguldak",
        "Kadıköy", "Beşiktaş", "Üsküdar", "Bakırköy", "Şişli", "Beyoğlu", "Ataşehir", "Ümraniye", "Pendik",
        "Maltepe", "Kartal", "Sarıyer", "Çankaya", "Keçiören", "Karşıyaka", "Bornova", "Çeşme", "Bodrum",
        "Marmaris", "Fethiye", "Alanya", "Gebze", "İzmit", "Çorlu", "İskenderun", "Bandırma", "Kuşadası",
        "Türkiye", "Almanya", "İngiltere", "Fransa", "İtalya", "İspanya", "Hollanda", "Belçika", "İsviçre",
        "Avusturya", "Yunanistan", "Rusya", "Ukrayna", "Amerika", "Kanada", "Japonya", "Azerbaycan", "Kıbrıs", "Avrupa",
        // Unambiguous Turkish First Names
        "Ahmet", "Mehmet", "Mustafa", "İbrahim", "İsmail", "Hüseyin", "Hasan", "Süleyman", "Abdullah",
        "Mahmut", "Recep", "Salih", "Fatih", "Emre", "Burak", "Serkan", "Gökhan", "Hakan", "Oğuz", "Tolga",
        "Kerem", "Furkan", "Bekir", "Caner", "Volkan", "Erkan", "Şahin", "Murat", "Ömer", "Yusuf", "Osman",
        "Halil", "Ramazan", "Enes", "Yasin", "Sinan", "Uğur", "Onur", "Kaan", "Arda", "Mert",
        "Ayşe", "Fatma", "Emine", "Hatice", "Zeynep", "Merve", "Zehra", "Meryem", "Zeliha", "Büşra",
        "Kübra", "Betül", "Yasemin", "Ebru", "Ceren", "Selin", "Ecem", "Gizem", "Gamze", "Tuğba",
        "Dilara", "Melike", "Şeyma", "Rabia", "Beyza", "Aleyna", "Esra", "Sibel", "Seda", "Defne"
    ]

    // Homograph cities/names that only split with apostrophe when user started with an uppercase letter ("Ordudan" -> "Ordu'dan", while "ordudan" stays common noun)
    private static let capitalOnlyProperNouns: [String] = [
        "Ordu", "Ağrı", "Aydın", "Denizli", "Uşak", "Batman", "Van", "Muş",
        "Deniz", "Barış", "Umut", "Özlem", "Sevgi", "Pınar", "Gül", "Sultan", "Ali", "Cem", "Eylül", "Hilal"
    ]

    private static let alwaysProperByFolded: [String: String] = {
        var map: [String: String] = [:]
        map.reserveCapacity(alwaysProperNouns.count)
        for p in alwaysProperNouns {
            map[foldASCII(p)] = p
        }
        return map
    }()

    private static let capitalOnlyProperByFolded: [String: String] = {
        var map: [String: String] = [:]
        map.reserveCapacity(capitalOnlyProperNouns.count)
        for p in capitalOnlyProperNouns {
            map[foldASCII(p)] = p
        }
        return map
    }()

    private func resolveProperNounApostrophe(rawPrefix: String, prefixLower: String, foldedPrefix: String) -> String? {
        guard rawPrefix.count >= 4, !rawPrefix.contains("'"), !rawPrefix.contains("’") else { return nil }
        let startedUppercase = rawPrefix.first.map {
            let s = String($0)
            return s == ShadowKeyText.upper(s) && s != ShadowKeyText.lower(s)
        } ?? false

        // Try longest stem first (suffixes are 1..5 folded ASCII chars, e.g. "a", "da", "dan", "nin", "deki", "ndan")
        let minStemLen = 3
        let maxSuffixLen = min(5, foldedPrefix.count - minStemLen)
        guard maxSuffixLen >= 1 else { return nil }

        for sufLen in 1...maxSuffixLen {
            let stemFolded = String(foldedPrefix.dropLast(sufLen))
            let sufFolded = String(foldedPrefix.suffix(sufLen))

            var canonicalStem: String? = Self.alwaysProperByFolded[stemFolded]
            if canonicalStem == nil, startedUppercase {
                canonicalStem = Self.capitalOnlyProperByFolded[stemFolded]
            }
            if canonicalStem == nil, startedUppercase {
                if let contact = contactWords.first(where: { Self.foldASCII($0.output) == stemFolded && !$0.output.contains(" ") }) {
                    canonicalStem = ShadowKeyText.titleCase(contact.output)
                }
            }
            guard let proper = canonicalStem else { continue }

            // Avoid splitting everyday lowercase common words that happen to exist in top corpus unless capitalized ("fatihin" -> "Fatih'in" OK, "merak" no match)
            if !startedUppercase, sufLen <= 2, corpus.containsExact(prefixLower) {
                // Allow unambiguous cities/countries even if corpus happens to contain the un-apostrophized form
                let topPlaces: Set<String> = ["istanbul", "ankara", "izmir", "antalya", "bursa", "kocaeli", "turkiye", "almanya"]
                if !topPlaces.contains(stemFolded) { continue }
            }

            if let validSuffix = Self.inflectProperNounSuffix(for: proper, foldedSuffix: sufFolded) {
                return "\(proper)'\(validSuffix)"
            }
        }
        return nil
    }

    private static func inflectProperNounSuffix(for proper: String, foldedSuffix: String) -> String? {
        let low = ShadowKeyText.lower(proper)
        guard let lastChar = low.last,
              let lastVowel = low.last(where: { trVowels.contains($0) }) else { return nil }

        let endsWithVowel = trVowels.contains(lastChar)
        let isFront = trFrontVowels.contains(lastVowel)
        let twoWayA = isFront ? "e" : "a"
        let fourWayI: String = {
            switch lastVowel {
            case "a", "ı": return "ı"
            case "e", "i": return "i"
            case "o", "u": return "u"
            case "ö", "ü": return "ü"
            default: return "i"
            }
        }()
        let voiceless = Set("fstkçşhp").contains(lastChar)
        let locCons = voiceless ? "t" : "d"

        // Exact valid Turkish proper-noun inflectional suffixes mapped from folded input
        var candidates: [String] = []
        if endsWithVowel {
            candidates = [
                "y\(twoWayA)",                     // Ankara'ya, Türkiye'ye
                "y\(fourWayI)",                    // Ankara'yı, Türkiye'yi
                "n\(fourWayI)n",                   // Ankara'nın, Türkiye'nin
                "yl\(twoWayA)",                    // Ankara'yla, Ayşe'yle
                "\(locCons)\(twoWayA)",            // Ankara'da, Türkiye'de
                "\(locCons)\(twoWayA)n",           // Ankara'dan, Türkiye'den
                "\(locCons)\(twoWayA)ki"           // Ankara'daki, Türkiye'deki
            ]
        } else {
            candidates = [
                twoWayA,                           // İstanbul'a, İzmir'e
                fourWayI,                          // İstanbul'u, Ahmet'i
                "\(fourWayI)n",                    // İstanbul'un, Şahin'in
                "l\(twoWayA)",                     // Ahmet'le, Murat'la
                "\(locCons)\(twoWayA)",            // İstanbul'da, Beşiktaş'ta, Ahmet'te
                "\(locCons)\(twoWayA)n",           // İstanbul'dan, Beşiktaş'tan, Ahmet'ten
                "\(locCons)\(twoWayA)ki",          // İstanbul'daki, Beşiktaş'taki
                "n\(locCons)\(twoWayA)",           // (possessive compound fallback skipped unless exact)
            ]
            candidates.removeLast()
        }

        // Direct match (including automatic assimilation fix: e.g. "besiktasda" -> folded "da" corrected to "ta" -> "Beşiktaş'ta"!)
        for c in candidates {
            let cf = foldASCII(c)
            if cf == foldedSuffix { return c }
            // Auto-fix voiced/voiceless assimilation typo ("ahmetden" -> "Ahmet'ten", "besiktasda" -> "Beşiktaş'ta")
            if voiceless {
                if foldedSuffix == "d\(twoWayA)" && c == "t\(twoWayA)" { return c }
                if foldedSuffix == "d\(twoWayA)n" && c == "t\(twoWayA)n" { return c }
                if foldedSuffix == "d\(twoWayA)ki" && c == "t\(twoWayA)ki" { return c }
            }
        }
        return nil
    }

    // MARK: - Contextual Turkish Emoji Suggestions

    private static let wordEmojis: [String: String] = [
        "kalp": "❤️", "aşk": "❤️", "aşkım": "❤️", "sevgilim": "❤️", "öpücük": "😘", "öptüm": "😘",
        "gül": "🌹", "çiçek": "🌸", "alkış": "👏", "bravo": "👏", "helal": "👏",
        "tebrikler": "🎉", "tebrik": "🎉", "kutlama": "🎉", "parti": "🥳",
        "kutlu": "🎂", "pasta": "🎂", "hediye": "🎁",
        "ateş": "🔥", "harika": "✨", "mükemmel": "✨", "süper": "🔥", "yıldız": "⭐️",
        "kahve": "☕", "çay": "🫖", "yemek": "🍽️", "afiyet": "😋", "pizza": "🍕",
        "güneş": "☀️", "günaydın": "☀️", "geceler": "🌙", "yağmur": "🌧️", "kar": "❄️",
        "uçak": "✈️", "tatil": "🏖️", "deniz": "🌊", "araba": "🚗", "ev": "🏠",
        "para": "💸", "maaş": "💸", "nazar": "🧿", "maşallah": "🧿",
        "dua": "🙏", "inşallah": "🙏", "amin": "🙏", "lütfen": "🙏", "teşekkürler": "🙏",
        "uyku": "😴", "uykum": "😴", "komik": "😂", "haha": "😂", "kahkaha": "🤣",
        "üzgün": "😔", "üzüldüm": "😔", "ağla": "😢", "kızgın": "😡", "şaşkın": "😮",
        "tamam": "👍", "onay": "✅", "tamamdır": "👍", "dikkat": "⚠️",
        "konum": "📍", "telefon": "📱", "mesaj": "💬", "müzik": "🎵", "şarkı": "🎶",
        "futbol": "⚽", "maç": "⚽", "aslan": "🦁", "kedi": "🐱", "köpek": "🐶",
        "bayrak": "🇹🇷", "türkiye": "🇹🇷", "göz": "👀", "güç": "💪"
    ]

    public static func lookupEmoji(for word: String) -> String? {
        let low = ShadowKeyText.lower(word.trimmingCharacters(in: .whitespacesAndNewlines))
        guard low.count >= 2 else { return nil }
        if let exact = wordEmojis[low] { return exact }
        return nil
    }

    // MARK: - Live Date & Time Built-In Macros (/saat, /tarih, /bugün, /şimdi)

    private static let timeMacroFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = ShadowKeyText.trLocale
        df.dateFormat = "HH:mm"
        return df
    }()

    private static let shortDateMacroFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = ShadowKeyText.trLocale
        df.dateFormat = "dd.MM.yyyy"
        return df
    }()

    private static let longDateMacroFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = ShadowKeyText.trLocale
        df.dateFormat = "d MMMM yyyy EEEE"
        return df
    }()

    public static func builtInDynamicMacros(now: Date = Date()) -> [(trigger: String, altTrigger: String, expansion: String)] {
        let timeStr = timeMacroFormatter.string(from: now)
        let dateStr = shortDateMacroFormatter.string(from: now)
        let fullStr = longDateMacroFormatter.string(from: now)
        return [
            ("/saat", "/saat", timeStr),
            ("/tarih", "/tarih", dateStr),
            ("/bugün", "/bugun", fullStr),
            ("/şimdi", "/simdi", "\(dateStr) \(timeStr)")
        ]
    }

    // MARK: - TDK Common Turkish Misspellings & Joined-Word Fixer

    private static let commonMisspellings: [String: String] = [
        // Ayrı yazılması gereken birleşik hatalar
        "birşey": "bir şey", "birşeyler": "bir şeyler", "birşeyi": "bir şeyi", "birşeyin": "bir şeyin",
        "herşey": "her şey", "herşeyi": "her şeyi", "herşeyin": "her şeyin", "herşeyden": "her şeyden",
        "hiçbirşey": "hiçbir şey", "pekçok": "pek çok", "hergün": "her gün", "heran": "her an",
        "ardarda": "art arda", "artarda": "art arda", "yanyana": "yan yana", "üstüste": "üst üste",
        "başbaşa": "baş başa", "gözgöze": "göz göze", "elele": "el ele", "içiçe": "iç içe",
        "farketmez": "fark etmez", "farketti": "fark etti", "farkettim": "fark ettim",
        "terketti": "terk etti", "arzetmek": "arz etmek", "arzederim": "arz ederim",
        "sağol": "sağ ol", "sağolun": "sağ olun", "hoşgeldin": "hoş geldin", "hoşgeldiniz": "hoş geldiniz",
        "hoşbulduk": "hoş bulduk", "hoşçakal": "hoşça kal", "tabiki": "tabii ki", "tabikide": "tabii ki de",
        "haftasonu": "hafta sonu", "haftaiçi": "hafta içi", "yurtdışı": "yurt dışı", "yurtdışında": "yurt dışında",
        "yurtiçi": "yurt içi", "önyargı": "ön yargı", "özgüven": "öz güven", "işbirliği": "iş birliği",
        // Klasik TDK imla yanlışları
        "yalnış": "yanlış", "yalnis": "yanlış", "yalnışlık": "yanlışlık", "yalnışlıkla": "yanlışlıkla",
        "yanlız": "yalnız", "yanliz": "yalnız", "yanlızca": "yalnızca", "yanlızlık": "yalnızlık",
        "herkez": "herkes", "herkeze": "herkese", "herkezin": "herkesin", "herkezden": "herkesten",
        "orjinal": "orijinal", "orjinali": "orijinali",
        "şarz": "şarj", "sarz": "şarj", "şarzı": "şarjı",
        "malesef": "maalesef",
        "antreman": "antrenman", "antremanı": "antrenmanı",
        "kiprik": "kirpik",
        "süpriz": "sürpriz", "supriz": "sürpriz",
        "espiri": "espri",
        "proğram": "program", "proğramı": "programı",
        "parelel": "paralel",
        "mataryel": "materyal",
        "poaça": "poğaça",
        "klüp": "kulüp", "klübe": "kulübe",
        "traş": "tıraş", "klavuz": "kılavuz",
        "entellektüel": "entelektüel", "profösyonel": "profesyonel",
        "döküman": "doküman", "inkilap": "inkılap",
        "mütevazi": "mütevazı", "muhattap": "muhatap", "muaffak": "muvaffak",
        "tesbit": "tespit", "isbat": "ispat", "idda": "iddia",
        "inşaallah": "inşallah", "maaşallah": "maşallah", "heralde": "herhalde",
        "acaip": "acayip", "makina": "makine", "meyva": "meyve",
        "sarmısak": "sarımsak", "ünvan": "unvan", "usül": "usul"
    ]
}
