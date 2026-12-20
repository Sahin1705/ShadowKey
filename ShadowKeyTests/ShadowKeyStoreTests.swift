import XCTest
@testable import ShadowKey

final class ShadowKeyStoreTests: XCTestCase {
    func testTurkishLocaleCasingAndAutoCap() {
        XCTAssertEqual(ShadowKeyText.upper("i"), "İ")
        XCTAssertEqual(ShadowKeyText.upper("ı"), "I")
        XCTAssertEqual(ShadowKeyText.upper("şğüöç"), "ŞĞÜÖÇ")
        XCTAssertEqual(ShadowKeyText.lower("İIŞĞÜÖÇ"), "iışğüöç")

        XCTAssertTrue(ShadowKeyText.shouldAutoCapitalize(before: nil))
        XCTAssertTrue(ShadowKeyText.shouldAutoCapitalize(before: ""))
        XCTAssertFalse(ShadowKeyText.shouldAutoCapitalize(before: "sahin@gmail."))
        XCTAssertFalse(ShadowKeyText.shouldAutoCapitalize(before: "Kader'"))
        XCTAssertTrue(ShadowKeyText.shouldAutoCapitalize(before: "\""))
        XCTAssertTrue(ShadowKeyText.shouldAutoCapitalize(before: "Tamam. \""))
        XCTAssertFalse(ShadowKeyText.shouldAutoCapitalize(before: "Merhaba."))
        XCTAssertTrue(ShadowKeyText.shouldAutoCapitalize(before: "Merhaba. "))
        XCTAssertFalse(ShadowKeyText.shouldAutoCapitalize(before: "Nasılsın?"))
        XCTAssertTrue(ShadowKeyText.shouldAutoCapitalize(before: "Nasılsın? "))
        XCTAssertTrue(ShadowKeyText.shouldAutoCapitalize(before: "Harika! "))
        XCTAssertTrue(ShadowKeyText.shouldAutoCapitalize(before: "Satır sonu\n"))
        XCTAssertFalse(ShadowKeyText.shouldAutoCapitalize(before: "Merhaba "))
        XCTAssertFalse(ShadowKeyText.shouldAutoCapitalize(before: "Merhaba, "))
        XCTAssertFalse(ShadowKeyText.shouldAutoCapitalize(before: "Saat:"))

        // Symbol hints default off while long-press punctuation stays on
        let defaultSettings = ShadowKeySettings()
        XCTAssertTrue(defaultSettings.longPressSymbols)
        XCTAssertFalse(defaultSettings.showSymbolHints)
        XCTAssertTrue(defaultSettings.showSpacebarLabel)
        XCTAssertEqual(defaultSettings.heightOffset, 0)

        let legacyJSON = Data("{\"theme\":\"pureOLED\",\"heightPreset\":\"standard\"}".utf8)
        let decodedLegacy = try? JSONDecoder().decode(ShadowKeySettings.self, from: legacyJSON)
        XCTAssertEqual(decodedLegacy?.theme, .pureOLED)
        XCTAssertEqual(decodedLegacy?.heightOffset, 0)
        XCTAssertEqual(decodedLegacy?.showSpacebarLabel, true)

        let retiredThemeJSON = Data("{\"theme\":\"iosDark\"}".utf8)
        let migratedTheme = try? JSONDecoder().decode(ShadowKeySettings.self, from: retiredThemeJSON)
        XCTAssertEqual(migratedTheme?.theme, .iosAuto)

        // 1 space + punctuation -> snaps onto end of word ("gidelim mi? ")
        let snapQ = ShadowKeyText.smartInsert("?", before: "yemeğe gidelim mi ")
        XCTAssertEqual(snapQ.deleteCount, 1)
        XCTAssertEqual(snapQ.insertText, "? ")
        XCTAssertEqual(snapQ.simulatedBefore, "yemeğe gidelim mi? ")
        XCTAssertTrue(ShadowKeyText.shouldAutoCapitalize(before: snapQ.simulatedBefore))

        // 2 spaces + punctuation -> keeps 1 space without snapping onto word ("kelime .")
        let twoSpaceDot = ShadowKeyText.smartInsert(".", before: "kelime  ")
        XCTAssertEqual(twoSpaceDot.deleteCount, 1)
        XCTAssertEqual(twoSpaceDot.insertText, ".")
        XCTAssertEqual(twoSpaceDot.simulatedBefore, "kelime .")
        XCTAssertFalse(ShadowKeyText.shouldAutoCapitalize(before: twoSpaceDot.simulatedBefore))

        // Fast 2x space (afterDoubleSpacePeriod) + punctuation -> keeps 1 space ("kelime ?")
        let fastTwoSpaceQ = ShadowKeyText.smartInsert("?", before: "kelime. ", afterDoubleSpacePeriod: true)
        XCTAssertEqual(fastTwoSpaceQ.deleteCount, 2)
        XCTAssertEqual(fastTwoSpaceQ.insertText, " ?")
        XCTAssertEqual(fastTwoSpaceQ.simulatedBefore, "kelime ?")

        let snapComma = ShadowKeyText.smartInsert(",", before: "Selam ")
        XCTAssertEqual(snapComma.deleteCount, 1)
        XCTAssertEqual(snapComma.simulatedBefore, "Selam, ")
        XCTAssertFalse(ShadowKeyText.shouldAutoCapitalize(before: snapComma.simulatedBefore))

        // No space + dot (e.g. email/domain "gmail.com") -> does NOT capitalize!
        let noSpaceDot = ShadowKeyText.smartInsert(".", before: "sahin@gmail")
        XCTAssertEqual(noSpaceDot.deleteCount, 0)
        XCTAssertEqual(noSpaceDot.simulatedBefore, "sahin@gmail.")
        XCTAssertFalse(ShadowKeyText.shouldAutoCapitalize(before: noSpaceDot.simulatedBefore))

        let openParen = ShadowKeyText.smartInsert("(", before: "Merhaba ")
        XCTAssertEqual(openParen.deleteCount, 0)
        XCTAssertEqual(openParen.simulatedBefore, "Merhaba (")

        // Quick punctuation ("123" hold-slide / hold-tap / letter long-press) auto-appends trailing space
        let quickComma = ShadowKeyText.smartInsert(",", before: "Merhaba", quickPunctuation: true)
        XCTAssertEqual(quickComma.deleteCount, 0)
        XCTAssertEqual(quickComma.insertText, ", ")
        XCTAssertEqual(quickComma.simulatedBefore, "Merhaba, ")
        XCTAssertFalse(ShadowKeyText.shouldAutoCapitalize(before: quickComma.simulatedBefore))

        let quickDot = ShadowKeyText.smartInsert(".", before: "Tamam", quickPunctuation: true)
        XCTAssertEqual(quickDot.insertText, ". ")
        XCTAssertEqual(quickDot.simulatedBefore, "Tamam. ")
        XCTAssertTrue(ShadowKeyText.shouldAutoCapitalize(before: quickDot.simulatedBefore))

        let quickQ = ShadowKeyText.smartInsert("?", before: "Nasılsın", quickPunctuation: true)
        XCTAssertEqual(quickQ.simulatedBefore, "Nasılsın? ")
        let quickQBang = ShadowKeyText.smartInsert("!", before: quickQ.simulatedBefore, quickPunctuation: true)
        XCTAssertEqual(quickQBang.deleteCount, 1)
        XCTAssertEqual(quickQBang.simulatedBefore, "Nasılsın?! ")

        let quickCurrencyComma = ShadowKeyText.smartInsert(",", before: "500₺", quickPunctuation: true)
        XCTAssertEqual(quickCurrencyComma.simulatedBefore, "500₺, ")

        // Numeric safety: "14,50", "1.000", "14:30" stay glued, while "Saat 5? " gets a space
        XCTAssertEqual(ShadowKeyText.smartInsert(",", before: "14", quickPunctuation: true).simulatedBefore, "14,")
        XCTAssertEqual(ShadowKeyText.smartInsert(".", before: "1", quickPunctuation: true).simulatedBefore, "1.")
        XCTAssertEqual(ShadowKeyText.smartInsert(":", before: "14", quickPunctuation: true).simulatedBefore, "14:")
        XCTAssertEqual(ShadowKeyText.smartInsert("?", before: "Saat 5", quickPunctuation: true).simulatedBefore, "Saat 5? ")

        // Email / URL safety during quick punctuation
        XCTAssertEqual(ShadowKeyText.smartInsert(".", before: "sahin@gmail", quickPunctuation: true).simulatedBefore, "sahin@gmail.")
        XCTAssertEqual(ShadowKeyText.smartInsert(".", before: "https://apple", quickPunctuation: true).simulatedBefore, "https://apple.")
        XCTAssertEqual(ShadowKeyText.smartInsert(",", before: "sahin@gmail.com", quickPunctuation: true).simulatedBefore, "sahin@gmail.com, ")
    }

