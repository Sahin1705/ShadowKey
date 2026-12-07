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

    @MainActor
    func testKeyboardExtensionColdLaunchAndMemoryFootprint() throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let win = try XCTUnwrap(scene.windows.first)
        let tf = UITextField(frame: CGRect(x: 20, y: 120, width: 300, height: 44))
        tf.keyboardType = .emailAddress
        win.addSubview(tf)
        _ = tf.becomeFirstResponder()
        RunLoop.main.run(until: Date().addingTimeInterval(2.5))

        // Switch dynamically to decimalPad (tests 3x4 Numpad live transition!)
        tf.resignFirstResponder()
        tf.keyboardType = .decimalPad
        _ = tf.becomeFirstResponder()
        RunLoop.main.run(until: Date().addingTimeInterval(1.5))
    }
}