    func testClipboardPinRetentionDeduplicationAndBadge() {
        let suiteName = "test.shadowkey.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = ShadowKeyStore(defaults: defaults)
        var customSettings = ShadowKeySettings()
        customSettings.maxHistoryCount = 10
        store.saveSettings(customSettings)

        // Add pinned IBAN
        store.upsertSnippet(title: nil, text: "TR33 0006 1005 1978 6457 8413 26", isPinned: true)
        XCTAssertEqual(store.loadClips().first?.badgeLabel, "IBAN")

        // ChangeCount deduplication guard
        XCTAssertTrue(store.captureClipboardString("kopya-1", changeCount: 101))
        XCTAssertFalse(store.captureClipboardString("kopya-1-tekrar", changeCount: 101))

        // Overflow unpinned history beyond 10 items; pinned IBAN must survive
        for idx in 2...15 {
            store.captureClipboardString("kopya-\(idx)", changeCount: 100 + idx)
        }

        let afterOverflow = store.loadClips()
        XCTAssertEqual(afterOverflow.filter(\.isPinned).count, 1)
        XCTAssertEqual(afterOverflow.filter { !$0.isPinned }.count, 10)

        // Clearing unpinned preserves pinned IBAN
        store.clearUnpinned()
        let afterClear = store.loadClips()
        XCTAssertEqual(afterClear.count, 1)
        XCTAssertTrue(afterClear[0].isPinned)

        // Oversized string is capped to protect extension memory ceiling
        let huge = String(repeating: "A", count: 9_500)
        store.captureClipboardString(huge, changeCount: 999)
        let savedHuge = store.loadClips().first(where: { !$0.isPinned })
        XCTAssertEqual(savedHuge?.text.count, ShadowKeyStore.maxItemCharacters)
    }

    func testTurkishPredictorCompletionsBigramsAndPersonalLearning() {
        let suiteName = "test.predictor.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = ShadowKeyStore(defaults: defaults)
        let predictor = TurkishPredictor(store: store)

        // Empty context defaults to "Ben | Tamam | Sen"
        let emptySlots = predictor.predict(beforeInput: "")
        XCTAssertEqual(emptySlots.map(\.display), ["Ben", "Tamam", "Sen"])

        // Prefix completion ("geliy" -> primary "geliyorum")
        let prefixSlots = predictor.predict(beforeInput: "geliy")
        XCTAssertTrue(prefixSlots[0].isLiteralKeep)
        XCTAssertEqual(prefixSlots[1].display, "geliyorum")
        XCTAssertEqual(prefixSlots[1].replaceCount, 5)

        // Core bigram next-word ("Kolay " -> primary "gelsin")
        let nextSlots = predictor.predict(beforeInput: "Kolay ")
        XCTAssertEqual(nextSlots[1].display, "gelsin")

        // Personal bigram learning ("selam" -> "cano") + numeric OTP exclusion
        predictor.recordWord("cano", previousWord: "selam", boost: 3)
        predictor.recordWord("482910", previousWord: "kod", boost: 5)
        predictor.flushIfNeeded(force: true)

        let reloaded = TurkishPredictor(store: store)
        let learnedNext = reloaded.predict(beforeInput: "selam ")
        XCTAssertEqual(learnedNext[1].display, "cano")
        let otpCheck = reloaded.predict(beforeInput: "kod ")
        XCTAssertFalse(otpCheck.map(\.display).contains("482910"))

        // Dynamic Hitbox language boost checks ("akş" -> 'a' >> 's', "geliyor" -> 'u' >> 'ı', "Kader'd" -> 'e' >> 'r')
        XCTAssertGreaterThan(
            reloaded.nextLetterLogBoost(beforeInput: "akş", candidateLower: "a"),
            reloaded.nextLetterLogBoost(beforeInput: "akş", candidateLower: "s") + 1.4
        )
        XCTAssertGreaterThan(
            reloaded.nextLetterLogBoost(beforeInput: "geliyor", candidateLower: "u"),
            reloaded.nextLetterLogBoost(beforeInput: "geliyor", candidateLower: "ı") + 1.4
        )
        XCTAssertGreaterThan(
            reloaded.nextLetterLogBoost(beforeInput: "Kader'd", candidateLower: "e"),
            reloaded.nextLetterLogBoost(beforeInput: "Kader'd", candidateLower: "r") + 1.2
        )
        XCTAssertLessThan(reloaded.nextLetterLogBoost(beforeInput: "", candidateLower: "ğ"), -0.9)
    }

    func testSmartOTPIBANMacrosAndTurkishCaseCycle() {
        let suiteName = "test.power.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        // 1. Compact IBAN extraction from labeled/spaced string
        let ibanMsg = "Ziraat Hesabım: TR33 0006 1005 1978 6457 8413 26"
        XCTAssertEqual(ShadowKeyText.extractCompactIBAN(from: ibanMsg), "TR330006100519786457841326")
        XCTAssertNil(ShadowKeyText.extractOTPCode(from: ibanMsg))

        // 2. Smart OTP extraction from SMS text + single-use consumption
        let sms = "2026 yılı giriş doğrulama kodunuz: 482910. Kimseyle paylaşmayın."
        XCTAssertEqual(ShadowKeyText.extractOTPCode(from: sms), "482910")

        let store = ShadowKeyStore(defaults: defaults)
        store.captureClipboardString(sms, changeCount: 501)
        XCTAssertEqual(store.activeFreshOTP(), "482910")

        let pred = TurkishPredictor(store: store)
        let otpSlots = pred.predict(beforeInput: "")
        XCTAssertEqual(otpSlots[1].display, "🔑 482910")
        XCTAssertEqual(otpSlots[1].insertion, "482910")
        store.markOTPConsumed("482910")
        XCTAssertNil(store.activeFreshOTP())

        // 3. Text Shortcut Macro preview, auto-expansion & dynamic {pano} template
        store.captureClipboardString("KP-9948210", changeCount: 502)
        store.upsertShortcut(trigger: "@@", expansion: "sahin@ornek.com")
        store.upsertShortcut(trigger: "/iban", expansion: "TR330006100519786457841326")
        store.upsertShortcut(trigger: "/kargo", expansion: "Takip no: {pano} ({saat})")
        XCTAssertEqual(pred.exactMacroExpansion(beforeInput: "Mail: @@")?.expansion, "sahin@ornek.com")
        XCTAssertTrue(pred.predict(beforeInput: "/ib")[1].insertion.hasPrefix("TR330006"))
        let kargoExpanded = pred.exactMacroExpansion(beforeInput: "/kargo")?.expansion ?? ""
        XCTAssertTrue(kargoExpanded.hasPrefix("Takip no: KP-9948210 ("))
        XCTAssertTrue(pred.predict(beforeInput: "/kar")[1].insertion.hasPrefix("Takip no: KP-9948210 ("))

        // 4. Turkish Case Cycling (küçük -> Baş Harf -> BÜYÜK -> küçük)
        let c1 = ShadowKeyText.cycleCase("istanbul üniversitesi")
        XCTAssertEqual(c1, "İstanbul Üniversitesi")
        let c2 = ShadowKeyText.cycleCase(c1)
        XCTAssertEqual(c2, "İSTANBUL ÜNİVERSİTESİ")
        let c3 = ShadowKeyText.cycleCase(c2)
        XCTAssertEqual(c3, "istanbul üniversitesi")
    }

    func testHeavyStressRegressionCalculatorSaturationAndGuards() {
        // 1. Turkish thousands dot vs decimal dot calculator regressions
        XCTAssertEqual(TurkishPredictor.evaluateMathToken("1.000+2.000=")?.formatted, "3.000")
        XCTAssertEqual(TurkishPredictor.evaluateMathToken("15.000+25.000=")?.formatted, "40.000")
        XCTAssertEqual(TurkishPredictor.evaluateMathToken("1.250.000/2=")?.formatted, "625.000")
        XCTAssertEqual(TurkishPredictor.evaluateMathToken("1.250,50+749,50=")?.formatted, "2.000")
        XCTAssertEqual(TurkishPredictor.evaluateMathToken("1450*1.20=")?.formatted, "1.740")
        XCTAssertEqual(TurkishPredictor.evaluateMathToken("0.125*8=")?.formatted, "1")

        // 2. Strict learnable word filter (blocks punctuation, emoji, dangling apostrophe, recovery chip)
        XCTAssertTrue(TurkishPredictor.isValidLearnableWord("İstanbul'a"))
        XCTAssertFalse(TurkishPredictor.isValidLearnableWord("nasılsın?"))
        XCTAssertFalse(TurkishPredictor.isValidLearnableWord("kalp❤️"))
        XCTAssertFalse(TurkishPredictor.isValidLearnableWord("↺ Geri Getir"))
        XCTAssertFalse(TurkishPredictor.isValidLearnableWord("Kader'"))

        // 3. 15,000-word personal saturation + stamp-cached warm reload speed
        let suiteName = "test.saturation.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = ShadowKeyStore(defaults: defaults)
        var seeded = LearnedMemory()
        let alphabet = Array("abcçdefgğhıijklmnoöprsştuüvyz")
        outer: for c0 in alphabet {
            for c1 in alphabet {
                for c2 in alphabet {
                    seeded.unigrams["\(c0)\(c1)\(c2)kelime"] = 2
                    if seeded.unigrams.count >= 14_500 { break outer }
                }
            }
        }
        let encodedSeed = try! JSONEncoder().encode(seeded)
        store.saveLearnedData(encodedSeed)
        XCTAssertGreaterThan(store.currentLearnedStamp(), 0)

        let reloaded = TurkishPredictor(store: store)
        reloaded.recordWord("selözelkelime", previousWord: "merhaba", boost: 4)
        reloaded.flushIfNeeded(force: true)
        XCTAssertEqual(reloaded.personalUnigramsSnapshot.count, 14_501)
        XCTAssertEqual(reloaded.predict(beforeInput: "selöze")[1].display, "selözelkelime")

        let emptyPredictor = TurkishPredictor(store: ShadowKeyStore(defaults: UserDefaults(suiteName: "test.empty.\(UUID().uuidString)")!))
        let probeLetters = ["a", "e", "i", "m", "n"]
        let b0 = CFAbsoluteTimeGetCurrent()
        for _ in 0..<200 {
            for ch in probeLetters {
                _ = emptyPredictor.nextLetterLogBoost(beforeInput: "sel", candidateLower: ch)
            }
        }
        let baselinePerTapMs = ((CFAbsoluteTimeGetCurrent() - b0) * 1000.0) / 200.0

        let t0 = CFAbsoluteTimeGetCurrent()
        for _ in 0..<200 {
            for ch in probeLetters {
                _ = reloaded.nextLetterLogBoost(beforeInput: "sel", candidateLower: ch)
            }
        }
        let perTapMs = ((CFAbsoluteTimeGetCurrent() - t0) * 1000.0) / 200.0
        XCTAssertLessThan(perTapMs - baselinePerTapMs, 0.35, "15k personal bucket index must add near-zero overhead over 0-word baseline")
        XCTAssertLessThan(perTapMs, 2.50)

        let r0 = CFAbsoluteTimeGetCurrent()
        for _ in 0..<200 {
            reloaded.reloadMemory()
        }
        let warmReloadTotalMs = (CFAbsoluteTimeGetCurrent() - r0) * 1000.0
        XCTAssertLessThan(warmReloadTotalMs, 30.0, "200 warm reloadMemory() calls must skip JSON decode via stamp")

        store.resetLearnedWords()
        reloaded.reloadMemory()
        XCTAssertEqual(reloaded.personalUnigramsSnapshot.count, 0)
    }

    func testMod97IBANValidationLearnedWordsManagerAndStableSoundGain() {
        let suiteName = "test.goldv27.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = ShadowKeyStore(defaults: defaults)

        // 1. Constant-Loudness Key Click Gain Invariant (never spikes at 50%..100% media/alert volume)
        let target = StableKeySoundEngine.standardTargetGain
        for highOut: Float in [0.34, 0.50, 0.75, 1.00] {
            let playerVol = StableKeySoundEngine.normalizedPlayerVolume(forOutputVolume: highOut, targetGain: target)
            XCTAssertEqual(highOut * playerVol, target, accuracy: 0.0005, "Effective speaker loudness must stay strictly constant at \(highOut)")
        }
        // Quiet night volume (< target) must NOT be boosted above user's low volume, and 0.0 stays muted
        let nightVol = StableKeySoundEngine.normalizedPlayerVolume(forOutputVolume: 0.12, targetGain: target)
        XCTAssertEqual(nightVol, 1.0, accuracy: 0.0005)
        XCTAssertEqual(0.12 * nightVol, 0.12, accuracy: 0.0005)
        XCTAssertEqual(StableKeySoundEngine.normalizedPlayerVolume(forOutputVolume: 0.0, targetGain: target), 0.0)

        // 2. ISO 13616 MOD-97 Turkish IBAN Checksum & Truncated Length Warning
        let validClip = ClipItem(text: "Ziraat IBAN: TR33 0006 1005 1978 6457 8413 26")
        XCTAssertTrue(ShadowKeyText.validateIBANMod97("TR330006100519786457841326"))
        XCTAssertEqual(validClip.ibanCheck, .valid(compact: "TR330006100519786457841326"))
        XCTAssertEqual(validClip.compactIBAN, "TR330006100519786457841326")
        XCTAssertFalse(validClip.hasInvalidIBAN)
        XCTAssertEqual(validClip.badgeLabel, "IBAN")

        // Single-digit typo in last digit (26 -> 27): MOD-97 fails, blocks compactIBAN, raises warning
        let typoClip = ClipItem(text: "TR33 0006 1005 1978 6457 8413 27")
        XCTAssertFalse(ShadowKeyText.validateIBANMod97("TR330006100519786457841327"))
        XCTAssertEqual(typoClip.ibanCheck, .invalidChecksum)
        XCTAssertNil(typoClip.compactIBAN)
        XCTAssertTrue(typoClip.hasInvalidIBAN)
        XCTAssertEqual(typoClip.badgeLabel, "⚠️ Hatalı IBAN")

        // Missing 1 digit at end (25/26 chars): flags incomplete IBAN
        let shortClip = ClipItem(text: "TR33 0006 1005 1978 6457 8413 2")
        XCTAssertEqual(shortClip.ibanCheck, .invalidLength(totalChars: 25))
        XCTAssertNil(shortClip.compactIBAN)
        XCTAssertTrue(shortClip.hasInvalidIBAN)
        XCTAssertEqual(shortClip.badgeLabel, "⚠️ Eksik IBAN")

        // Short tracking code must NOT false-positive as an IBAN
        let cargoClip = ClipItem(text: "Kargo takip: TR123456")
        XCTAssertNil(cargoClip.ibanCheck)
        XCTAssertFalse(cargoClip.hasInvalidIBAN)

        // 3. Learned Words Manager (single-word deletion + custom word addition + live predictor sync)
        let predictor = TurkishPredictor(store: store)
        predictor.recordWord("merhaba", previousWord: nil, boost: 3)
        predictor.recordWord("şahincim", previousWord: "merhaba", boost: 6)
        predictor.flushIfNeeded(force: true)

        XCTAssertTrue(store.addLearnedWord("NumBoardX", boost: 7))
        XCTAssertFalse(store.addLearnedWord("123!"))
        predictor.reloadMemory()

        let listBefore = store.loadLearnedWords()
        XCTAssertEqual(listBefore.map(\.word), ["numboardx", "şahincim", "merhaba"])
        XCTAssertEqual(predictor.predict(beforeInput: "numboar")[1].display, "numboardx")

        // Delete ONLY "şahincim" without wiping "merhaba" or "numboardx"
        XCTAssertTrue(store.deleteLearnedWord("Şahincim"))
        XCTAssertFalse(store.deleteLearnedWord("olmayankelime"))
        predictor.reloadMemory()

        let listAfter = store.loadLearnedWords()
        XCTAssertEqual(listAfter.map(\.word), ["numboardx", "merhaba"])
        XCTAssertNil(predictor.personalUnigramsSnapshot["şahincim"])
        XCTAssertEqual(predictor.personalUnigramsSnapshot["numboardx"], 7)
        // Verify bigram "merhaba -> şahincim" was also purged
        let afterMerhaba = predictor.predict(beforeInput: "merhaba ").map(\.display)
        XCTAssertFalse(afterMerhaba.contains("şahincim"))
    }

    func testVerticalTrackpadCursorNavigationExplicitLinesStickyColumnAndSoftWrap() {
        // 1. Explicit \n lines + sticky preferredColumn across an empty line
        let doc = "Birinci satır burada\n\nÜçüncü satır uzun metin"
        let chars = Array(doc)
        // Place cursor on line 2 ("Üçüncü satır uzun metin") at column 13 (right after "Üçüncü satır ")
        // Line 0 len = 20, \n at 20, Line 1 empty at 21, \n at 21, Line 2 starts at 22 -> cursor = 22 + 13 = 35
        let cursorOnLine2 = 35

        // Step UP 1 line -> lands on empty middle line (index 21), preserving preferredColumn = 13
        let up1 = ShadowKeyText.verticalCursorOffset(in: chars, cursorIndex: cursorOnLine2, lineDelta: -1, preferredColumn: nil, wrapColumns: 40)
        XCTAssertEqual(up1.preferredColumn, 13)
        XCTAssertEqual(cursorOnLine2 + up1.characterOffset, 21)

        // Step UP 1 more line with sticky preferredColumn = 13 -> restores column 13 on Line 0 (index 13)!
        let up2 = ShadowKeyText.verticalCursorOffset(in: chars, cursorIndex: 21, lineDelta: -1, preferredColumn: up1.preferredColumn, wrapColumns: 40)
        XCTAssertEqual(21 + up2.characterOffset, 13)

        // Step UP again while ALREADY on top line -> snaps cleanly to start of document (index 0)
        let upTop = ShadowKeyText.verticalCursorOffset(in: chars, cursorIndex: 13, lineDelta: -1, preferredColumn: up2.preferredColumn, wrapColumns: 40)
        XCTAssertEqual(13 + upTop.characterOffset, 0)
        XCTAssertEqual(ShadowKeyText.verticalCursorOffset(in: chars, cursorIndex: 0, lineDelta: -1, preferredColumn: 13, wrapColumns: 40).characterOffset, 0)

        // Step DOWN 2 lines from index 13 with sticky column 13 -> lands right back at index 35 on Line 2!
        let down2 = ShadowKeyText.verticalCursorOffset(in: chars, cursorIndex: 13, lineDelta: 2, preferredColumn: 13, wrapColumns: 40)
        XCTAssertEqual(13 + down2.characterOffset, 35)

        // Step DOWN while ALREADY on bottom line -> snaps cleanly to end of document
        let downEnd = ShadowKeyText.verticalCursorOffset(in: chars, cursorIndex: 35, lineDelta: 1, preferredColumn: 13, wrapColumns: 40)
        XCTAssertEqual(35 + downEnd.characterOffset, chars.count)

        // 2. Long soft-wrapped single paragraph WITHOUT \n (TextKit word-wrap navigation)
        let wrapped = Array("Bugün hava gerçekten çok güzel görünüyor akşam sahilde yürüyelim mi")
        // With wrapColumns = 26:
        // Visual Line 0: "Bugün hava gerçekten çok " (0..<25, maxCol 24)
        // Visual Line 1: "güzel görünüyor akşam " (25..<47, maxCol 21)
        // Visual Line 2: "sahilde yürüyelim mi" (47..<67, maxCol 20)
        let cursorLine2Col8 = 47 + 8 // "sahilde |yürüyelim mi"
        let softUp1 = ShadowKeyText.verticalCursorOffset(in: wrapped, cursorIndex: cursorLine2Col8, lineDelta: -1, preferredColumn: nil, wrapColumns: 26)
        XCTAssertEqual(softUp1.preferredColumn, 8)
        XCTAssertEqual(cursorLine2Col8 + softUp1.characterOffset, 25 + 8)

        let softUp2 = ShadowKeyText.verticalCursorOffset(in: wrapped, cursorIndex: 25 + 8, lineDelta: -1, preferredColumn: softUp1.preferredColumn, wrapColumns: 26)
        XCTAssertEqual(25 + 8 + softUp2.characterOffset, 8)
    }

    func testNativeIOSTurkishSymbolKeyplanesLongPressVariantsAndExtraPageCoverage() {
        // 1:1 Apple iOS Turkish `123` keyplane verification
        XCTAssertEqual(ShadowKeyText.iosTurkishSymbols1Row1, ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"])
        XCTAssertEqual(ShadowKeyText.iosTurkishSymbols1Row2, ["-", "/", ":", ";", "(", ")", "₺", "&", "@", "\""])
        XCTAssertEqual(ShadowKeyText.iosTurkishSymbols1Row3, [".", ",", "?", "!", "'"])

        // 1:1 Apple iOS Turkish `#+=` keyplane verification
        XCTAssertEqual(ShadowKeyText.iosTurkishSymbols2Row1, ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="])
        XCTAssertEqual(ShadowKeyText.iosTurkishSymbols2Row2, ["_", "\\", "|", "~", "<", ">", "€", "$", "£", "•"])
        XCTAssertEqual(ShadowKeyText.iosTurkishSymbols2Row3, [".", ",", "?", "!", "'"])

        // Apple iOS long-press popup variants (`Keyboard-tr.plist` + `Keyboard-default.plist`)
        XCTAssertEqual(ShadowKeyText.iosSymbolLongPressVariants(for: "0"), ["°"])
        XCTAssertEqual(ShadowKeyText.iosSymbolLongPressVariants(for: "₺"), ["$", "€", "¥", "£", "₽", "₩"])
        XCTAssertEqual(ShadowKeyText.iosSymbolLongPressVariants(for: "."), ["…"])
        XCTAssertTrue(ShadowKeyText.iosSymbolLongPressVariants(for: "\"").contains("“"))
        XCTAssertTrue(ShadowKeyText.iosSymbolLongPressVariants(for: "'").contains("`"))
        XCTAssertEqual(ShadowKeyText.iosTurkishLetterAccents(forLower: "a"), ["â"])
        XCTAssertTrue(ShadowKeyText.iosTurkishLetterAccents(forLower: "i").contains("î"))
        XCTAssertTrue(ShadowKeyText.iosTurkishLetterAccents(forLower: "u").contains("û"))

        // Zero-loss guarantee: every extra NumBoard power symbol exists on Page 3 (`±∞`)
        let allSymbols = Set(
            ShadowKeyText.iosTurkishSymbols1Row1 + ShadowKeyText.iosTurkishSymbols1Row2 + ShadowKeyText.iosTurkishSymbols1Row3 +
            ShadowKeyText.iosTurkishSymbols2Row1 + ShadowKeyText.iosTurkishSymbols2Row2 + ShadowKeyText.iosTurkishSymbols2Row3 +
            ShadowKeyText.extraSymbols3Row1 + ShadowKeyText.extraSymbols3Row2 + ShadowKeyText.extraSymbols3Row3
        )
        let requiredPowerSymbols = ["±", "×", "÷", "≈", "≠", "≤", "≥", "√", "∞", "°", "←", "→", "↑", "↓", "«", "»", "₿", "¥", "¢", "₽", "`", "…", "§", "‰", "©", "®", "™"]
        for sym in requiredPowerSymbols {
            XCTAssertTrue(allSymbols.contains(sym), "Missing symbol \(sym) from symbol pages")
        }
    }

    @MainActor
    func testKeyboardExtensionColdLaunchAndMemoryFootprint() throws {
        var clean = ShadowKeyStore.shared.loadSettings()
        clean.appearanceMode = .system
        clean.appAppearanceMode = .system
        ShadowKeyStore.shared.saveSettings(clean)
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let win = try XCTUnwrap(scene.windows.first)
        win.overrideUserInterfaceStyle = .unspecified
        let tf = UITextField(frame: CGRect(x: 20, y: 120, width: 300, height: 44))
        tf.keyboardType = .default
        tf.text = "Merhaba NumBoard"
        win.addSubview(tf)
        _ = tf.becomeFirstResponder()
        RunLoop.main.run(until: Date().addingTimeInterval(2.0))

        // Exercise live text selection quick-action strip (selectionDidChange over XPC)
        tf.selectAll(nil)
        RunLoop.main.run(until: Date().addingTimeInterval(0.8))

        // Switch dynamically to decimalPad (tests 3x4 Numpad live transition!)
        tf.resignFirstResponder()
        tf.keyboardType = .decimalPad
        _ = tf.becomeFirstResponder()
        RunLoop.main.run(until: Date().addingTimeInterval(1.2))
    }

    func testProverbAndIdiomCompletionsAnd500kCorpus() {
        let suite = "com.sahin.shadowkey.tests.proverbs.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = ShadowKeyStore(defaults: defaults)
        let predictor = TurkishPredictor(store: store)

        XCTAssertEqual(TurkishPredictor.lookupProverbOrIdiom(beforeInput: "geç olsun "), "güç olmasın")
        XCTAssertEqual(TurkishPredictor.lookupProverbOrIdiom(beforeInput: "gec olsun "), "güç olmasın")
        XCTAssertEqual(TurkishPredictor.lookupProverbOrIdiom(beforeInput: "Erken kalkan "), "yol alır")
        XCTAssertEqual(TurkishPredictor.lookupProverbOrIdiom(beforeInput: "erken kalkan erken "), "yol alır")
        XCTAssertEqual(TurkishPredictor.lookupProverbOrIdiom(beforeInput: "sakla samanı "), "gelir zamanı")
        XCTAssertEqual(TurkishPredictor.lookupProverbOrIdiom(beforeInput: "damlaya damlaya "), "göl olur")
        XCTAssertEqual(TurkishPredictor.lookupProverbOrIdiom(beforeInput: "göz kulak "), "ol")
        XCTAssertNil(TurkishPredictor.lookupProverbOrIdiom(beforeInput: "geç olsun"))

        let slots = predictor.predict(beforeInput: "geç olsun ")
        XCTAssertEqual(slots[1].display, "güç olmasın")
        XCTAssertTrue(slots[1].isPrimary)
    }
}
