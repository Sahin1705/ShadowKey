import UIKit

public final class KeyboardViewController: UIInputViewController, UIInputViewAudioFeedback {
    public var enableInputClicksWhenVisible: Bool { settings.keyClickSound }

    private enum Page {
        case letters
        case symbols1
        case symbols2
        case symbols3
        case numberPad
    }

    private enum ShiftMode {
        case lower
        case shifted
        case capsLock
    }

    struct Palette {
        let usesSystemGlassPlatter: Bool
        let canvas: UIColor
        let drawerBackground: UIColor
        let keyNormal: UIColor
        let keyPressed: UIColor
        let keySpecial: UIColor
        let keyBorderWidth: CGFloat
        let keyBorderColor: UIColor
        let keyLightShadowOpacity: Float
        let textPrimary: UIColor
        let textSecondary: UIColor
        let dividerColor: UIColor
        let pillBackground: UIColor
        let pillHighlighted: UIColor
        let actionBlue: UIColor
        let capsLockBg: UIColor
        let capsLockFg: UIColor
        let swipeTrail: UIColor

        static func adaptive(light: UIColor, dark: UIColor, forcedDark: Bool?) -> UIColor {
            if let forcedDark {
                return forcedDark ? dark : light
            }
            return UIColor { traits in
                traits.userInterfaceStyle == .dark ? dark : light
            }
        }

        static func make(for theme: KeyboardTheme, forcedDark: Bool? = nil) -> Palette {
            let dyn = { (light: UIColor, dark: UIColor) in
                adaptive(light: light, dark: dark, forcedDark: forcedDark)
            }
            let blue = dyn(
                UIColor(red: 0.0, green: 0.478, blue: 1.0, alpha: 1),
                UIColor(red: 0.039, green: 0.518, blue: 1.0, alpha: 1)
            )
            let capsBg = dyn(.black, .white)
            let capsFg = dyn(.white, .black)
            let trail = dyn(
                UIColor(red: 0.0, green: 0.48, blue: 1.0, alpha: 0.80),
                UIColor(white: 1.0, alpha: 0.82)
            )

            switch theme {
            case .iosAuto:
                return Palette(
                    usesSystemGlassPlatter: true,
                    canvas: .clear,
                    drawerBackground: dyn(
                        UIColor(red: 0.918, green: 0.922, blue: 0.937, alpha: 0.98),
                        UIColor(red: 0.145, green: 0.145, blue: 0.152, alpha: 0.97)
                    ),
                    keyNormal: dyn(UIColor(white: 1.0, alpha: 0.92), UIColor(white: 1.0, alpha: 0.21)),
                    keyPressed: dyn(UIColor(red: 0.78, green: 0.80, blue: 0.84, alpha: 0.95), UIColor(white: 1.0, alpha: 0.38)),
                    keySpecial: dyn(UIColor(red: 0.682, green: 0.702, blue: 0.745, alpha: 0.76), UIColor(white: 1.0, alpha: 0.21)),
                    keyBorderWidth: 0,
                    keyBorderColor: .clear,
                    keyLightShadowOpacity: 0.18,
                    textPrimary: dyn(.black, .white),
                    textSecondary: dyn(UIColor(white: 0.0, alpha: 0.56), UIColor(white: 1.0, alpha: 0.64)),
                    dividerColor: dyn(UIColor(white: 0.0, alpha: 0.14), UIColor(white: 1.0, alpha: 0.15)),
                    pillBackground: dyn(UIColor(white: 0.0, alpha: 0.08), UIColor(white: 1.0, alpha: 0.16)),
                    pillHighlighted: dyn(UIColor(white: 0.0, alpha: 0.18), UIColor(white: 1.0, alpha: 0.30)),
                    actionBlue: blue,
                    capsLockBg: capsBg,
                    capsLockFg: capsFg,
                    swipeTrail: trail
                )

            case .softGraphite:
                return Palette(
                    usesSystemGlassPlatter: true,
                    canvas: .clear,
                    drawerBackground: dyn(
                        UIColor(red: 0.89, green: 0.90, blue: 0.92, alpha: 0.98),
                        UIColor(red: 0.11, green: 0.115, blue: 0.13, alpha: 0.97)
                    ),
                    keyNormal: dyn(
                        UIColor(red: 0.94, green: 0.95, blue: 0.97, alpha: 0.94),
                        UIColor(red: 0.05, green: 0.06, blue: 0.08, alpha: 0.56)
                    ),
                    keyPressed: dyn(UIColor(red: 0.72, green: 0.75, blue: 0.80, alpha: 0.95), UIColor(white: 1.0, alpha: 0.28)),
                    keySpecial: dyn(
                        UIColor(red: 0.60, green: 0.63, blue: 0.69, alpha: 0.80),
                        UIColor(red: 0.05, green: 0.06, blue: 0.08, alpha: 0.56)
                    ),
                    keyBorderWidth: 0.5,
                    keyBorderColor: dyn(UIColor(white: 0.0, alpha: 0.08), UIColor(white: 1.0, alpha: 0.07)),
                    keyLightShadowOpacity: 0.16,
                    textPrimary: dyn(UIColor(red: 0.08, green: 0.09, blue: 0.12, alpha: 1), .white),
                    textSecondary: dyn(UIColor(white: 0.0, alpha: 0.58), UIColor(white: 1.0, alpha: 0.68)),
                    dividerColor: dyn(UIColor(white: 0.0, alpha: 0.14), UIColor(white: 1.0, alpha: 0.15)),
                    pillBackground: dyn(UIColor(white: 0.0, alpha: 0.09), UIColor(white: 1.0, alpha: 0.14)),
                    pillHighlighted: dyn(UIColor(white: 0.0, alpha: 0.18), UIColor(white: 1.0, alpha: 0.26)),
                    actionBlue: blue,
                    capsLockBg: capsBg,
                    capsLockFg: capsFg,
                    swipeTrail: trail
                )

            case .minimalOLED:
                return Palette(
                    usesSystemGlassPlatter: true,
                    canvas: .clear,
                    drawerBackground: dyn(UIColor(white: 0.93, alpha: 0.97), UIColor(white: 0.10, alpha: 0.96)),
                    keyNormal: .clear,
                    keyPressed: dyn(UIColor(white: 0.0, alpha: 0.10), UIColor(white: 1.0, alpha: 0.18)),
                    keySpecial: .clear,
                    keyBorderWidth: 0,
                    keyBorderColor: .clear,
                    keyLightShadowOpacity: 0,
                    textPrimary: dyn(UIColor(white: 0.08, alpha: 1), UIColor(white: 0.96, alpha: 1)),
                    textSecondary: dyn(UIColor(white: 0.0, alpha: 0.55), UIColor(white: 0.62, alpha: 1)),
                    dividerColor: dyn(UIColor(white: 0.0, alpha: 0.13), UIColor(white: 1.0, alpha: 0.14)),
                    pillBackground: dyn(UIColor(white: 0.0, alpha: 0.07), UIColor(white: 1.0, alpha: 0.12)),
                    pillHighlighted: dyn(UIColor(white: 0.0, alpha: 0.16), UIColor(white: 1.0, alpha: 0.22)),
                    actionBlue: blue,
                    capsLockBg: capsBg,
                    capsLockFg: capsFg,
                    swipeTrail: trail
                )

            case .pureOLED:
                return Palette(
                    usesSystemGlassPlatter: true,
                    canvas: .clear,
                    drawerBackground: dyn(UIColor(white: 0.95, alpha: 0.98), UIColor(white: 0.04, alpha: 0.97)),
                    keyNormal: dyn(.white, UIColor(white: 0.02, alpha: 0.82)),
                    keyPressed: dyn(UIColor(red: 0.76, green: 0.78, blue: 0.83, alpha: 1.0), UIColor(white: 0.24, alpha: 0.92)),
                    keySpecial: dyn(UIColor(red: 0.64, green: 0.66, blue: 0.71, alpha: 0.88), UIColor(white: 0.07, alpha: 0.76)),
                    keyBorderWidth: 0.6,
                    keyBorderColor: dyn(UIColor(white: 0.0, alpha: 0.14), UIColor(white: 1.0, alpha: 0.11)),
                    keyLightShadowOpacity: 0.22,
                    textPrimary: dyn(.black, .white),
                    textSecondary: dyn(UIColor(white: 0.0, alpha: 0.60), UIColor(white: 1.0, alpha: 0.70)),
                    dividerColor: dyn(UIColor(white: 0.0, alpha: 0.16), UIColor(white: 1.0, alpha: 0.16)),
                    pillBackground: dyn(UIColor(white: 0.0, alpha: 0.09), UIColor(white: 1.0, alpha: 0.14)),
                    pillHighlighted: dyn(UIColor(white: 0.0, alpha: 0.18), UIColor(white: 1.0, alpha: 0.26)),
                    actionBlue: blue,
                    capsLockBg: capsBg,
                    capsLockFg: capsFg,
                    swipeTrail: trail
                )
            }
        }
    }

    private let store = ShadowKeyStore.shared
    private lazy var predictor = TurkishPredictor(store: store)
    private let swipeDecoder = TurkishSwipeDecoder()
    private var settings = ShadowKeySettings()
    private static let cachedSystemDarkKey = "numboard.lastVerifiedSystemDark"
    private static var lastVerifiedExplicitDark: Bool? = {
        let ud = UserDefaults(suiteName: ShadowKeyStore.appGroupID) ?? .standard
        guard ud.object(forKey: cachedSystemDarkKey) != nil else { return nil }
        return ud.bool(forKey: cachedSystemDarkKey)
    }()

    private static func recordVerifiedExplicitDark(_ isDark: Bool) {
        guard lastVerifiedExplicitDark != isDark else { return }
        lastVerifiedExplicitDark = isDark
        let ud = UserDefaults(suiteName: ShadowKeyStore.appGroupID) ?? .standard
        ud.set(isDark, forKey: cachedSystemDarkKey)
    }

    // Process-wide foreground appearance lock (survives KeyboardViewController recreation & documentIdentifier churn)
    private static var committedForegroundIsDark: Bool?
    private static var postBackgroundLockedIsDark: Bool?
    private static var isHostResignedOrBackgrounded = false
    private static var didDetachOrBackgroundDuringResign = false
    private static var foregroundCommitWorkItem: DispatchWorkItem?
    private static var foregroundDismissUnlockWorkItem: DispatchWorkItem?

    private var palette = Palette.make(for: .iosAuto, forcedDark: false)
    private var lastObservedForcedDark: Bool?
    private var appearanceSyncWorkItems: [DispatchWorkItem] = []
    private weak var observedTraitWindow: UIWindow?
    private var windowTraitRegistration: UITraitChangeRegistration?

    private var page: Page = .letters
    private var shiftMode: ShiftMode = .shifted
    private var isShowingClipboard = false
    private var lastObservedKeyboardType: UIKeyboardType?
    private var userManuallyExitedNumberPad = false
    private var activeSlots: [PredictionSlot] = []
    private var middlePredictionSlot: PredictionSlot?
    private var rightPredictionSlot: PredictionSlot?
    private var pendingSwipeAlternates: [PredictionSlot]?
    private var lastCommittedSwipeWord: String?
    private var lastCaseCycledText: String?

    private struct AutoCorrectionUndoState {
        let originalTyped: String
        let insertedReplacement: String
        let previousWord: String?
    }
    private var lastAutoCorrection: AutoCorrectionUndoState?
    private var lastSimulatedContext: (text: String, timestamp: TimeInterval)?
    private var lastAutoSpaceContext: (text: String, timestamp: TimeInterval)?
    private var isManualShiftActive = false
    private var didJustInsertDoubleSpacePeriod = false

    // One-Handed Mode Sidebar Controls
    private let oneHandSidebar = UIView()
    private let oneHandExpandControl = PillActionControl()
    private let oneHandSwapControl = PillActionControl()

    private let canvasView = PassthroughTopView()
    private var canvasHeightConstraint: NSLayoutConstraint?

    // Top Bar: [ Pano | Dismiss Keyboard | Prediction 1 | Prediction 2 ] (or 3-action Selection Strip)
    private let topBar = PassthroughTopView()
    private let slot1Control = TopSlotControl()
    private let dismissKeyboardControl = TopSlotControl()
    private let slot2Control = TopSlotControl()
    private let slot3PanoControl = TopSlotControl()
    private let slot4SelectionControl = TopSlotControl()
    private let divider0 = UIView()
    private let divider1 = UIView()
    private let divider2 = UIView()
    private let divider3 = UIView()
    private var selectionCopiedFeedbackExpiresAt: TimeInterval = 0

    // Keyboard & Clipboard Containers
    private let keyGridContainer = TouchForwardingGridView()
    private let clipboardPanel = ClipboardPanelView()

    // Reusable Key Controls
    private var numberButtons: [KeyControl] = []
    private var row1Buttons: [KeyControl] = []
    private var row2Buttons: [KeyControl] = []
    private var row3CharButtons: [KeyControl] = []

    private let shiftOrSecondaryButton = KeyControl(kind: .special)
    private let deleteButton = KeyControl(kind: .special)
    private let modeButton = KeyControl(kind: .special)
    private let globeButton = KeyControl(kind: .special)
    private let secondBottomButton = KeyControl(kind: .character) // Row 4 left contextual key (@ or /)
    private let contextRightButton = KeyControl(kind: .character) // Row 4 right contextual key (.com or #)
    private let spaceButton = KeyControl(kind: .space)
    private let spaceCornerBadge = UILabel()
    private let returnButton = KeyControl(kind: .returnKey)

    private let keyCallout = KeyCalloutView()
    private let swipeTrailView = SwipeTrailView()

    // Direct 240Hz Per-UITouch Multi-Touch & Glide State (zero UIPanGestureRecognizer conflicts)
    private struct ActiveCharTouch {
        let id: ObjectIdentifier
        let button: KeyControl
        let startPoint: CGPoint
        let startTime: TimeInterval
        var pathLength: CGFloat
        var lastPoint: CGPoint
        let startedOnLetterRow: Bool
    }
    private var trackedCharTouches: [ObjectIdentifier: ActiveCharTouch] = [:]
    private var charTouchOrder: [ObjectIdentifier] = []
    private var multiTouchInCurrentBurst = false

    private var isGlideActive = false
    private var glideTouchID: ObjectIdentifier?
    private var glideOriginButton: KeyControl?
    private var glideStartTime: TimeInterval = 0
    private var glidePoints: [CGPoint] = []
    private var predictionWorkItem: DispatchWorkItem?

    // Timers & Gestures
    private var deleteTimer: Timer?
    private var deleteRepeatTicks = 0
    private var isDeleteWordScrub = false
    private var deleteScrubConsumedX: CGFloat = 0
    private var currentDeleteBurstBuffer = ""
    private var currentDeleteBurstWasScrubOrHold = false
    private var lastDeletedRecovery: (text: String, expiresAt: TimeInterval)?

    private var longPressTimer: Timer?
    private var isLongPressSymbolActive = false
    private var activeLongPressOptions: [String] = []
    private var selectedLongPressIndex: Int = 0
    private var activeLongPressKeyFrameInCanvas: CGRect = .zero
    private var clipboardWatchTimer: Timer?

    private var lastShiftTapTime: TimeInterval = 0
    private var lastSpaceTapTime: TimeInterval = 0
    private var spaceTouchDownTime: TimeInterval = 0

    private var isTrackpadMode = false
    private var didScrubTrackpadInCurrentTouch = false
    private var spaceTrackpadTimer: Timer?
    private var trackpadLastTranslation: CGPoint = .zero
    private var trackpadResidualX: CGFloat = 0
    private var trackpadResidualY: CGFloat = 0
    private var trackpadPreferredColumn: Int?
    private var trackpadVirtualSnapshot: (chars: [Character], cursor: Int, updatedAt: TimeInterval)?
    private var currentKeyPitch: CGFloat = 33.0

    // 123 Spring-Loaded Hold-and-Slide / Modifier-Hold Symbol Picker State
    private var isModeSpringSlideActive = false
    private var didInsertWhileHoldingMode = false
    private var springSlideHoveredKey: KeyControl?
    private var modeTouchStartPoint: CGPoint = .zero
    private var didToggleSecondaryDuringSlide = false

    // Pre-warmed Haptics
    private let rigidImpact = UIImpactFeedbackGenerator(style: .rigid)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let selectionFeedback = UISelectionFeedbackGenerator()

    private let numberChars = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
    private let numberAlts = ["!", "@", "€", "$", "%", "&", "/", "(", ")", "₺"]
    private let trRow1 = ["q", "w", "e", "r", "t", "y", "u", "ı", "o", "p", "ğ", "ü"]
    private let trRow2 = ["a", "s", "d", "f", "g", "h", "j", "k", "l", "ş", "i"]
    private let trRow3 = ["z", "x", "c", "v", "b", "n", "m", "ö", "ç"]

    // Intuitive Long-Press Secondary Punctuation & Symbols on Turkish Q
    private let trRow1Alt = ["@", "#", "₺", "%", "&", "*", "-", "+", "(", ")", "/", "="]
    private let trRow2Alt = ["$", "€", ":", ";", "\"", "'", "!", "?", "_", "\\", "…"]
    private let trRow3Alt = ["~", "^", "<", ">", "|", ";", "'", ",", "."]

    // 1:1 Apple iOS Turkish `123` (symbols1), `#+=` (symbols2) & Extra `±∞` (symbols3) Keyplanes
    private let sym1Row1 = ShadowKeyText.iosTurkishSymbols1Row1
    private let sym1Row2 = ShadowKeyText.iosTurkishSymbols1Row2
    private let sym1Row3 = ShadowKeyText.iosTurkishSymbols1Row3

    private let sym2Row1 = ShadowKeyText.iosTurkishSymbols2Row1
    private let sym2Row2 = ShadowKeyText.iosTurkishSymbols2Row2
    private let sym2Row3 = ShadowKeyText.iosTurkishSymbols2Row3

    private let sym3Row1 = ShadowKeyText.extraSymbols3Row1
    private let sym3Row2 = ShadowKeyText.extraSymbols3Row2
    private let sym3Row3 = ShadowKeyText.extraSymbols3Row3

    /// Resolves whether the keyboard should render in Dark Mode.
    /// Proven via live iOS 27 `InputUI` XPC telemetry:
    /// 1. `UIScreen.main.traitCollection` & `windowScene.screen.traitCollection` stay permanently frozen
    ///    at whatever style the keyboard XPC daemon originally spawned in — NEVER read them.
    /// 2. `viewWillAppear` / `viewDidAppear` are NOT called by `InputUI` on iOS 27; window attachment
    ///    must be tracked via `canvasView.didMoveToWindow()`.
    /// 3. On `DidEnterBackground`, SpringBoard's Dark Mode App Switcher snapshotter poisons the surviving
    ///    remote window's `traitCollection` to `.dark`, and ~54ms after `WillEnterForeground` `InputUI`
    ///    resets `textDocumentProxy.keyboardAppearance` from `.light` to `.default`. Locking the pre-resign
    ///    theme across `DidEnterBackground` until the text session ends or `documentIdentifier` changes
    ///    keeps background -> foreground resume 100% immune to snapshot poisoning.
    private func scheduleCommittedForegroundTheme(isDark: Bool, explicitFromProxy: Bool) {
        Self.foregroundCommitWorkItem?.cancel()
        Self.foregroundCommitWorkItem = nil
        guard !Self.isHostResignedOrBackgrounded, Self.postBackgroundLockedIsDark == nil else { return }
        let item = DispatchWorkItem {
            guard !Self.isHostResignedOrBackgrounded, Self.postBackgroundLockedIsDark == nil else { return }
            Self.committedForegroundIsDark = isDark
            if explicitFromProxy {
                Self.recordVerifiedExplicitDark(isDark)
            }
        }
        Self.foregroundCommitWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: item)
    }

    private var resolvedDarkAppearance: Bool {
        switch settings.appearanceMode {
        case .dark: return true
        case .light: return false
        case .system:
            if let locked = Self.postBackgroundLockedIsDark {
                return locked
            }
            switch textDocumentProxy.keyboardAppearance {
            case .dark:
                scheduleCommittedForegroundTheme(isDark: true, explicitFromProxy: true)
                return true
            case .light:
                scheduleCommittedForegroundTheme(isDark: false, explicitFromProxy: true)
                return false
            default:
                if let lastExplicit = Self.lastVerifiedExplicitDark {
                    scheduleCommittedForegroundTheme(isDark: lastExplicit, explicitFromProxy: false)
                    return lastExplicit
                }
                if let winStyle = viewIfLoaded?.window?.traitCollection.userInterfaceStyle,
                   winStyle != .unspecified {
                    let winDark = (winStyle == .dark)
                    scheduleCommittedForegroundTheme(isDark: winDark, explicitFromProxy: false)
                    return winDark
                }
                return traitCollection.userInterfaceStyle == .dark
            }
        }
    }

    private var isResolvedLightUI: Bool {
        !resolvedDarkAppearance
    }

    private func applyExtensionInterfaceStyleOverride() {
        let target: UIUserInterfaceStyle
        switch settings.appearanceMode {
        case .system: target = .unspecified
        case .light: target = .light
        case .dark: target = .dark
        }
        if overrideUserInterfaceStyle != target {
            overrideUserInterfaceStyle = target
        }
    }

    private var canTrustSystemTraitUpdate: Bool {
        if Self.isHostResignedOrBackgrounded { return false }
        if Self.postBackgroundLockedIsDark != nil { return false }
        return true
    }

    private func attachWindowTraitObserverIfNeeded() {
        guard let window = viewIfLoaded?.window, observedTraitWindow !== window else { return }
        if let prev = observedTraitWindow, let reg = windowTraitRegistration {
            prev.unregisterForTraitChanges(reg)
        }
        observedTraitWindow = window
        windowTraitRegistration = window.registerForTraitChanges([UITraitUserInterfaceStyle.self]) { [weak self] (_: UIWindow, _) in
            guard let self, self.canTrustSystemTraitUpdate else { return }
            self.syncSystemAppearanceIfNeeded(force: true)
        }
    }

    private func handleCanvasWindowAttachmentChanged(_ window: UIWindow?) {
        if window != nil {
            Self.foregroundDismissUnlockWorkItem?.cancel()
            Self.foregroundDismissUnlockWorkItem = nil
            attachWindowTraitObserverIfNeeded()
            syncSystemAppearanceIfNeeded()
            schedulePostAppearAppearanceSyncs()
        } else {
            Self.foregroundCommitWorkItem?.cancel()
            Self.foregroundCommitWorkItem = nil
            cancelPendingAppearanceSyncs()
            if Self.isHostResignedOrBackgrounded {
                Self.didDetachOrBackgroundDuringResign = true
            } else {
                // Delay unlock by 0.35s: only release the background lock if the host app remained
                // active in the foreground (i.e. the user dismissed the keyboard rather than swiping Home).
                Self.foregroundDismissUnlockWorkItem?.cancel()
                let unlockItem = DispatchWorkItem { [weak self] in
                    guard !Self.isHostResignedOrBackgrounded else { return }
                    if self?.viewIfLoaded?.window == nil {
                        Self.postBackgroundLockedIsDark = nil
                    }
                }
                Self.foregroundDismissUnlockWorkItem = unlockItem
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: unlockItem)
            }
        }
    }

    @objc private func handleHostAppWillResignActive(_ note: Notification) {
        Self.foregroundCommitWorkItem?.cancel()
        Self.foregroundCommitWorkItem = nil
        Self.foregroundDismissUnlockWorkItem?.cancel()
        Self.foregroundDismissUnlockWorkItem = nil
        if !Self.isHostResignedOrBackgrounded {
            Self.didDetachOrBackgroundDuringResign = (viewIfLoaded?.window == nil)
            if Self.postBackgroundLockedIsDark == nil {
                Self.postBackgroundLockedIsDark = Self.committedForegroundIsDark
                    ?? Self.lastVerifiedExplicitDark
                    ?? lastObservedForcedDark
                    ?? false
            }
        }
        Self.isHostResignedOrBackgrounded = true
        cancelPendingAppearanceSyncs()
        if settings.appearanceMode == .system,
           let clean = Self.postBackgroundLockedIsDark,
           lastObservedForcedDark != clean {
            lastObservedForcedDark = clean
            palette = Palette.make(for: settings.theme, forcedDark: clean)
            refreshAllKeysAndTheme()
        }
    }

    @objc private func handleHostAppDidEnterBackground(_ note: Notification) {
        Self.foregroundCommitWorkItem?.cancel()
        Self.foregroundCommitWorkItem = nil
        Self.foregroundDismissUnlockWorkItem?.cancel()
        Self.foregroundDismissUnlockWorkItem = nil
        Self.isHostResignedOrBackgrounded = true
        Self.didDetachOrBackgroundDuringResign = true
        if Self.postBackgroundLockedIsDark == nil {
            Self.postBackgroundLockedIsDark = Self.committedForegroundIsDark
                ?? Self.lastVerifiedExplicitDark
                ?? lastObservedForcedDark
                ?? false
        }
        cancelPendingAppearanceSyncs()
    }

    @objc private func handleHostAppWillEnterForeground(_ note: Notification) {
        Self.foregroundDismissUnlockWorkItem?.cancel()
        Self.foregroundDismissUnlockWorkItem = nil
        Self.isHostResignedOrBackgrounded = true
        Self.didDetachOrBackgroundDuringResign = true
        cancelPendingAppearanceSyncs()
    }

    @objc private func handleHostAppDidBecomeActive(_ note: Notification) {
        Self.isHostResignedOrBackgrounded = false
        if !Self.didDetachOrBackgroundDuringResign {
            // Overlay-only pause (e.g. Control Center appearance toggle while keyboard stayed attached)
            Self.postBackgroundLockedIsDark = nil
        }
        Self.didDetachOrBackgroundDuringResign = false
        syncSystemAppearanceIfNeeded(force: true)
        if Self.postBackgroundLockedIsDark == nil {
            schedulePostAppearAppearanceSyncs()
        }
    }

    deinit {
        stopDeleteTimer()
        stopLongPressTimer()
        stopSpaceTrackpadTimer()
        stopClipboardWatchTimer()
        cancelPendingAppearanceSyncs()
        unregisterSettingsDarwinObserver()
        NotificationCenter.default.removeObserver(self)
    }

    public override func viewDidLoad() {
        super.viewDidLoad()
        inputView?.allowsSelfSizing = true

        settings = store.loadSettings()
        let isDark = resolvedDarkAppearance
        applyExtensionInterfaceStyleOverride()
        lastObservedForcedDark = isDark
        palette = Palette.make(for: settings.theme, forcedDark: isDark)

        buildHierarchy()
        updateDesiredHeight()
        prepareHaptics()

        requestSupplementaryLexicon { [weak self] lexicon in
            let pairs = lexicon.entries.map { ($0.userInput, $0.documentText) }
            DispatchQueue.main.async {
                guard let self else { return }
                self.predictor.setSupplementaryEntries(pairs)
                self.refreshPredictionsBar()
            }
        }

        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (self: Self, _) in
            guard self.canTrustSystemTraitUpdate else { return }
            self.syncSystemAppearanceIfNeeded(force: true)
        }
        view.registerForTraitChanges([UITraitUserInterfaceStyle.self]) { [weak self] (_: UIView, _) in
            guard let self, self.canTrustSystemTraitUpdate else { return }
            self.syncSystemAppearanceIfNeeded(force: true)
        }

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handlePasteboardChange),
            name: UIPasteboard.changedNotification,
            object: nil
        )
        for resignName in [
            NSNotification.Name.NSExtensionHostWillResignActive,
            UIScene.willDeactivateNotification,
            Notification.Name("UIApplicationWillResignActiveNotification")
        ] {
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(handleHostAppWillResignActive(_:)),
                name: resignName,
                object: nil
            )
        }
        for bgName in [
            NSNotification.Name.NSExtensionHostDidEnterBackground,
            UIScene.didEnterBackgroundNotification,
            Notification.Name("UIApplicationDidEnterBackgroundNotification")
        ] {
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(handleHostAppDidEnterBackground(_:)),
                name: bgName,
                object: nil
            )
        }
        for willFGName in [
            NSNotification.Name.NSExtensionHostWillEnterForeground,
            UIScene.willEnterForegroundNotification,
            Notification.Name("UIApplicationWillEnterForegroundNotification")
        ] {
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(handleHostAppWillEnterForeground(_:)),
                name: willFGName,
                object: nil
            )
        }
        for activeName in [
            NSNotification.Name.NSExtensionHostDidBecomeActive,
            UIScene.didActivateNotification,
            Notification.Name("UIApplicationDidBecomeActiveNotification")
        ] {
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(handleHostAppDidBecomeActive(_:)),
                name: activeName,
                object: nil
            )
        }
        registerSettingsDarwinObserver()
    }

    private func registerSettingsDarwinObserver() {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        let observer = Unmanaged.passUnretained(self).toOpaque()
        let name = CFNotificationName(ShadowKeyStore.settingsChangedDarwinNotification as CFString)
        CFNotificationCenterAddObserver(
            center,
            observer,
            { _, observerPtr, _, _, _ in
                guard let observerPtr else { return }
                let vc = Unmanaged<KeyboardViewController>.fromOpaque(observerPtr).takeUnretainedValue()
                DispatchQueue.main.async { [weak vc] in
                    vc?.applyLiveSettingsFromStore()
                }
            },
            name.rawValue,
            nil,
            .deliverImmediately
        )
    }

    private func unregisterSettingsDarwinObserver() {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        let observer = Unmanaged.passUnretained(self).toOpaque()
        CFNotificationCenterRemoveEveryObserver(center, observer)
    }

    private func applyLiveSettingsFromStore() {
        predictor.reloadMemory()
        let updated = store.loadSettings()
        guard updated != settings else { return }
        let prevHeight = desiredTotalHeight()
        if updated.appearanceMode != settings.appearanceMode {
            Self.postBackgroundLockedIsDark = nil
        }
        settings = updated
        let isDark = resolvedDarkAppearance
        applyExtensionInterfaceStyleOverride()
        lastObservedForcedDark = isDark
        palette = Palette.make(for: settings.theme, forcedDark: isDark)
        prepareHaptics()
        let nextHeight = desiredTotalHeight()
        if abs(nextHeight - prevHeight) > 0.5 {
            updateDesiredHeight()
        }
        refreshAllKeysAndTheme()
        if isShowingClipboard {
            clipboardPanel.reload(hasFullAccess: hasFullAccess, background: palette.drawerBackground, isLight: isResolvedLightUI)
        }
        view.layoutIfNeeded()
        inputView?.superview?.layoutIfNeeded()
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        Self.isHostResignedOrBackgrounded = false
        inputView?.allowsSelfSizing = true
        settings = store.loadSettings()
        syncClipboardIfNeeded()
        predictor.reloadMemory()
        let isDark = resolvedDarkAppearance
        applyExtensionInterfaceStyleOverride()
        lastObservedForcedDark = isDark
        palette = Palette.make(for: settings.theme, forcedDark: isDark)
        lastObservedKeyboardType = nil
        userManuallyExitedNumberPad = false
        syncKeyboardTypeIfNeeded()
        updateDesiredHeight()
        updateAutoShiftState()
        refreshAllKeysAndTheme()
        prepareHaptics()
    }

    private func cancelPendingAppearanceSyncs() {
        appearanceSyncWorkItems.forEach { $0.cancel() }
        appearanceSyncWorkItems.removeAll(keepingCapacity: true)
    }

    private func schedulePostAppearAppearanceSyncs() {
        cancelPendingAppearanceSyncs()
        // Host apps like Gemini/Chrome/WebKit can deliver `keyboardAppearance` or remote window traits 40-320ms after XPC window attach
        for delay in [0.0, 0.04, 0.14, 0.32] {
            let item = DispatchWorkItem { [weak self] in
                guard let self, !Self.isHostResignedOrBackgrounded else { return }
                self.syncSystemAppearanceIfNeeded()
            }
            appearanceSyncWorkItems.append(item)
            if delay == 0.0 {
                DispatchQueue.main.async(execute: item)
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
            }
        }
    }

    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        attachWindowTraitObserverIfNeeded()
        // Re-sync appearance once the XPC remote window & host keyboardAppearance finish attaching
        syncSystemAppearanceIfNeeded(force: true)
        schedulePostAppearAppearanceSyncs()
        // Force host XPC platter to commit full self-sizing height on cold first open
        let targetH = desiredTotalHeight()
        preferredContentSize = CGSize(width: 0, height: targetH)
        canvasHeightConstraint?.constant = targetH
        view.setNeedsUpdateConstraints()
        view.updateConstraintsIfNeeded()
        view.setNeedsLayout()
    }

    public override func updateViewConstraints() {
        super.updateViewConstraints()
        let targetH = desiredTotalHeight()
        canvasHeightConstraint?.constant = targetH
        preferredContentSize = CGSize(width: 0, height: targetH)
    }

    public override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        predictionWorkItem?.cancel()
        predictor.flushIfNeeded(force: true)
        cancelAllCharTouches()
        stopDeleteTimer()
        stopLongPressTimer()
        stopSpaceTrackpadTimer()
        stopClipboardWatchTimer()
        cancelPendingAppearanceSyncs()
        swipeTrailView.clearImmediately()
        keyCallout.hide()
        StableKeySoundEngine.shared.deactivateSession()
    }

    public override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        keyCallout.hide()
    }

    public override func selectionDidChange(_ textInput: UITextInput?) {
        super.selectionDidChange(textInput)
        if isTrackpadMode,
           let snap = trackpadVirtualSnapshot,
           (ProcessInfo.processInfo.systemUptime - snap.updatedAt) > 0.045 {
            // Host app committed XPC cursor move -> allow fresh surrounding paragraphs to stream in
            trackpadVirtualSnapshot = nil
        }
        syncSystemAppearanceIfNeeded()
        checkExternalPasteboardChangeIfNeeded()
        schedulePredictionsRefresh()
    }

    public override func textWillChange(_ textInput: UITextInput?) {
        super.textWillChange(textInput)
        syncSystemAppearanceIfNeeded()
    }

    public override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        checkExternalPasteboardChangeIfNeeded()
        lastSimulatedContext = nil
        if textDocumentProxy.documentContextBeforeInput != lastAutoSpaceContext?.text {
            lastAutoSpaceContext = nil
        }
        didJustInsertDoubleSpacePeriod = false
        if let swiped = lastCommittedSwipeWord,
           textDocumentProxy.documentContextBeforeInput?.hasSuffix(swiped) == true {
            // Keep swipe alternates visible right after insertText triggers textDidChange
        } else {
            pendingSwipeAlternates = nil
            lastCommittedSwipeWord = nil
        }
        if let undo = lastAutoCorrection,
           textDocumentProxy.documentContextBeforeInput?.hasSuffix(undo.insertedReplacement) != true {
            lastAutoCorrection = nil
        }
        if let cycled = lastCaseCycledText,
           textDocumentProxy.documentContextBeforeInput?.hasSuffix(cycled) != true {
            lastCaseCycledText = nil
        }
        syncSystemAppearanceIfNeeded()
        syncKeyboardTypeIfNeeded()
        updateAutoShiftState()
        updateReturnKeyAppearance()
        schedulePredictionsRefresh()
    }

    private func syncSystemAppearanceIfNeeded(force: Bool = false) {
        if Self.isHostResignedOrBackgrounded && settings.appearanceMode == .system {
            return
        }
        let isDark = resolvedDarkAppearance
        applyExtensionInterfaceStyleOverride()
        guard force || lastObservedForcedDark != isDark else { return }
        lastObservedForcedDark = isDark
        palette = Palette.make(for: settings.theme, forcedDark: isDark)
        refreshAllKeysAndTheme()
        if isShowingClipboard {
            clipboardPanel.reload(hasFullAccess: hasFullAccess, background: palette.drawerBackground, isLight: !isDark)
        }
    }

    public override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: { _ in
            self.updateDesiredHeight(forWidth: size.width)
            self.view.layoutIfNeeded()
        })
    }

    // MARK: - Build UI

    private func buildHierarchy() {
        guard let hostView = view else { return }
        hostView.isMultipleTouchEnabled = true

        canvasView.translatesAutoresizingMaskIntoConstraints = false
        canvasView.isMultipleTouchEnabled = true
        canvasView.clipsToBounds = false
        canvasView.onWindowAttachmentChanged = { [weak self] window in
            self?.handleCanvasWindowAttachmentChanged(window)
        }
        hostView.addSubview(canvasView)

        let hc = canvasView.heightAnchor.constraint(equalToConstant: desiredTotalHeight())
        hc.priority = UILayoutPriority(999)
        NSLayoutConstraint.activate([
            canvasView.leadingAnchor.constraint(equalTo: hostView.leadingAnchor),
            canvasView.trailingAnchor.constraint(equalTo: hostView.trailingAnchor),
            canvasView.topAnchor.constraint(equalTo: hostView.topAnchor),
            canvasView.bottomAnchor.constraint(equalTo: hostView.bottomAnchor),
            hc
        ])
        canvasHeightConstraint = hc

        // Top Bar: [ Pano | Dismiss Keyboard | Prediction 1 | Prediction 2 ]
        slot1Control.accessibilityLabel = "Pano"
        slot1Control.addTarget(self, action: #selector(handleSlot1Tap), for: .touchUpInside)
        dismissKeyboardControl.accessibilityLabel = "Klavyeyi Kapat"
        dismissKeyboardControl.addTarget(self, action: #selector(handleDismissKeyboardTap), for: .touchUpInside)
        slot2Control.addTarget(self, action: #selector(handleSlot2Tap), for: .touchUpInside)
        slot3PanoControl.addTarget(self, action: #selector(handleSlot3Tap), for: .touchUpInside)
        slot4SelectionControl.addTarget(self, action: #selector(handleSlot4SelectionTap), for: .touchUpInside)
        slot4SelectionControl.isHidden = true
        divider3.isHidden = true

        topBar.isMultipleTouchEnabled = true
        topBar.addSubview(slot1Control)
        topBar.addSubview(dismissKeyboardControl)
        topBar.addSubview(slot2Control)
        topBar.addSubview(slot3PanoControl)
        topBar.addSubview(slot4SelectionControl)
        topBar.addSubview(divider0)
        topBar.addSubview(divider1)
        topBar.addSubview(divider2)
        topBar.addSubview(divider3)
        canvasView.addSubview(topBar)

        keyGridContainer.isMultipleTouchEnabled = true
        keyGridContainer.onTouchesBegan = { [weak self] touches, event in
            self?.handleGridTouchesBegan(touches, with: event)
        }
        keyGridContainer.onTouchesMoved = { [weak self] touches, event in
            self?.handleGridTouchesMoved(touches, with: event)
        }
        keyGridContainer.onTouchesEnded = { [weak self] touches, event in
            self?.handleGridTouchesEnded(touches, with: event)
        }
        keyGridContainer.onTouchesCancelled = { [weak self] touches, event in
            self?.handleGridTouchesCancelled(touches, with: event)
        }
        canvasView.addSubview(keyGridContainer)

        // Character & Number Pools
        numberButtons = (0..<10).map { _ in makeCharButton(fontSize: 17, weight: .medium) }
        row1Buttons = (0..<12).map { _ in makeCharButton(fontSize: 21, weight: .medium) }
        row2Buttons = (0..<11).map { _ in makeCharButton(fontSize: 21, weight: .medium) }
        row3CharButtons = (0..<9).map { _ in makeCharButton(fontSize: 21, weight: .medium) }

        (numberButtons + row1Buttons + row2Buttons + row3CharButtons).forEach {
            keyGridContainer.addSubview($0)
        }

        // Row 3 Side Keys
        shiftOrSecondaryButton.font = .systemFont(ofSize: 15, weight: .semibold)
        shiftOrSecondaryButton.addTarget(self, action: #selector(handleShiftOrSecondaryTap), for: .touchDown)
        shiftOrSecondaryButton.addTarget(self, action: #selector(handleControlPressUp(_:)), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        keyGridContainer.addSubview(shiftOrSecondaryButton)

        deleteButton.setSymbol("delete.left", pointSize: 18, weight: .medium)
        deleteButton.addTarget(self, action: #selector(handleDeleteDown), for: .touchDown)
        deleteButton.addTarget(self, action: #selector(handleDeleteUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        let deletePan = UIPanGestureRecognizer(target: self, action: #selector(handleDeletePan(_:)))
        deletePan.cancelsTouchesInView = false
        deleteButton.addGestureRecognizer(deletePan)
        keyGridContainer.addSubview(deleteButton)

        // Row 4: [ 123 ] [ Spacebar ] [ Return ] — 123 supports both tap & hold-and-slide punctuation pick
        modeButton.font = .systemFont(ofSize: 16, weight: .semibold)
        modeButton.addTarget(self, action: #selector(handleModeTouchDown(_:forEvent:)), for: .touchDown)
        modeButton.addTarget(self, action: #selector(handleModeTouchDrag(_:forEvent:)), for: [.touchDragInside, .touchDragOutside, .touchDragEnter, .touchDragExit])
        modeButton.addTarget(self, action: #selector(handleModeTouchUp(_:forEvent:)), for: [.touchUpInside, .touchUpOutside])
        modeButton.addTarget(self, action: #selector(handleModeTouchCancel(_:)), for: .touchCancel)
        keyGridContainer.addSubview(modeButton)

        // App Store Review Guideline 4.4.1: shown automatically on Home-button / iPad compat devices when needsInputModeSwitchKey == true
        globeButton.setSymbol("globe", pointSize: 18, weight: .regular)
        globeButton.accessibilityLabel = "Sonraki Klavye"
        globeButton.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
        globeButton.isHidden = true
        keyGridContainer.addSubview(globeButton)

        secondBottomButton.font = .systemFont(ofSize: 16, weight: .regular)
        secondBottomButton.addTarget(self, action: #selector(handleControlPressDown(_:)), for: .touchDown)
        secondBottomButton.addTarget(self, action: #selector(handleControlPressUp(_:)), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        secondBottomButton.addTarget(self, action: #selector(handleContextQuickKeyTap(_:)), for: .touchUpInside)
        keyGridContainer.addSubview(secondBottomButton)

        contextRightButton.font = .systemFont(ofSize: 14.5, weight: .medium)
        contextRightButton.addTarget(self, action: #selector(handleControlPressDown(_:)), for: .touchDown)
        contextRightButton.addTarget(self, action: #selector(handleControlPressUp(_:)), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        contextRightButton.addTarget(self, action: #selector(handleContextQuickKeyTap(_:)), for: .touchUpInside)
        let ctxRightLP = UILongPressGestureRecognizer(target: self, action: #selector(handleContextRightLongPress(_:)))
        ctxRightLP.minimumPressDuration = 0.28
        contextRightButton.addGestureRecognizer(ctxRightLP)
        keyGridContainer.addSubview(contextRightButton)

        spaceButton.text = nil
        spaceButton.font = .systemFont(ofSize: 14, weight: .medium)
        spaceButton.addTarget(self, action: #selector(handleSpaceDown), for: .touchDown)
        spaceButton.addTarget(self, action: #selector(handleSpaceUpInside), for: .touchUpInside)
        spaceButton.addTarget(self, action: #selector(handleSpaceUpOutside(_:forEvent:)), for: .touchUpOutside)
        spaceButton.addTarget(self, action: #selector(handleSpaceCancel), for: .touchCancel)

        spaceCornerBadge.text = "TR"
        spaceCornerBadge.font = .systemFont(ofSize: 10.5, weight: .bold)
        spaceCornerBadge.textAlignment = .right
        spaceCornerBadge.isUserInteractionEnabled = false
        spaceButton.addSubview(spaceCornerBadge)

        let pan = UIPanGestureRecognizer(target: self, action: #selector(handleSpacePan(_:)))
        pan.cancelsTouchesInView = false
        spaceButton.addGestureRecognizer(pan)
        keyGridContainer.addSubview(spaceButton)

        returnButton.font = .systemFont(ofSize: 16, weight: .semibold)
        returnButton.addTarget(self, action: #selector(handleReturnTap), for: .touchUpInside)
        returnButton.addTarget(self, action: #selector(handleReturnUpOutside(_:forEvent:)), for: .touchUpOutside)
        returnButton.addTarget(self, action: #selector(handleControlPressDown(_:)), for: .touchDown)
        returnButton.addTarget(self, action: #selector(handleControlPressUp(_:)), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        let rightOneHandLP = UILongPressGestureRecognizer(target: self, action: #selector(handleRightOneHandLongPress(_:)))
        rightOneHandLP.minimumPressDuration = 0.38
        returnButton.addGestureRecognizer(rightOneHandLP)
        keyGridContainer.addSubview(returnButton)

        // One-Handed Mode Sidebar
        oneHandSidebar.isHidden = true
        oneHandExpandControl.addTarget(self, action: #selector(handleOneHandExpand), for: .touchUpInside)
        oneHandSwapControl.addTarget(self, action: #selector(handleOneHandSwapSide), for: .touchUpInside)
        oneHandSidebar.addSubview(oneHandExpandControl)
        oneHandSidebar.addSubview(oneHandSwapControl)
        canvasView.addSubview(oneHandSidebar)

        // Clipboard Drawer
        clipboardPanel.isHidden = true
        clipboardPanel.onBackToKeyboard = { [weak self] in
            self?.setClipboardVisible(false)
        }
        clipboardPanel.onSelectClip = { [weak self] clip in
            guard let self else { return }
            self.triggerHaptic()
            self.playClickIfEnabled()
            self.isManualShiftActive = false
            self.didJustInsertDoubleSpacePeriod = false
            let sim = (self.currentBeforeContext() ?? "") + clip.text
            self.textDocumentProxy.insertText(clip.text)
            self.recordSimulatedContext(sim)
            self.setClipboardVisible(false)
            self.updateAutoShiftState(overrideContext: sim)
        }
        clipboardPanel.onPasteCustomText = { [weak self] raw in
            guard let self else { return }
            self.triggerHaptic()
            self.playClickIfEnabled()
            self.isManualShiftActive = false
            self.didJustInsertDoubleSpacePeriod = false
            let sim = (self.currentBeforeContext() ?? "") + raw
            self.textDocumentProxy.insertText(raw)
            self.recordSimulatedContext(sim)
            self.setClipboardVisible(false)
            self.updateAutoShiftState(overrideContext: sim)
        }
        clipboardPanel.onPinCurrentSelectionOrClipboard = { [weak self] in
            self?.pinSelectionOrPasteboard()
        }
        clipboardPanel.onItemsChanged = { [weak self] in
            self?.refreshPredictionsBar()
        }
        canvasView.addSubview(clipboardPanel)

        swipeTrailView.isUserInteractionEnabled = false
        keyGridContainer.addSubview(swipeTrailView)

        keyCallout.isHidden = true
        canvasView.addSubview(keyCallout)
    }

    private func makeCharButton(fontSize: CGFloat, weight: UIFont.Weight) -> KeyControl {
        let btn = KeyControl(kind: .character)
        btn.font = .systemFont(ofSize: fontSize, weight: weight)
        btn.showsCallout = true
        // Disable per-button UIControl tracking so TouchForwardingGridView handles 100% of multi-touch & gap hits directly
        btn.isUserInteractionEnabled = false
        return btn
    }

    // MARK: - 1:1 Pixel-Exact iOS 27 Geometry

    private func activeTopBarHeight(forWidth explicitWidth: CGFloat? = nil) -> CGFloat {
        let screenW = UIScreen.main.bounds.width
        let currentW = explicitWidth ?? (view.bounds.width > 0 ? view.bounds.width : screenW)
        return currentW > 500 ? 30 : 35
    }

    private func desiredKeyAreaHeight(forWidth explicitWidth: CGFloat? = nil) -> CGFloat {
        let screenBounds = UIScreen.main.bounds
        let currentW = explicitWidth ?? (view.bounds.width > 0 ? view.bounds.width : screenBounds.width)
        let isLandscape = currentW > 500
        var baseH = isLandscape
            ? settings.heightPreset.landscapeKeyAreaHeight
            : settings.heightPreset.portraitKeyAreaHeight
        baseH += isLandscape ? CGFloat(settings.heightOffset) * 0.65 : CGFloat(settings.heightOffset)
        // Keep comfortable proportions on short-screen devices (iPhone SE 667pt & iPad compatibility mode 480pt)
        let maxScreenDim = max(screenBounds.width, screenBounds.height)
        if !isLandscape && maxScreenDim <= 700 {
            baseH -= 14
        }
        // Keep outer capsule height rock-steady across ABC <-> 123 <-> #+= <-> ±∞ transitions
        let hasTopDigitRow = (page != .numberPad) && settings.showNumberRow
        let deduction: CGFloat = (page == .numberPad) ? (isLandscape ? 14 : 22) : (hasTopDigitRow ? 0 : (isLandscape ? 26 : 38))
        return max(136, min(308, baseH - deduction))
    }

    private func desiredTotalHeight(forWidth explicitWidth: CGFloat? = nil) -> CGFloat {
        activeTopBarHeight(forWidth: explicitWidth) + desiredKeyAreaHeight(forWidth: explicitWidth)
    }

    private func updateDesiredHeight(forWidth explicitWidth: CGFloat? = nil) {
        let targetH = desiredTotalHeight(forWidth: explicitWidth)
        canvasHeightConstraint?.constant = targetH
        preferredContentSize = CGSize(width: 0, height: targetH)
        inputView?.invalidateIntrinsicContentSize()
        view.setNeedsUpdateConstraints()
        view.setNeedsLayout()
    }

    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        attachWindowTraitObserverIfNeeded()
        syncSystemAppearanceIfNeeded()
        let w = view.bounds.width > 0 ? view.bounds.width : canvasView.bounds.width
        let hostH = view.bounds.height > 0 ? view.bounds.height : canvasView.bounds.height
        guard w > 40, hostH > 40 else { return }

        let effectiveH = min(hostH, 355)
        let isLandscape = w > 500
        let barH = activeTopBarHeight(forWidth: w)

        // Landscape safe-area protection (Dynamic Island / notch) + Portrait One-Handed docking (skipped on <=345pt iPad compat where width is already one-thumb size)
        let isPortraitOneHanded = (!isLandscape && w > 345 && settings.oneHandedMode != .off)
        let activeW: CGFloat
        let activeX: CGFloat
        if isLandscape {
            let safeInset = max(0, max(view.safeAreaInsets.left, view.safeAreaInsets.right) - 4)
            activeW = max(320, w - safeInset * 2)
            activeX = (w - activeW) / 2
        } else if isPortraitOneHanded {
            activeW = round(w * 0.82)
            activeX = (settings.oneHandedMode == .right) ? (w - activeW) : 0
        } else {
            activeW = w
            activeX = 0
        }

        topBar.frame = CGRect(x: activeX, y: 0, width: activeW, height: barH)
        layoutTopBarSlots()

        let contentH = max(112, effectiveH - barH)
        let contentFrame = CGRect(x: activeX, y: barH, width: activeW, height: contentH)
        keyGridContainer.frame = contentFrame
        swipeTrailView.frame = keyGridContainer.bounds
        clipboardPanel.frame = contentFrame

        oneHandSidebar.isHidden = !isPortraitOneHanded
        if isPortraitOneHanded {
            let gutterW = w - activeW
            let gutterX: CGFloat = (settings.oneHandedMode == .right) ? 0 : activeW
            oneHandSidebar.frame = CGRect(x: gutterX, y: barH, width: gutterW, height: contentH)
            let btnSize = min(42, max(30, gutterW - 12))
            let bx = (gutterW - btnSize) / 2
            let centerY = contentH / 2
            oneHandExpandControl.frame = CGRect(x: bx, y: centerY - btnSize - 8, width: btnSize, height: btnSize)
            oneHandSwapControl.frame = CGRect(x: bx, y: centerY + 8, width: btnSize, height: btnSize)
        }

        layoutKeys(in: contentFrame.size)
    }

    private func layoutKeys(in size: CGSize) {
        let w = size.width
        let h = size.height
        guard w > 40, h > 100, numberButtons.count == 10, row1Buttons.count >= 2 else { return }

        // Adaptive margins & gaps across iPad compat (320pt), SE/mini (375pt), Standard/17 (390-402pt), Pro Max (440pt), and Landscape (>500pt)
        let isLandscape = w > 500
        let sideMargin: CGFloat
        let colGap: CGFloat
        if w <= 345 {
            sideMargin = 4.0
            colGap = 4.2
        } else if w <= 382 {
            sideMargin = 5.0
            colGap = 5.4
        } else if w <= 420 {
            sideMargin = 7.0
            colGap = 6.5
        } else if !isLandscape {
            sideMargin = 7.5
            colGap = 7.0
        } else {
            sideMargin = 8.0
            colGap = 7.0
        }
        let topPad: CGFloat = isLandscape ? 2.5 : 4.0
        let bottomPad: CGFloat = 0.0 // Flush against inputView bottom edge to minimize gap above system Emoji/Mic bar

        if page == .numberPad {
            let npRowGap: CGFloat = isLandscape ? 6.0 : 8.0
            let npColGap: CGFloat = isLandscape ? 8.0 : 7.0
            let npRowH = max(28.0, floor((h - topPad - bottomPad - npRowGap * 3.0) / 4.0))
            let actualRowGap = max(4.0, (h - topPad - bottomPad - npRowH * 4.0) / 3.0)
            let rightColW = min(104.0, max(64.0, round((w - sideMargin * 2 - npColGap * 3.0) * 0.23)))
            let digitW = (w - sideMargin * 2 - rightColW - npColGap * 3.0) / 3.0
            currentKeyPitch = digitW + npColGap

            // 1..9 in rows 0..2, cols 0..2
            for idx in 0..<9 {
                let r = idx / 3
                let c = idx % 3
                let x = sideMargin + CGFloat(c) * (digitW + npColGap)
                let ry = topPad + CGFloat(r) * (npRowH + actualRowGap)
                numberButtons[idx].isHidden = false
                numberButtons[idx].frame = CGRect(x: x, y: ry, width: digitW, height: npRowH)
            }
            // Row 3: [ row1Buttons[0] (, / +) ] [ numberButtons[9] (0) ] [ row1Buttons[1] (. / #) ]
            let r3Y = topPad + 3.0 * (npRowH + actualRowGap)
            row1Buttons[0].isHidden = false
            row1Buttons[0].frame = CGRect(x: sideMargin, y: r3Y, width: digitW, height: npRowH)
            numberButtons[9].isHidden = false
            numberButtons[9].frame = CGRect(x: sideMargin + digitW + npColGap, y: r3Y, width: digitW, height: npRowH)
            row1Buttons[1].isHidden = false
            row1Buttons[1].frame = CGRect(x: sideMargin + 2.0 * (digitW + npColGap), y: r3Y, width: digitW, height: npRowH)

            for i in 2..<row1Buttons.count { row1Buttons[i].isHidden = true }
            row2Buttons.forEach { $0.isHidden = true }
            row3CharButtons.forEach { $0.isHidden = true }
            shiftOrSecondaryButton.isHidden = true
            secondBottomButton.isHidden = true
            contextRightButton.isHidden = true

            // Right Action Column: [ Delete ] [ Space ] [ ABC ] [ Return ]
            let actionX = w - sideMargin - rightColW
            deleteButton.isHidden = false
            deleteButton.frame = CGRect(x: actionX, y: topPad, width: rightColW, height: npRowH)
            spaceButton.isHidden = false
            spaceButton.frame = CGRect(x: actionX, y: topPad + (npRowH + actualRowGap), width: rightColW, height: npRowH)
            spaceCornerBadge.isHidden = true
            modeButton.isHidden = false
            let modeRowY = topPad + 2.0 * (npRowH + actualRowGap)
            if needsInputModeSwitchKey {
                let halfW = floor((rightColW - npColGap) / 2.0)
                modeButton.frame = CGRect(x: actionX, y: modeRowY, width: halfW, height: npRowH)
                globeButton.isHidden = false
                globeButton.frame = CGRect(x: actionX + halfW + npColGap, y: modeRowY, width: rightColW - halfW - npColGap, height: npRowH)
            } else {
                globeButton.isHidden = true
                modeButton.frame = CGRect(x: actionX, y: modeRowY, width: rightColW, height: npRowH)
            }
            returnButton.isHidden = false
            returnButton.frame = CGRect(x: actionX, y: r3Y, width: rightColW, height: npRowH)
            return
        }

        shiftOrSecondaryButton.isHidden = false
        spaceCornerBadge.isHidden = isTrackpadMode

        // Native iOS `123`, `#+=` and `±∞` pages always use 4 generous rows (3 symbol rows + 1 bottom row)
        let showNumRow = (page == .letters) && settings.showNumberRow
        let baseRowGap: CGFloat = isLandscape
            ? (showNumRow ? 5.2 : 7.0)
            : (showNumRow ? 8.5 : 11.0)
        let totalRows = showNumRow ? 5 : 4

        let usableH = max(92, h - topPad - bottomPad - CGFloat(totalRows - 1) * baseRowGap)
        let numRowH: CGFloat = showNumRow ? min(isLandscape ? 27 : 36, round(usableH * 0.178)) : 0
        let rawMainH = showNumRow
            ? floor((usableH - numRowH) / 4.0)
            : floor(usableH / 4.0)
        let mainRowH = min(showNumRow ? 46 : 50, max(23, rawMainH))
        // Absorb any sub-pixel floor remainder into rowGap so Row 4 sits 100% flush at y == h
        let usedRowsH = numRowH + mainRowH * 4.0
        let rowGap = max(3.5, (h - topPad - bottomPad - usedRowsH) / CGFloat(totalRows - 1))

        let charKeyW = (w - sideMargin * 2 - colGap * 11.0) / 12.0
        let pitch = charKeyW + colGap
        currentKeyPitch = pitch
        let row2Left = sideMargin + pitch * 0.5

        var y = topPad

        // Row 0: Fixed Numbers 1-0
        for (idx, btn) in numberButtons.enumerated() {
            btn.isHidden = !showNumRow
            if showNumRow {
                let count = CGFloat(numberButtons.count)
                let numW = (w - sideMargin * 2 - colGap * (count - 1)) / count
                let x = sideMargin + CGFloat(idx) * (numW + colGap)
                btn.frame = CGRect(x: x, y: y, width: numW, height: numRowH)
            }
        }
        if showNumRow {
            y += numRowH + rowGap
        }

        // Row 1: letters (12 keys) or symbols (10 keys)
        let symGap: CGFloat = isLandscape ? 6.0 : 6.0
        let activeRow1 = row1Buttons.filter { !$0.isHidden }
        if activeRow1.count == 12 {
            for (idx, btn) in activeRow1.enumerated() {
                let x = sideMargin + CGFloat(idx) * pitch
                btn.frame = CGRect(x: x, y: y, width: charKeyW, height: mainRowH)
            }
        } else if !activeRow1.isEmpty {
            let count = CGFloat(activeRow1.count)
            let symW = (w - sideMargin * 2 - symGap * (count - 1)) / count
            for (idx, btn) in activeRow1.enumerated() {
                let x = sideMargin + CGFloat(idx) * (symW + symGap)
                btn.frame = CGRect(x: x, y: y, width: symW, height: mainRowH)
            }
        }
        y += mainRowH + rowGap

        // Row 2: letters (11 keys centered on half-pitch) or symbols (10 keys full width)
        let activeRow2 = row2Buttons.filter { !$0.isHidden }
        if activeRow2.count == 11 {
            for (idx, btn) in activeRow2.enumerated() {
                let x = row2Left + CGFloat(idx) * pitch
                btn.frame = CGRect(x: x, y: y, width: charKeyW, height: mainRowH)
            }
        } else if !activeRow2.isEmpty {
            let count = CGFloat(activeRow2.count)
            let symW = (w - sideMargin * 2 - symGap * (count - 1)) / count
            for (idx, btn) in activeRow2.enumerated() {
                let x = sideMargin + CGFloat(idx) * (symW + symGap)
                btn.frame = CGRect(x: x, y: y, width: symW, height: mainRowH)
            }
        }
        y += mainRowH + rowGap

        // Row 3: Shift/#+=/123 + Z..Ç (9 letters) or 5 wide iOS punctuation keys (. , ? ! ') + Delete
        let shiftRightEdge = row2Left + charKeyW
        let sideKeyW = shiftRightEdge - sideMargin
        let deleteLeftEdge = row2Left + 10.0 * pitch

        shiftOrSecondaryButton.frame = CGRect(x: sideMargin, y: y, width: sideKeyW, height: mainRowH)
        deleteButton.frame = CGRect(x: deleteLeftEdge, y: y, width: (w - sideMargin) - deleteLeftEdge, height: mainRowH)

        let activeRow3 = row3CharButtons.filter { !$0.isHidden }
        if activeRow3.count == 9 {
            for (idx, btn) in activeRow3.enumerated() {
                let x = row2Left + CGFloat(idx + 1) * pitch
                btn.frame = CGRect(x: x, y: y, width: charKeyW, height: mainRowH)
            }
        } else if !activeRow3.isEmpty {
            let sideInsetGap: CGFloat = (activeRow3.count == 5 && w >= 340) ? 10.0 : symGap
            let innerLeft = shiftOrSecondaryButton.frame.maxX + sideInsetGap
            let innerRight = deleteButton.frame.minX - sideInsetGap
            let count = CGFloat(activeRow3.count)
            let symW = (innerRight - innerLeft - symGap * (count - 1)) / count
            for (idx, btn) in activeRow3.enumerated() {
                let x = innerLeft + CGFloat(idx) * (symW + symGap)
                btn.frame = CGRect(x: x, y: y, width: symW, height: mainRowH)
            }
        }
        y += mainRowH + rowGap

        // Row 4: [ 123 ] [ 🌐 if needsInputModeSwitchKey ] [ (@ / ±∞ optional) ] [ Spacebar ] [ (.com / # optional) ] [ Return ]
        let returnLeft = sideMargin + 9.0 * pitch // aligns with P's left edge
        let returnW = (w - sideMargin) - returnLeft
        let showGlobe = needsInputModeSwitchKey
        globeButton.isHidden = !showGlobe
        let hasLeftQuick = !secondBottomButton.isHidden
        let showRightQuick = !contextRightButton.isHidden && w >= 340
        let hasAnyQuick = showGlobe || hasLeftQuick || showRightQuick

        let modeW: CGFloat = hasAnyQuick
            ? min(returnW, max(44, round(w * 0.155)))
            : min(returnW, min(round(w * 0.215), round(sideKeyW + pitch * 1.18)))
        modeButton.frame = CGRect(x: sideMargin, y: y, width: modeW, height: mainRowH)
        returnButton.frame = CGRect(x: returnLeft, y: y, width: returnW, height: mainRowH)

        var spaceLeft = modeButton.frame.maxX + colGap
        var spaceRight = returnButton.frame.minX - colGap

        if showGlobe {
            let globeW: CGFloat = w < 360 ? 34 : 40
            globeButton.frame = CGRect(x: spaceLeft, y: y, width: globeW, height: mainRowH)
            spaceLeft = globeButton.frame.maxX + colGap
        }

        if hasLeftQuick {
            let isExtraSymbolPageBtn = (page == .symbols2 || page == .symbols3)
            let leftQuickW: CGFloat = isExtraSymbolPageBtn ? (w < 360 ? 40 : 44) : (w < 360 ? 31 : 35)
            secondBottomButton.frame = CGRect(x: spaceLeft, y: y, width: leftQuickW, height: mainRowH)
            spaceLeft = secondBottomButton.frame.maxX + colGap
        }
        if showRightQuick {
            let rightQuickW: CGFloat = (contextRightButton.keyValue?.count ?? 1) > 1 ? (w < 380 ? 42 : 46) : 35
            contextRightButton.frame = CGRect(x: spaceRight - rightQuickW, y: y, width: rightQuickW, height: mainRowH)
            spaceRight = contextRightButton.frame.minX - colGap
        } else if !contextRightButton.isHidden {
            contextRightButton.frame = .zero
        }

        let spaceW = max(62, spaceRight - spaceLeft)
        spaceButton.frame = CGRect(x: spaceLeft, y: y, width: spaceW, height: mainRowH)
        spaceCornerBadge.frame = CGRect(x: spaceW - 24, y: mainRowH - 16, width: 18, height: 13)

        // Update letter centers for Swipe-to-Type decoder whenever on Turkish Q letters page
        if page == .letters {
            var centerMap: [String: CGPoint] = [:]
            centerMap.reserveCapacity(32)
            for (i, ch) in trRow1.enumerated() where i < row1Buttons.count {
                centerMap[ch] = row1Buttons[i].center
            }
            for (i, ch) in trRow2.enumerated() where i < row2Buttons.count {
                centerMap[ch] = row2Buttons[i].center
            }
            for (i, ch) in trRow3.enumerated() where i < row3CharButtons.count {
                centerMap[ch] = row3CharButtons[i].center
            }
            swipeDecoder.updateKeyLayout(centerMap, pitch: pitch)
        }
    }

    // MARK: - Refresh Keys & Theme

    private func refreshAllKeysAndTheme() {
        if let hostView = view {
            hostView.isOpaque = false
            hostView.backgroundColor = .clear
        }

        canvasView.isOpaque = false
        canvasView.backgroundColor = .clear
        topBar.backgroundColor = .clear
        // Tiny alpha=0.015 keeps 100% seamless Liquid Glass look while preventing iOS BackBoardd from dropping inter-key gap touches
        keyGridContainer.backgroundColor = UIColor(white: 0.5, alpha: 0.015)

        divider0.backgroundColor = palette.dividerColor
        divider1.backgroundColor = palette.dividerColor
        divider2.backgroundColor = palette.dividerColor
        divider3.backgroundColor = palette.dividerColor

        refreshPredictionsBar()

        switch page {
        case .letters:
            let showHints = settings.longPressSymbols && settings.showSymbolHints
            for (i, ch) in numberChars.enumerated() {
                let btn = numberButtons[i]
                btn.keyValue = ch
                btn.text = ch
                if settings.longPressSymbols {
                    var numOpts = [numberAlts[i]]
                    if ch == "0" { numOpts.append("°") }
                    btn.alternateValues = numOpts
                } else {
                    btn.alternateValues = (ch == "0") ? ["°"] : []
                }
                btn.showsSecondaryHint = showHints
                btn.hintColor = palette.textPrimary.withAlphaComponent(0.36)
                btn.font = .systemFont(ofSize: 17, weight: .medium)
                styleCharacterKey(btn)
            }
            let upper = (shiftMode != .lower)
            let letterFont: UIFont = upper
                ? .systemFont(ofSize: 21, weight: .medium)
                : .systemFont(ofSize: 22, weight: .regular)
            (row1Buttons + row2Buttons + row3CharButtons).forEach { $0.font = letterFont }

            applyLetterRowStrings(trRow1, punctAlts: trRow1Alt, showHints: showHints, to: row1Buttons, uppercaseTR: upper)
            applyLetterRowStrings(trRow2, punctAlts: trRow2Alt, showHints: showHints, to: row2Buttons, uppercaseTR: upper)
            applyLetterRowStrings(trRow3, punctAlts: trRow3Alt, showHints: showHints, to: row3CharButtons, uppercaseTR: upper)

            shiftOrSecondaryButton.text = nil
            switch shiftMode {
            case .lower:
                shiftOrSecondaryButton.setSymbol("shift", pointSize: 18, weight: .semibold)
                styleSpecialKey(shiftOrSecondaryButton, invertedCapsLock: false)
            case .shifted:
                // Matches native iOS 27 screenshot: solid white arrow on the same translucent keycap!
                shiftOrSecondaryButton.setSymbol("shift.fill", pointSize: 18, weight: .semibold)
                styleSpecialKey(shiftOrSecondaryButton, invertedCapsLock: false)
            case .capsLock:
                shiftOrSecondaryButton.setSymbol("capslock.fill", pointSize: 18, weight: .semibold)
                styleSpecialKey(shiftOrSecondaryButton, invertedCapsLock: true)
            }
            modeButton.text = "123"

        case .symbols1:
            numberButtons.forEach { $0.isHidden = true }
            row1Buttons.forEach { $0.font = .systemFont(ofSize: 21.5, weight: .regular) }
            row2Buttons.forEach { $0.font = .systemFont(ofSize: 21, weight: .regular) }
            row3CharButtons.forEach { $0.font = .systemFont(ofSize: 22, weight: .regular) }

            applySymbolRowStrings(sym1Row1, to: row1Buttons)
            applySymbolRowStrings(sym1Row2, to: row2Buttons)
            applySymbolRowStrings(sym1Row3, to: row3CharButtons)

            shiftOrSecondaryButton.clearSymbol()
            shiftOrSecondaryButton.text = "#+="
            styleSpecialKey(shiftOrSecondaryButton, invertedCapsLock: false)
            modeButton.text = "ABC"

        case .symbols2:
            numberButtons.forEach { $0.isHidden = true }
            (row1Buttons + row2Buttons).forEach { $0.font = .systemFont(ofSize: 21, weight: .regular) }
            row3CharButtons.forEach { $0.font = .systemFont(ofSize: 22, weight: .regular) }

            applySymbolRowStrings(sym2Row1, to: row1Buttons)
            applySymbolRowStrings(sym2Row2, to: row2Buttons)
            applySymbolRowStrings(sym2Row3, to: row3CharButtons)

            shiftOrSecondaryButton.clearSymbol()
            shiftOrSecondaryButton.text = "123"
            styleSpecialKey(shiftOrSecondaryButton, invertedCapsLock: false)
            modeButton.text = "ABC"

        case .symbols3:
            numberButtons.forEach { $0.isHidden = true }
            (row1Buttons + row2Buttons).forEach { $0.font = .systemFont(ofSize: 20, weight: .regular) }
            row3CharButtons.forEach { $0.font = .systemFont(ofSize: 20, weight: .regular) }

            applySymbolRowStrings(sym3Row1, to: row1Buttons)
            applySymbolRowStrings(sym3Row2, to: row2Buttons)
            applySymbolRowStrings(sym3Row3, to: row3CharButtons)

            shiftOrSecondaryButton.clearSymbol()
            shiftOrSecondaryButton.text = "#+="
            styleSpecialKey(shiftOrSecondaryButton, invertedCapsLock: false)
            modeButton.text = "ABC"

        case .numberPad:
            let digits = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
            for (i, d) in digits.enumerated() {
                let btn = numberButtons[i]
                btn.keyValue = d
                btn.text = d
                btn.showsSecondaryHint = false
                btn.alternateValues = []
                btn.font = .systemFont(ofSize: 24, weight: .regular)
                styleCharacterKey(btn)
            }
            let isPhone = (textDocumentProxy.keyboardType == .phonePad)
            let leftAux = isPhone ? "+" : ","
            let rightAux = isPhone ? "#" : "."
            row1Buttons[0].keyValue = leftAux
            row1Buttons[0].text = leftAux
            row1Buttons[0].showsSecondaryHint = true
            row1Buttons[0].alternateValues = [isPhone ? "*" : "."]
            row1Buttons[0].hintColor = palette.textPrimary.withAlphaComponent(0.36)
            row1Buttons[0].font = .systemFont(ofSize: 22, weight: .medium)
            styleCharacterKey(row1Buttons[0])

            row1Buttons[1].keyValue = rightAux
            row1Buttons[1].text = rightAux
            row1Buttons[1].showsSecondaryHint = !isPhone
            row1Buttons[1].alternateValues = isPhone ? [] : ["₺"]
            row1Buttons[1].hintColor = palette.textPrimary.withAlphaComponent(0.36)
            row1Buttons[1].font = .systemFont(ofSize: 22, weight: .medium)
            styleCharacterKey(row1Buttons[1])

            modeButton.text = "ABC"
        }

        styleSpecialKey(deleteButton, invertedCapsLock: false)
        styleSpecialKey(modeButton, invertedCapsLock: false)
        styleSpecialKey(globeButton, invertedCapsLock: false)
        updateRow4ContextKeys()

        spaceButton.text = currentSpacebarTitle
        spaceButton.font = .systemFont(ofSize: page == .numberPad ? 18 : 13.5, weight: .medium)

        spaceButton.normalColor = palette.keyNormal
        spaceButton.pressedColor = palette.keyPressed
        spaceButton.backgroundColor = palette.keyNormal
        spaceButton.foregroundColor = (page == .numberPad)
            ? palette.textSecondary
            : palette.textPrimary.withAlphaComponent(0.24)
        spaceButton.layer.borderWidth = palette.keyBorderWidth
        spaceButton.borderColor = palette.keyBorderColor
        spaceCornerBadge.textColor = palette.textPrimary.withAlphaComponent(0.42)
        applyKeycapShadow(spaceButton)

        swipeTrailView.strokeColor = palette.swipeTrail

        // Style One-Handed Sidebar buttons
        oneHandExpandControl.layer.cornerRadius = 12
        oneHandExpandControl.configure(title: nil, symbol: "arrow.up.left.and.arrow.down.right", foreground: palette.textPrimary)
        oneHandExpandControl.normalBackground = palette.keySpecial
        oneHandExpandControl.highlightedBackground = palette.keyPressed

        let swapIcon = (settings.oneHandedMode == .right) ? "chevron.left" : "chevron.right"
        oneHandSwapControl.layer.cornerRadius = 12
        oneHandSwapControl.configure(title: nil, symbol: swapIcon, foreground: palette.textPrimary)
        oneHandSwapControl.normalBackground = palette.keySpecial
        oneHandSwapControl.highlightedBackground = palette.keyPressed

        updateReturnKeyAppearance()
        view.setNeedsLayout()
    }

    private func schedulePredictionsRefresh() {
        predictionWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.updateAutoShiftState()
            self.refreshPredictionsBar()
        }
        predictionWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.015, execute: work)
    }

    private func currentBeforeContext() -> String? {
        if let sim = lastSimulatedContext,
           (ProcessInfo.processInfo.systemUptime - sim.timestamp) < 0.08 {
            return sim.text
        }
        return textDocumentProxy.documentContextBeforeInput
    }

    private func recordSimulatedContext(_ text: String) {
        lastSimulatedContext = (text, ProcessInfo.processInfo.systemUptime)
    }

    private var isSelectionStripActive: Bool {
        guard !isShowingClipboard,
              hasFullAccess,
              textDocumentProxy.isSecureTextEntry != true,
              let sel = textDocumentProxy.selectedText,
              !sel.isEmpty else { return false }
        return true
    }

    private func layoutTopBarSlots() {
        let activeW = topBar.bounds.width
        guard activeW > 40 else { return }
        let fullW = view.bounds.width > 0 ? view.bounds.width : activeW
        let isLandscape = fullW > 500
        let slotH: CGFloat = isLandscape ? 22.0 : 24.0
        let slotY: CGFloat = isLandscape ? 3.0 : 4.0
        let cornerPad: CGFloat = isLandscape ? 3.0 : 5.0
        let iconW: CGFloat = activeW < 350 ? 37.0 : 41.0
        let leftIconsEnd = cornerPad + iconW * 2.0
        let divH: CGFloat = isLandscape ? 16 : 18
        let divY = slotY + (slotH - divH) / 2

        slot1Control.frame = CGRect(x: cornerPad, y: slotY, width: iconW, height: slotH)
        dismissKeyboardControl.frame = CGRect(x: cornerPad + iconW, y: slotY, width: iconW, height: slotH)
        divider0.frame = CGRect(x: round(cornerPad + iconW), y: divY, width: 0.6, height: divH)
        divider1.frame = CGRect(x: round(leftIconsEnd), y: divY, width: 0.6, height: divH)

        let remainingW = max(120.0, activeW - leftIconsEnd - cornerPad)
        if isSelectionStripActive {
            let thirdW = remainingW / 3.0
            slot2Control.frame = CGRect(x: leftIconsEnd, y: slotY, width: thirdW, height: slotH)
            slot3PanoControl.frame = CGRect(x: leftIconsEnd + thirdW, y: slotY, width: thirdW, height: slotH)
            slot4SelectionControl.frame = CGRect(x: leftIconsEnd + thirdW * 2.0, y: slotY, width: thirdW, height: slotH)
            slot4SelectionControl.isHidden = false
            divider2.frame = CGRect(x: round(leftIconsEnd + thirdW), y: divY, width: 0.6, height: divH)
            divider3.frame = CGRect(x: round(leftIconsEnd + thirdW * 2.0), y: divY, width: 0.6, height: divH)
            divider3.isHidden = false
        } else {
            let halfW = remainingW / 2.0
            slot2Control.frame = CGRect(x: leftIconsEnd, y: slotY, width: halfW, height: slotH)
            slot3PanoControl.frame = CGRect(x: leftIconsEnd + halfW, y: slotY, width: halfW, height: slotH)
            slot4SelectionControl.isHidden = true
            divider2.frame = CGRect(x: round(leftIconsEnd + halfW), y: divY, width: 0.6, height: divH)
            divider3.isHidden = true
        }
    }

    private func refreshPredictionsBar() {
        if !Thread.isMainThread {
            DispatchQueue.main.async { [weak self] in
                self?.refreshPredictionsBar()
            }
            return
        }
        layoutTopBarSlots()
        dismissKeyboardControl.configureIcon(
            systemName: "keyboard.chevron.compact.down",
            color: palette.textPrimary.withAlphaComponent(0.82),
            pointSize: 15.5,
            weight: .medium
        )
        dismissKeyboardControl.isEnabled = true

        if isShowingClipboard {
            activeSlots = []
            middlePredictionSlot = nil
            rightPredictionSlot = nil
            slot1Control.configureIcon(systemName: "doc.on.clipboard.fill", color: palette.actionBlue, pointSize: 16.5, weight: .semibold)
            slot1Control.isEnabled = true
            let count = store.loadClips().count
            slot2Control.configure(text: count > 0 ? "Pano (\(count))" : "Pano", color: palette.textSecondary, weight: .regular)
            slot2Control.isEnabled = false
            slot3PanoControl.configure(text: "Kapat", color: palette.textSecondary, weight: .medium)
            slot3PanoControl.isEnabled = true
            return
        }

        // Left icon is Pano button
        slot1Control.configureIcon(systemName: "doc.on.clipboard", color: palette.textPrimary.withAlphaComponent(0.82), pointSize: 16.5, weight: .medium)
        slot1Control.isEnabled = true

        // Selected Text Quick Action Strip: [ Kopyala | Kes | Yapıştır ]
        if isSelectionStripActive {
            activeSlots = []
            middlePredictionSlot = nil
            rightPredictionSlot = nil
            let justCopied = ProcessInfo.processInfo.systemUptime < selectionCopiedFeedbackExpiresAt
            slot2Control.configure(
                text: justCopied ? "✓ Kopyalandı" : "Kopyala",
                color: palette.actionBlue,
                weight: .semibold,
                fontSize: 14.0
            )
            slot2Control.isEnabled = true

            slot3PanoControl.configure(
                text: "Kes",
                color: palette.textPrimary,
                weight: .medium,
                fontSize: 14.0
            )
            slot3PanoControl.isEnabled = true

            let hasClipToPaste = (UIPasteboard.general.hasStrings && !(UIPasteboard.general.string ?? "").isEmpty)
                || !store.loadClips().isEmpty
            slot4SelectionControl.configure(
                text: hasClipToPaste ? "Yapıştır" : "\"Tırnak\"",
                color: palette.textPrimary,
                weight: .medium,
                fontSize: 14.0
            )
            slot4SelectionControl.isEnabled = true
            return
        }

        if textDocumentProxy.isSecureTextEntry == true {
            lastDeletedRecovery = nil
            pendingSwipeAlternates = nil
            let otpOnly = predictor.predict(beforeInput: "").first(where: { $0.consumedOTP != nil })
            activeSlots = []
            middlePredictionSlot = otpOnly
            rightPredictionSlot = nil
            if let otpOnly {
                slot2Control.configure(text: otpOnly.display, color: palette.textPrimary, weight: .medium)
                slot2Control.isEnabled = true
            } else {
                slot2Control.configure(text: "", color: palette.textSecondary, weight: .regular)
                slot2Control.isEnabled = false
            }
            slot3PanoControl.configure(text: "", color: palette.textSecondary, weight: .regular)
            slot3PanoControl.isEnabled = false
            return
        }

        if settings.predictiveText {
            let slots = pendingSwipeAlternates ?? predictor.predict(beforeInput: currentBeforeContext())
            activeSlots = slots

            let mid: PredictionSlot? = slots.count > 1 ? slots[1] : slots.first
            let right: PredictionSlot? = {
                if slots.count > 2, !slots[2].display.isEmpty {
                    return slots[2]
                }
                if let first = slots.first, !first.display.isEmpty, first.display != mid?.display {
                    return first
                }
                return nil
            }()

            middlePredictionSlot = mid
            let activeRecovery: PredictionSlot? = {
                if let rec = lastDeletedRecovery {
                    if ProcessInfo.processInfo.systemUptime < rec.expiresAt {
                        return PredictionSlot(display: "↺ Geri Getir", insertion: rec.text, replaceCount: 0, isPrimary: false)
                    } else {
                        lastDeletedRecovery = nil
                    }
                }
                return nil
            }()
            rightPredictionSlot = activeRecovery ?? right

            if let mid, !mid.display.isEmpty {
                let color = mid.isPrimary ? palette.textPrimary : palette.textSecondary
                let weight: UIFont.Weight = mid.isPrimary ? .medium : .regular
                slot2Control.configure(text: mid.display, color: color, weight: weight)
                slot2Control.isEnabled = true
            } else {
                slot2Control.configure(text: "", color: palette.textSecondary, weight: .regular)
                slot2Control.isEnabled = false
            }

            if let right = rightPredictionSlot, !right.display.isEmpty {
                let isRecovery = (activeRecovery != nil)
                slot3PanoControl.configure(
                    text: right.display,
                    color: isRecovery ? palette.actionBlue : palette.textSecondary,
                    weight: isRecovery ? .semibold : .regular
                )
                slot3PanoControl.isEnabled = true
            } else {
                slot3PanoControl.configure(text: "", color: palette.textSecondary, weight: .regular)
                slot3PanoControl.isEnabled = false
            }
            return
        }

        // Fallback when user turns off predictive text: left Pano icon + middle & right clipboard quick slots
        activeSlots = []
        middlePredictionSlot = nil
        rightPredictionSlot = nil
        let clips = store.loadClips()
        if let c0 = clips.first {
            slot2Control.configure(text: compactClipTitle(c0), color: palette.textSecondary, weight: .regular)
            slot2Control.isEnabled = true
        } else {
            slot2Control.configure(text: "NumBoard", color: palette.textSecondary.withAlphaComponent(0.45), weight: .regular)
            slot2Control.isEnabled = false
        }
        if clips.count >= 2 {
            slot3PanoControl.configure(text: compactClipTitle(clips[1]), color: palette.textSecondary, weight: .regular)
            slot3PanoControl.isEnabled = true
        } else {
            slot3PanoControl.configure(text: "Sabitle", color: palette.textSecondary, weight: .regular)
            slot3PanoControl.isEnabled = true
        }
    }

    private func compactClipTitle(_ item: ClipItem) -> String {
        if let customTitle = item.title, !customTitle.isEmpty {
            return customTitle
        }
        let clean = item.text
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return clean.count > 14 ? String(clean.prefix(13)) + "…" : clean
    }

    private func applyLetterRowStrings(_ values: [String], punctAlts: [String], showHints: Bool, to buttons: [KeyControl], uppercaseTR: Bool) {
        for (idx, btn) in buttons.enumerated() {
            if idx < values.count {
                let rawLower = values[idx]
                let rendered = uppercaseTR ? ShadowKeyText.upper(rawLower) : rawLower
                btn.keyValue = rendered
                btn.text = rendered

                var variants: [String] = []
                if settings.longPressSymbols && idx < punctAlts.count {
                    variants.append(punctAlts[idx])
                }
                for accent in ShadowKeyText.iosTurkishLetterAccents(forLower: rawLower) {
                    let casedAccent = uppercaseTR ? ShadowKeyText.upper(accent) : accent
                    if !variants.contains(casedAccent) {
                        variants.append(casedAccent)
                    }
                }
                btn.alternateValues = variants
                btn.showsSecondaryHint = showHints && settings.longPressSymbols
                btn.hintColor = palette.textPrimary.withAlphaComponent(0.36)
                btn.isHidden = false
                styleCharacterKey(btn)
            } else {
                btn.keyValue = nil
                btn.showsSecondaryHint = false
                btn.alternateValues = []
                btn.isHidden = true
            }
        }
    }

    private func applySymbolRowStrings(_ values: [String], to buttons: [KeyControl]) {
        for (idx, btn) in buttons.enumerated() {
            if idx < values.count {
                let sym = values[idx]
                btn.keyValue = sym
                btn.text = sym
                btn.showsSecondaryHint = false
                btn.alternateValues = ShadowKeyText.iosSymbolLongPressVariants(for: sym)
                btn.isHidden = false
                styleCharacterKey(btn)
            } else {
                btn.keyValue = nil
                btn.showsSecondaryHint = false
                btn.alternateValues = []
                btn.isHidden = true
            }
        }
    }

    private func styleCharacterKey(_ btn: KeyControl) {
        btn.normalColor = palette.keyNormal
        btn.pressedColor = palette.keyPressed
        btn.backgroundColor = palette.keyNormal
        btn.foregroundColor = palette.textPrimary
        btn.layer.borderWidth = palette.keyBorderWidth
        btn.borderColor = palette.keyBorderColor
        applyKeycapShadow(btn)
    }

    private func styleSpecialKey(_ btn: KeyControl, invertedCapsLock: Bool) {
        let bg = invertedCapsLock ? palette.capsLockBg : palette.keySpecial
        let fg = invertedCapsLock ? palette.capsLockFg : palette.textPrimary
        btn.normalColor = bg
        btn.pressedColor = palette.keyPressed
        btn.backgroundColor = bg
        btn.foregroundColor = fg
        btn.layer.borderWidth = palette.keyBorderWidth
        btn.borderColor = palette.keyBorderColor
        applyKeycapShadow(btn)
    }

    private func applyKeycapShadow(_ btn: KeyControl) {
        btn.lightModeShadowOpacity = palette.keyLightShadowOpacity
    }

    private func updateReturnKeyAppearance() {
        let rType = textDocumentProxy.returnKeyType ?? .default
        let isActionKey: Bool
        let actionTitle: String?
        switch rType {
        case .go: isActionKey = true; actionTitle = "Git"
        case .google, .search, .yahoo: isActionKey = true; actionTitle = "Ara"
        case .join: isActionKey = true; actionTitle = "Katıl"
        case .next: isActionKey = true; actionTitle = "İleri"
        case .route: isActionKey = true; actionTitle = "Rota"
        case .send: isActionKey = true; actionTitle = "Gönder"
        case .done: isActionKey = true; actionTitle = "Bitti"
        case .continue: isActionKey = true; actionTitle = "Devam"
        default: isActionKey = false; actionTitle = nil
        }

        if isActionKey, let actionTitle {
            returnButton.clearSymbol()
            returnButton.text = actionTitle
            returnButton.normalColor = palette.actionBlue
            returnButton.pressedColor = palette.actionBlue.withAlphaComponent(0.75)
            returnButton.backgroundColor = palette.actionBlue
            returnButton.foregroundColor = .white
        } else {
            // Exact 1:1 iOS 27 default Return key: same pill fill + crisp return arrow icon
            returnButton.text = nil
            returnButton.setSymbol("return", pointSize: 18, weight: .medium)
            returnButton.normalColor = palette.keySpecial
            returnButton.pressedColor = palette.keyPressed
            returnButton.backgroundColor = palette.keySpecial
            returnButton.foregroundColor = palette.textPrimary.withAlphaComponent(0.86)
        }
        returnButton.layer.borderWidth = palette.keyBorderWidth
        returnButton.borderColor = palette.keyBorderColor
        applyKeycapShadow(returnButton)
    }

    private var isNumericPadField: Bool {
        guard let kt = textDocumentProxy.keyboardType else { return false }
        switch kt {
        case .numberPad, .phonePad, .decimalPad, .asciiCapableNumberPad:
            return true
        default:
            return false
        }
    }

    private func syncKeyboardTypeIfNeeded() {
        let currentKT = textDocumentProxy.keyboardType ?? .default
        if currentKT != lastObservedKeyboardType {
            lastObservedKeyboardType = currentKT
            userManuallyExitedNumberPad = false
        }
        if isNumericPadField {
            if !userManuallyExitedNumberPad && page != .numberPad {
                page = .numberPad
                updateDesiredHeight()
                refreshAllKeysAndTheme()
            }
        } else if page == .numberPad {
            page = .letters
            updateDesiredHeight()
            refreshAllKeysAndTheme()
        } else if page == .letters {
            let prevLeft = secondBottomButton.keyValue
            let prevHidden = secondBottomButton.isHidden
            updateRow4ContextKeys()
            if prevLeft != secondBottomButton.keyValue || prevHidden != secondBottomButton.isHidden {
                view.setNeedsLayout()
            }
        }
    }

    private func updateRow4ContextKeys() {
        if page == .symbols2 || page == .symbols3 {
            let label = (page == .symbols2) ? "±∞" : "123"
            secondBottomButton.clearSymbol()
            secondBottomButton.keyValue = label
            secondBottomButton.text = label
            secondBottomButton.font = .systemFont(ofSize: 15, weight: .semibold)
            secondBottomButton.isHidden = false
            styleSpecialKey(secondBottomButton, invertedCapsLock: false)
            contextRightButton.keyValue = nil
            contextRightButton.alternateValues = []
            contextRightButton.isHidden = true
            return
        }
        guard page == .letters else {
            secondBottomButton.isHidden = true
            contextRightButton.isHidden = true
            return
        }
        secondBottomButton.font = .systemFont(ofSize: 16, weight: .regular)
        let kt = textDocumentProxy.keyboardType ?? .default
        let leftVal: String?
        let rightVal: String?
        let rightAlt: String?

        switch kt {
        case .emailAddress:
            leftVal = "@"
            rightVal = ".com"
            rightAlt = ".com.tr"
        case .URL, .webSearch:
            leftVal = "/"
            rightVal = ".com"
            rightAlt = ".tr"
        case .twitter:
            leftVal = "@"
            rightVal = "#"
            rightAlt = nil
        default:
            leftVal = nil
            rightVal = nil
            rightAlt = nil
        }

        if let lv = leftVal {
            secondBottomButton.clearSymbol()
            secondBottomButton.keyValue = lv
            secondBottomButton.text = lv
            secondBottomButton.isHidden = false
            styleCharacterKey(secondBottomButton)
        } else {
            secondBottomButton.keyValue = nil
            secondBottomButton.isHidden = true
        }

        if let rv = rightVal {
            contextRightButton.clearSymbol()
            contextRightButton.keyValue = rv
            contextRightButton.text = rv
            contextRightButton.alternateValues = rightAlt.map { [$0] } ?? []
            contextRightButton.showsSecondaryHint = settings.showSymbolHints && rightAlt != nil
            contextRightButton.hintColor = palette.textPrimary.withAlphaComponent(0.36)
            contextRightButton.isHidden = false
            styleCharacterKey(contextRightButton)
        } else {
            contextRightButton.keyValue = nil
            contextRightButton.alternateValues = []
            contextRightButton.isHidden = true
        }
    }

    @objc private func handleContextQuickKeyTap(_ sender: KeyControl) {
        commitAllPendingCharacterTouches()
        if sender === secondBottomButton && page == .symbols2 {
            page = .symbols3
            refreshAllKeysAndTheme()
            return
        }
        if sender === secondBottomButton && page == .symbols3 {
            page = .symbols1
            refreshAllKeysAndTheme()
            return
        }
        guard let val = sender.keyValue, !val.isEmpty else { return }
        lastAutoCorrection = nil
        insertCharacterFast(val)
    }

    @objc private func handleContextRightLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began,
              let alt = contextRightButton.alternateValues.first,
              !alt.isEmpty else { return }
        commitAllPendingCharacterTouches()
        contextRightButton.setPressed(false)
        triggerHaptic()
        playClickIfEnabled()
        lastAutoCorrection = nil
        insertCharacterFast(alt)
    }

    // MARK: - Direct 240Hz Multi-Touch Character & Glide Engine (Zero Key Drops)

    private func nearestCharacterKey(at point: CGPoint) -> (button: KeyControl, isLetterRow: Bool)? {
        let pools: [([KeyControl], Bool)] = [
            (numberButtons, false),
            (row1Buttons, page == .letters),
            (row2Buttons, page == .letters),
            (row3CharButtons, page == .letters)
        ]

        if page == .numberPad {
            if deleteButton.frame.insetBy(dx: -2, dy: -2).contains(point) { return nil }
            if spaceButton.frame.insetBy(dx: -2, dy: -2).contains(point) { return nil }
            if modeButton.frame.insetBy(dx: -2, dy: -2).contains(point) { return nil }
            if returnButton.frame.insetBy(dx: -2, dy: -2).contains(point) { return nil }
        } else {
            // Ignore touches that belong to Row 4 bottom bar or Shift/Delete side buttons
            if let r4MinY = spaceButton.frame.minY as CGFloat?, point.y >= r4MinY - 2 {
                return nil
            }
            if shiftOrSecondaryButton.frame.insetBy(dx: -2, dy: -2).contains(point) { return nil }
            if deleteButton.frame.insetBy(dx: -2, dy: -2).contains(point) { return nil }
        }

        var bestBtn: KeyControl?
        var bestIsLetter = false
        var bestDistSq = CGFloat.greatestFiniteMagnitude

        for (group, isLetter) in pools {
            for btn in group where !btn.isHidden {
                // Fast exact frame hit first
                if btn.frame.contains(point) {
                    return (btn, isLetter)
                }
                let dx = max(0, max(btn.frame.minX - point.x, point.x - btn.frame.maxX))
                let dy = max(0, max(btn.frame.minY - point.y, point.y - btn.frame.maxY))
                let distSq = dx * dx + dy * dy
                if distSq < bestDistSq {
                    bestDistSq = distSq
                    bestBtn = btn
                    bestIsLetter = isLetter
                }
            }
        }

        // Accept gap touches up to 18pt outside nearest key edge
        guard let found = bestBtn, bestDistSq <= (18.0 * 18.0) else { return nil }
        return (found, bestIsLetter)
    }

    private var shouldLearnPersonalWords: Bool {
        if textDocumentProxy.isSecureTextEntry == true { return false }
        if let autocorr = textDocumentProxy.autocorrectionType, autocorr == .no { return false }
        if let kbType = textDocumentProxy.keyboardType,
           [.emailAddress, .URL, .webSearch, .twitter, .numberPad, .phonePad, .decimalPad, .asciiCapableNumberPad].contains(kbType) {
            return false
        }
        return true
    }

    private var shouldAutoCorrectOnSpace: Bool {
        settings.predictiveText && settings.autoCorrectOnSpace && shouldLearnPersonalWords
    }

    private var shouldAutoSpaceAfterQuickPunctuation: Bool {
        if textDocumentProxy.isSecureTextEntry == true { return false }
        if let kbType = textDocumentProxy.keyboardType,
           [.emailAddress, .URL, .webSearch, .numberPad, .phonePad, .decimalPad, .asciiCapableNumberPad].contains(kbType) {
            return false
        }
        return true
    }

    /// iPhone-style Dynamic Hitbox Disambiguator: keeps dead-center taps 100% literal, while expanding probable next-letter hit zones across ambiguous key borders
    private func resolveSmartLetterKey(at point: CGPoint, geometricHit: KeyControl) -> KeyControl {
        guard settings.smartKeyHitbox, page == .letters, shouldLearnPersonalWords else { return geometricHit }

        // Compensate for natural +2.2pt downward human thumb tap offset
        let adjustedY = point.y - 2.2

        // Trust Zone: if thumb landed squarely inside the inner 58% core of the key, never override intentional taps
        let coreHalfW = geometricHit.frame.width * 0.29
        let coreHalfH = geometricHit.frame.height * 0.33
        if abs(point.x - geometricHit.center.x) <= coreHalfW
            && abs(adjustedY - geometricHit.center.y) <= coreHalfH {
            return geometricHit
        }

        let before = currentBeforeContext()
        let trailing = TurkishPredictor.extractTrailingToken(before)
        if trailing.hasPrefix("/") || trailing.hasPrefix("@") || trailing.contains("@") || trailing.contains(".") {
            return geometricHit
        }

        let maxSearchX = currentKeyPitch * 1.22
        let maxSearchY = max(28.0, geometricHit.frame.height * 1.12)
        let sigmaX = max(10.5, currentKeyPitch * 0.44)
        let sigmaY = max(13.5, geometricHit.frame.height * 0.46)
        let invTwoSigmaXSq = 1.0 / Double(2.0 * sigmaX * sigmaX)
        let invTwoSigmaYSq = 1.0 / Double(2.0 * sigmaY * sigmaY)

        var candidates: [KeyControl] = []
        candidates.reserveCapacity(4)
        for row in [row1Buttons, row2Buttons, row3CharButtons] {
            for btn in row where !btn.isHidden {
                if abs(point.x - btn.center.x) <= maxSearchX && abs(adjustedY - btn.center.y) <= maxSearchY {
                    candidates.append(btn)
                }
            }
        }
        guard candidates.count >= 2 else { return geometricHit }

        var bestKey = geometricHit
        var bestScore = -Double.greatestFiniteMagnitude

        for btn in candidates {
            guard let val = btn.keyValue, !val.isEmpty else { continue }
            let dx = Double(point.x - btn.center.x)
            let dy = Double(adjustedY - btn.center.y)
            let spatialScore = -(dx * dx) * invTwoSigmaXSq - (dy * dy) * invTwoSigmaYSq
            let langScore = predictor.nextLetterLogBoost(
                beforeInput: before,
                candidateLower: ShadowKeyText.lower(val)
            )
            let total = spatialScore + langScore
            if total > bestScore {
                bestScore = total
                bestKey = btn
            }
        }

        return bestKey
    }

    private func handleGridTouchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        let ordered = touches.sorted { $0.timestamp < $1.timestamp }
        for touch in ordered {
            let pt = touch.location(in: keyGridContainer)
            guard let rawHit = nearestCharacterKey(at: pt) else { continue }
            let id = ObjectIdentifier(touch)

            // If another finger is already down -> user is two-thumb typing!
            // Commit pending keys FIRST so currentBeforeContext() includes the previous thumb's letter before scoring dynamic hitboxes!
            if !trackedCharTouches.isEmpty || isGlideActive {
                multiTouchInCurrentBurst = true
                if isGlideActive {
                    if let originBtn = glideOriginButton, let val = originBtn.keyValue, !val.isEmpty {
                        insertCharacterFast(val)
                    }
                    isGlideActive = false
                    glideTouchID = nil
                    glideOriginButton = nil
                    glidePoints.removeAll(keepingCapacity: true)
                    swipeTrailView.clearImmediately()
                }
                commitAllPendingCharacterTouches()
            }

            let resolvedButton = rawHit.isLetterRow
                ? resolveSmartLetterKey(at: pt, geometricHit: rawHit.button)
                : rawHit.button
            let hit = (button: resolvedButton, isLetterRow: rawHit.isLetterRow)

            stopLongPressTimer()
            isLongPressSymbolActive = false
            lastCaseCycledText = nil

            let entry = ActiveCharTouch(
                id: id,
                button: hit.button,
                startPoint: pt,
                startTime: touch.timestamp,
                pathLength: 0,
                lastPoint: pt,
                startedOnLetterRow: hit.isLetterRow
            )
            trackedCharTouches[id] = entry
            charTouchOrder.append(id)

            hit.button.setPressed(true)
            triggerHaptic()
            playClickIfEnabled()

            if hit.button.showsCallout, let val = hit.button.keyValue {
                let frameInCanvas = hit.button.convert(hit.button.bounds, to: canvasView)
                keyCallout.show(text: val, above: frameInCanvas, in: canvasView.bounds, isLight: isResolvedLightUI)
            }

            // Native iOS multi-option long-press popup on symbols (`0 -> °`, `₺ -> $ € ¥ £`, `. -> …`) & Turkish letters/numpad
            let alts = hit.button.alternateValues
            if !multiTouchInCurrentBurst, !alts.isEmpty {
                let targetID = id
                longPressTimer = Timer.scheduledTimer(withTimeInterval: 0.24, repeats: false) { [weak self] _ in
                    guard let self,
                          !self.isGlideActive,
                          !self.multiTouchInCurrentBurst,
                          let current = self.trackedCharTouches[targetID] else { return }
                    let liveAlts = current.button.alternateValues
                    guard !liveAlts.isEmpty else { return }
                    self.isLongPressSymbolActive = true
                    self.activeLongPressOptions = liveAlts
                    self.selectedLongPressIndex = 0
                    self.triggerHaptic()
                    self.selectionFeedback.prepare()
                    let frameInCanvas = current.button.convert(current.button.bounds, to: self.canvasView)
                    self.activeLongPressKeyFrameInCanvas = frameInCanvas
                    self.keyCallout.showVariants(
                        liveAlts,
                        selectedIndex: 0,
                        above: frameInCanvas,
                        in: self.canvasView.bounds,
                        isLight: self.isResolvedLightUI
                    )
                }
            }
        }
    }

    private func handleGridTouchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let id = ObjectIdentifier(touch)
            let pt = touch.location(in: keyGridContainer)

            if isGlideActive, glideTouchID == id {
                glidePoints.append(pt)
                swipeTrailView.appendPoint(pt)
                continue
            }

            guard var entry = trackedCharTouches[id] else { continue }
            let stepDist = hypot(pt.x - entry.lastPoint.x, pt.y - entry.lastPoint.y)
            entry.pathLength += stepDist
            entry.lastPoint = pt
            trackedCharTouches[id] = entry

            // When long-press variant popup is open, sliding horizontally picks among Apple's variants (`₺ $ € ¥ £`, `” “ » «`, `â`, etc.)
            if isLongPressSymbolActive {
                if activeLongPressOptions.count > 1 {
                    let ptInCanvas = keyGridContainer.convert(pt, to: canvasView)
                    let nextIdx = keyCallout.nearestOptionIndex(forCanvasX: ptInCanvas.x)
                    if nextIdx != selectedLongPressIndex && nextIdx < activeLongPressOptions.count {
                        selectedLongPressIndex = nextIdx
                        if settings.haptic != .off && hasFullAccess {
                            selectionFeedback.selectionChanged()
                            selectionFeedback.prepare()
                        }
                        keyCallout.showVariants(
                            activeLongPressOptions,
                            selectedIndex: nextIdx,
                            above: activeLongPressKeyFrameInCanvas,
                            in: canvasView.bounds,
                            isLight: isResolvedLightUI
                        )
                    }
                }
                continue
            }

            let movedFromStart = hypot(pt.x - entry.startPoint.x, pt.y - entry.startPoint.y)
            if movedFromStart >= 10.0 {
                stopLongPressTimer()
            }

            // Scale glide travel proportionally across SE One-Handed (25pt pitch) -> Pro Max / Landscape (58pt pitch)
            let minPath = max(44.0, min(86.0, currentKeyPitch * 1.75))
            let minDisplacement = max(26.0, min(50.0, currentKeyPitch * 1.02))
            let touchDuration = touch.timestamp - entry.startTime
            if settings.swipeTyping,
               textDocumentProxy.isSecureTextEntry != true,
               page == .letters,
               entry.startedOnLetterRow,
               !multiTouchInCurrentBurst,
               trackedCharTouches.count == 1,
               touchDuration >= 0.135,
               entry.pathLength >= minPath,
               movedFromStart >= minDisplacement {
                stopLongPressTimer()
                isLongPressSymbolActive = false
                entry.button.setPressed(false)
                trackedCharTouches.removeValue(forKey: id)
                charTouchOrder.removeAll { $0 == id }
                keyCallout.hide()

                isGlideActive = true
                glideTouchID = id
                glideOriginButton = entry.button
                glideStartTime = entry.startTime
                glidePoints = [entry.startPoint, pt]
                keyGridContainer.bringSubviewToFront(swipeTrailView)
                swipeTrailView.appendPoint(entry.startPoint)
                swipeTrailView.appendPoint(pt)
            }
        }
    }

    private func handleGridTouchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        let ordered = touches.sorted { $0.timestamp < $1.timestamp }
        for touch in ordered {
            let id = ObjectIdentifier(touch)
            let pt = touch.location(in: keyGridContainer)

            if isGlideActive, glideTouchID == id {
                glidePoints.append(pt)
                swipeTrailView.appendPoint(pt)
                let totalGlideTime = touch.timestamp - glideStartTime
                let didCommitSwipe = (totalGlideTime >= 0.16) && commitGlideWord()
                // Ironclad zero-drop fallback: if swipe yielded no word or was a brief flick, ALWAYS type the origin key!
                if !didCommitSwipe, let originBtn = glideOriginButton, let val = originBtn.keyValue, !val.isEmpty {
                    insertCharacterFast(val)
                }
                swipeTrailView.fadeOut()
                isGlideActive = false
                glideTouchID = nil
                glideOriginButton = nil
                glidePoints.removeAll(keepingCapacity: true)
            } else if let entry = trackedCharTouches.removeValue(forKey: id) {
                charTouchOrder.removeAll { $0 == id }
                commitTrackedTouch(entry)
            }
        }

        if trackedCharTouches.isEmpty && !isGlideActive {
            multiTouchInCurrentBurst = false
        }
    }

    private func handleGridTouchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let id = ObjectIdentifier(touch)
            if isGlideActive, glideTouchID == id {
                swipeTrailView.fadeOut()
                isGlideActive = false
                glideTouchID = nil
                glidePoints.removeAll(keepingCapacity: true)
            }
            if let entry = trackedCharTouches.removeValue(forKey: id) {
                entry.button.setPressed(false)
            }
            charTouchOrder.removeAll { $0 == id }
        }
        stopLongPressTimer()
        isLongPressSymbolActive = false
        activeLongPressOptions = []
        selectedLongPressIndex = 0
        if trackedCharTouches.isEmpty {
            multiTouchInCurrentBurst = false
            keyCallout.hide()
        }
    }

    private func cancelAllCharTouches() {
        stopLongPressTimer()
        stopSpaceTrackpadTimer()
        isLongPressSymbolActive = false
        activeLongPressOptions = []
        selectedLongPressIndex = 0
        for (_, entry) in trackedCharTouches {
            entry.button.setPressed(false)
        }
        trackedCharTouches.removeAll()
        charTouchOrder.removeAll()
        multiTouchInCurrentBurst = false
        isGlideActive = false
        glideTouchID = nil
        glideOriginButton = nil
        glidePoints.removeAll()
        swipeTrailView.clearImmediately()
        keyCallout.hide()
        springSlideHoveredKey?.setPressed(false)
        springSlideHoveredKey = nil
        isModeSpringSlideActive = false
        didInsertWhileHoldingMode = false
        didToggleSecondaryDuringSlide = false
        modeButton.setPressed(false)
        shiftOrSecondaryButton.setPressed(false)
    }

    private func commitAllPendingCharacterTouches() {
        if isGlideActive {
            isGlideActive = false
            glideTouchID = nil
            glideOriginButton = nil
            glidePoints.removeAll(keepingCapacity: true)
            swipeTrailView.clearImmediately()
        }
        guard !charTouchOrder.isEmpty else { return }
        let ids = charTouchOrder
        charTouchOrder.removeAll()
        for id in ids {
            if let entry = trackedCharTouches.removeValue(forKey: id) {
                commitTrackedTouch(entry)
            }
        }
    }

    private func stopLongPressTimer() {
        longPressTimer?.invalidate()
        longPressTimer = nil
    }

    private func commitTrackedTouch(_ entry: ActiveCharTouch) {
        let useSecondary = isLongPressSymbolActive
        let chosenLongPressOption: String? = (useSecondary && selectedLongPressIndex < activeLongPressOptions.count)
            ? activeLongPressOptions[selectedLongPressIndex]
            : entry.button.alternateValues.first
        stopLongPressTimer()
        isLongPressSymbolActive = false
        activeLongPressOptions = []
        selectedLongPressIndex = 0
        pendingSwipeAlternates = nil
        lastCommittedSwipeWord = nil
        lastCaseCycledText = nil

        entry.button.setPressed(false)
        if trackedCharTouches.isEmpty {
            keyCallout.hide()
        }

        let chosen = (useSecondary ? chosenLongPressOption : nil) ?? entry.button.keyValue
        guard let value = chosen, !value.isEmpty else { return }
        let isQuickPunct = (useSecondary && page == .letters) || isModeSpringSlideActive
        if isModeSpringSlideActive {
            didInsertWhileHoldingMode = true
        }
        insertCharacterFast(value, quickPunctuation: isQuickPunct && shouldAutoSpaceAfterQuickPunctuation)
    }

    private static let autoReturnSymbolChars: Set<String> = ["'", "\"", "’", "‘", "`"]
    private static let selectionWrapPairs: [String: (open: String, close: String)] = [
        "\"": ("\"", "\""),
        "“": ("“", "”"),
        "”": ("“", "”"),
        "'": ("'", "'"),
        "(": ("(", ")"),
        ")": ("(", ")"),
        "[": ("[", "]"),
        "]": ("[", "]"),
        "{": ("{", "}"),
        "}": ("{", "}"),
        "«": ("«", "»"),
        "»": ("«", "»")
    ]

    private func insertCharacterFast(_ value: String, quickPunctuation: Bool = false) {
        isManualShiftActive = false
        lastAutoCorrection = nil
        lastDeletedRecovery = nil
        let wasDoubleSpacePeriod = didJustInsertDoubleSpacePeriod
        didJustInsertDoubleSpacePeriod = false

        // Feature: Selected Text Quote & Bracket Wrapping ("kelime" / (kelime) instead of overwriting)
        if let pair = Self.selectionWrapPairs[value],
           let selected = textDocumentProxy.selectedText,
           !selected.isEmpty {
            let wrapped = "\(pair.open)\(selected)\(pair.close)"
            lastSimulatedContext = nil
            lastAutoSpaceContext = nil
            textDocumentProxy.insertText(wrapped)
            if !isModeSpringSlideActive && page != .letters && page != .numberPad {
                page = .letters
                updateAutoShiftState()
                updateDesiredHeight()
                refreshAllKeysAndTheme()
            } else {
                updateAutoShiftState()
                schedulePredictionsRefresh()
            }
            return
        }

        let beforeContext = currentBeforeContext()
        let smart = ShadowKeyText.smartInsert(
            value,
            before: beforeContext,
            afterDoubleSpacePeriod: wasDoubleSpacePeriod,
            quickPunctuation: quickPunctuation
        )
        if smart.deleteCount > 0 {
            for _ in 0..<smart.deleteCount {
                textDocumentProxy.deleteBackward()
            }
        }
        if quickPunctuation && smart.deleteCount == 0 && smart.insertText.hasSuffix(" ") {
            if shouldLearnPersonalWords {
                predictor.recordCompletedBeforeSpace(beforeContext)
            }
            lastAutoSpaceContext = (smart.simulatedBefore, ProcessInfo.processInfo.systemUptime)
        } else {
            lastAutoSpaceContext = nil
        }
        textDocumentProxy.insertText(smart.insertText)
        recordSimulatedContext(smart.simulatedBefore)

        // Auto-return from 123/#+= to Turkish letters after apostrophe/quotes ("Kader'den") or space-snapped punctuation ("Merhaba, ")
        if !isModeSpringSlideActive && page != .letters && page != .numberPad && (Self.autoReturnSymbolChars.contains(value) || smart.insertText.hasSuffix(" ")) {
            page = .letters
            updateAutoShiftState(overrideContext: smart.simulatedBefore)
            updateDesiredHeight()
            refreshAllKeysAndTheme()
            return
        }

        updateAutoShiftState(overrideContext: smart.simulatedBefore)
        schedulePredictionsRefresh()
    }

    // Ultra-fast 0.04ms case flip after sentence-initial capital (avoids full theme/layer rebuild mid-typing!)
    private func updateLetterCaseFast() {
        let upper = (shiftMode != .lower)
        let letterFont: UIFont = upper
            ? .systemFont(ofSize: 21, weight: .medium)
            : .systemFont(ofSize: 22, weight: .regular)
        for (idx, btn) in row1Buttons.enumerated() where idx < trRow1.count {
            let v = upper ? ShadowKeyText.upper(trRow1[idx]) : trRow1[idx]
            btn.keyValue = v
            btn.text = v
            btn.font = letterFont
        }
        for (idx, btn) in row2Buttons.enumerated() where idx < trRow2.count {
            let v = upper ? ShadowKeyText.upper(trRow2[idx]) : trRow2[idx]
            btn.keyValue = v
            btn.text = v
            btn.font = letterFont
        }
        for (idx, btn) in row3CharButtons.enumerated() where idx < trRow3.count {
            let v = upper ? ShadowKeyText.upper(trRow3[idx]) : trRow3[idx]
            btn.keyValue = v
            btn.text = v
            btn.font = letterFont
        }
        switch shiftMode {
        case .lower:
            shiftOrSecondaryButton.setSymbol("shift", pointSize: 18, weight: .semibold)
            styleSpecialKey(shiftOrSecondaryButton, invertedCapsLock: false)
        case .shifted:
            shiftOrSecondaryButton.setSymbol("shift.fill", pointSize: 18, weight: .semibold)
            styleSpecialKey(shiftOrSecondaryButton, invertedCapsLock: false)
        case .capsLock:
            shiftOrSecondaryButton.setSymbol("capslock.fill", pointSize: 18, weight: .semibold)
            styleSpecialKey(shiftOrSecondaryButton, invertedCapsLock: true)
        }
    }

    // MARK: - Shift, Mode, Return, Top Bar Slots

    @objc private func handleShiftOrSecondaryTap(_ sender: KeyControl) {
        commitAllPendingCharacterTouches()
        sender.setPressed(true)
        triggerHaptic()
        playClickIfEnabled(.modifier)

        switch page {
        case .letters:
            // Feature: Selected text (or just-cycled text) Shift Case Cycling (küçük -> Baş Harf -> BÜYÜK)
            if let selected = textDocumentProxy.selectedText, !selected.isEmpty {
                let cycled = ShadowKeyText.cycleCase(selected)
                lastSimulatedContext = nil
                textDocumentProxy.insertText(cycled)
                lastCaseCycledText = cycled
                refreshPredictionsBar()
                return
            } else if let prevCycled = lastCaseCycledText,
                      currentBeforeContext()?.hasSuffix(prevCycled) == true {
                lastSimulatedContext = nil
                for _ in 0..<prevCycled.count {
                    textDocumentProxy.deleteBackward()
                }
                let cycled = ShadowKeyText.cycleCase(prevCycled)
                textDocumentProxy.insertText(cycled)
                lastCaseCycledText = cycled
                refreshPredictionsBar()
                return
            }

            predictionWorkItem?.cancel()
            let now = ProcessInfo.processInfo.systemUptime
            if shiftMode == .capsLock {
                shiftMode = .lower
                isManualShiftActive = false
            } else if shiftMode == .shifted && (now - lastShiftTapTime) < 0.32 {
                shiftMode = .capsLock
                isManualShiftActive = false
            } else {
                shiftMode = (shiftMode == .lower) ? .shifted : .lower
                isManualShiftActive = (shiftMode == .shifted)
            }
            lastShiftTapTime = now
            refreshAllKeysAndTheme()

        case .symbols1:
            page = .symbols2
            refreshAllKeysAndTheme()

        case .symbols2:
            page = .symbols1
            refreshAllKeysAndTheme()

        case .symbols3:
            page = .symbols2
            refreshAllKeysAndTheme()

        case .numberPad:
            break
        }
    }

    @objc private func handleModeTouchDown(_ sender: KeyControl, forEvent event: UIEvent?) {
        commitAllPendingCharacterTouches()
        sender.setPressed(true)
        triggerHaptic()
        playClickIfEnabled(.modifier)

        if page == .letters {
            let touch = event?.touches(for: sender)?.first
            modeTouchStartPoint = touch?.location(in: keyGridContainer) ?? sender.center
            isModeSpringSlideActive = true
            didInsertWhileHoldingMode = false
            springSlideHoveredKey = nil
            didToggleSecondaryDuringSlide = false
            page = .symbols1
            updateDesiredHeight()
            refreshAllKeysAndTheme()
            view.layoutIfNeeded()
            sender.setPressed(true)
            selectionFeedback.prepare()
        } else {
            if page == .numberPad {
                userManuallyExitedNumberPad = true
            }
            isModeSpringSlideActive = false
            didInsertWhileHoldingMode = false
            springSlideHoveredKey = nil
            didToggleSecondaryDuringSlide = false
            page = .letters
            updateAutoShiftState()
            updateDesiredHeight()
            refreshAllKeysAndTheme()
        }
    }

    @objc private func handleModeTouchDrag(_ sender: KeyControl, forEvent event: UIEvent?) {
        guard isModeSpringSlideActive,
              let touch = event?.touches(for: sender)?.first else { return }
        let pt = touch.location(in: keyGridContainer)
        updateSpringSlideSelection(at: pt)
    }

    @objc private func handleModeTouchUp(_ sender: KeyControl, forEvent event: UIEvent?) {
        sender.setPressed(false)
        shiftOrSecondaryButton.setPressed(false)
        didToggleSecondaryDuringSlide = false

        guard isModeSpringSlideActive else { return }
        if !trackedCharTouches.isEmpty {
            commitAllPendingCharacterTouches()
        }
        if let touch = event?.touches(for: sender)?.first {
            updateSpringSlideSelection(at: touch.location(in: keyGridContainer))
        }
        let hadModeInsert = didInsertWhileHoldingMode
        didInsertWhileHoldingMode = false
        isModeSpringSlideActive = false
        keyCallout.hide()

        if let chosenBtn = springSlideHoveredKey, let val = chosenBtn.keyValue, !val.isEmpty {
            chosenBtn.setPressed(false)
            springSlideHoveredKey = nil
            triggerHaptic()
            playClickIfEnabled()
            page = .letters
            insertCharacterFast(val, quickPunctuation: shouldAutoSpaceAfterQuickPunctuation)
            updateDesiredHeight()
            refreshAllKeysAndTheme()
        } else if hadModeInsert {
            page = .letters
            updateAutoShiftState()
            updateDesiredHeight()
            refreshAllKeysAndTheme()
        }
    }

    @objc private func handleModeTouchCancel(_ sender: KeyControl) {
        sender.setPressed(false)
        shiftOrSecondaryButton.setPressed(false)
        springSlideHoveredKey?.setPressed(false)
        springSlideHoveredKey = nil
        didInsertWhileHoldingMode = false
        didToggleSecondaryDuringSlide = false
        isModeSpringSlideActive = false
        keyCallout.hide()
    }

    private func updateSpringSlideSelection(at pt: CGPoint) {
        if modeButton.frame.insetBy(dx: -2, dy: -1).contains(pt)
            || hypot(pt.x - modeTouchStartPoint.x, pt.y - modeTouchStartPoint.y) < 10.0 {
            modeButton.setPressed(true)
            shiftOrSecondaryButton.setPressed(false)
            didToggleSecondaryDuringSlide = false
            springSlideHoveredKey?.setPressed(false)
            springSlideHoveredKey = nil
            keyCallout.hide()
            return
        }

        modeButton.setPressed(false)

        // Sliding across #+= / 123 / ±∞ switches between symbols1, symbols2 and symbols3 live during the drag!
        if shiftOrSecondaryButton.frame.insetBy(dx: -2, dy: -2).contains(pt) {
            springSlideHoveredKey?.setPressed(false)
            springSlideHoveredKey = nil
            keyCallout.hide()
            if !didToggleSecondaryDuringSlide {
                didToggleSecondaryDuringSlide = true
                switch page {
                case .symbols1: page = .symbols2
                case .symbols2: page = .symbols1
                case .symbols3: page = .symbols2
                default: break
                }
                refreshAllKeysAndTheme()
                view.layoutIfNeeded()
                if settings.haptic != .off && hasFullAccess {
                    selectionFeedback.selectionChanged()
                    selectionFeedback.prepare()
                }
            }
            shiftOrSecondaryButton.setPressed(true)
            return
        } else if !secondBottomButton.isHidden && (page == .symbols2 || page == .symbols3) && secondBottomButton.frame.insetBy(dx: -2, dy: -2).contains(pt) {
            springSlideHoveredKey?.setPressed(false)
            springSlideHoveredKey = nil
            keyCallout.hide()
            if !didToggleSecondaryDuringSlide {
                didToggleSecondaryDuringSlide = true
                page = (page == .symbols2) ? .symbols3 : .symbols1
                refreshAllKeysAndTheme()
                view.layoutIfNeeded()
                if settings.haptic != .off && hasFullAccess {
                    selectionFeedback.selectionChanged()
                    selectionFeedback.prepare()
                }
            }
            secondBottomButton.setPressed(true)
            return
        } else {
            didToggleSecondaryDuringSlide = false
            shiftOrSecondaryButton.setPressed(false)
            if page == .symbols2 || page == .symbols3 {
                secondBottomButton.setPressed(false)
            }
        }

        let hovered = nearestSlideSymbolKey(at: pt)
        if hovered !== springSlideHoveredKey {
            springSlideHoveredKey?.setPressed(false)
            springSlideHoveredKey = hovered
            if let btn = hovered, let val = btn.keyValue {
                btn.setPressed(true)
                if settings.haptic != .off && hasFullAccess {
                    selectionFeedback.selectionChanged()
                    selectionFeedback.prepare()
                }
                let frameInCanvas = btn.convert(btn.bounds, to: canvasView)
                keyCallout.show(text: val, above: frameInCanvas, in: canvasView.bounds, isLight: isResolvedLightUI)
            } else {
                keyCallout.hide()
            }
        }
    }

    private func nearestSlideSymbolKey(at point: CGPoint) -> KeyControl? {
        if deleteButton.frame.insetBy(dx: -2, dy: -2).contains(point) { return nil }
        if returnButton.frame.insetBy(dx: -2, dy: -2).contains(point) { return nil }
        if point.y > spaceButton.frame.midY + 6 { return nil }

        let pools = [numberButtons, row1Buttons, row2Buttons, row3CharButtons]
        var bestBtn: KeyControl?
        var bestDistSq = CGFloat.greatestFiniteMagnitude

        for group in pools {
            for btn in group where !btn.isHidden {
                if btn.frame.contains(point) {
                    return btn
                }
                let dx = max(0, max(btn.frame.minX - point.x, point.x - btn.frame.maxX))
                let dy = max(0, max(btn.frame.minY - point.y, point.y - btn.frame.maxY))
                let distSq = dx * dx + dy * dy
                if distSq < bestDistSq {
                    bestDistSq = distSq
                    bestBtn = btn
                }
            }
        }

        guard let found = bestBtn, bestDistSq <= (28.0 * 28.0) else { return nil }
        return found
    }

    @objc private func handleControlPressDown(_ sender: KeyControl) {
        commitAllPendingCharacterTouches()
        sender.setPressed(true)
        triggerHaptic()
        let isModifierBtn = (sender === returnButton) || (sender === secondBottomButton && (page == .symbols2 || page == .symbols3))
        playClickIfEnabled(isModifierBtn ? .modifier : .click)
    }

    @objc private func handleControlPressUp(_ sender: KeyControl) {
        sender.setPressed(false)
    }

    @objc private func handleReturnUpOutside(_ sender: KeyControl, forEvent event: UIEvent?) {
        sender.setPressed(false)
        if let touch = event?.touches(for: sender)?.first {
            let pt = touch.location(in: sender)
            if sender.bounds.insetBy(dx: -20, dy: -24).contains(pt) {
                handleReturnTap()
            }
        }
    }

    @objc private func handleReturnTap() {
        commitAllPendingCharacterTouches()
        pendingSwipeAlternates = nil
        lastCommittedSwipeWord = nil
        lastAutoCorrection = nil
        lastDeletedRecovery = nil
        lastCaseCycledText = nil
        isManualShiftActive = false
        lastAutoSpaceContext = nil
        didJustInsertDoubleSpacePeriod = false
        let before = currentBeforeContext()
        let rawBefore = before ?? ""
        let simulated: String
        if let macro = predictor.exactMacroExpansion(beforeInput: before) {
            for _ in 0..<macro.triggerLength { textDocumentProxy.deleteBackward() }
            let inserted = macro.expansion + "\n"
            textDocumentProxy.insertText(inserted)
            simulated = String(rawBefore.dropLast(min(rawBefore.count, macro.triggerLength))) + inserted
        } else {
            if shouldLearnPersonalWords {
                predictor.recordCompletedBeforeSpace(before)
            }
            textDocumentProxy.insertText("\n")
            simulated = rawBefore + "\n"
        }
        recordSimulatedContext(simulated)
        updateAutoShiftState(overrideContext: simulated)
        refreshPredictionsBar()
    }

    @objc private func handleSlot1Tap() {
        toggleClipboardView()
    }

    @objc private func handleDismissKeyboardTap() {
        cancelAllCharTouches()
        stopDeleteTimer()
        if isShowingClipboard {
            setClipboardVisible(false)
        }
        triggerHaptic()
        playClickIfEnabled(.modifier)
        predictor.flushIfNeeded(force: true)
        dismissKeyboard()
    }

    @objc private func handleSlot2Tap() {
        dismissKeyboardControl.configureIcon(
            systemName: "keyboard.chevron.compact.down",
            color: palette.textPrimary.withAlphaComponent(0.82),
            pointSize: 15.5,
            weight: .medium
        )
        dismissKeyboardControl.isEnabled = true

        if isShowingClipboard { return }
        if isSelectionStripActive, let selected = textDocumentProxy.selectedText, !selected.isEmpty {
            triggerHaptic()
            playClickIfEnabled(.modifier)
            UIPasteboard.general.string = selected
            store.captureClipboardString(selected, changeCount: UIPasteboard.general.changeCount)
            selectionCopiedFeedbackExpiresAt = ProcessInfo.processInfo.systemUptime + 1.0
            refreshPredictionsBar()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.02) { [weak self] in
                self?.refreshPredictionsBar()
            }
            return
        }
        if settings.predictiveText {
            if let slot = middlePredictionSlot {
                applyPrediction(slot)
            }
            return
        }
        let clips = store.loadClips()
        guard let first = clips.first else { return }
        triggerHaptic()
        playClickIfEnabled()
        didJustInsertDoubleSpacePeriod = false
        let sim = (currentBeforeContext() ?? "") + first.text
        textDocumentProxy.insertText(first.text)
        recordSimulatedContext(sim)
        updateAutoShiftState(overrideContext: sim)
    }

    @objc private func handleSlot3Tap() {
        dismissKeyboardControl.configureIcon(
            systemName: "keyboard.chevron.compact.down",
            color: palette.textPrimary.withAlphaComponent(0.82),
            pointSize: 15.5,
            weight: .medium
        )
        dismissKeyboardControl.isEnabled = true

        if isShowingClipboard {
            setClipboardVisible(false)
            return
        }
        if isSelectionStripActive, let selected = textDocumentProxy.selectedText, !selected.isEmpty {
            triggerHaptic()
            playClickIfEnabled(.delete)
            UIPasteboard.general.string = selected
            store.captureClipboardString(selected, changeCount: UIPasteboard.general.changeCount)
            lastDeletedRecovery = (text: selected, expiresAt: ProcessInfo.processInfo.systemUptime + 5.5)
            lastSimulatedContext = nil
            lastAutoSpaceContext = nil
            selectionCopiedFeedbackExpiresAt = 0
            textDocumentProxy.deleteBackward()
            updateAutoShiftState()
            schedulePredictionsRefresh()
            return
        }
        if settings.predictiveText {
            if let slot = rightPredictionSlot {
                applyPrediction(slot)
            }
            return
        }
        let clips = store.loadClips()
        if clips.count >= 2 {
            triggerHaptic()
            playClickIfEnabled()
            didJustInsertDoubleSpacePeriod = false
            let sim = (currentBeforeContext() ?? "") + clips[1].text
            textDocumentProxy.insertText(clips[1].text)
            recordSimulatedContext(sim)
            updateAutoShiftState(overrideContext: sim)
        } else {
            pinSelectionOrPasteboard()
        }
    }

    @objc private func handleSlot4SelectionTap() {
        guard isSelectionStripActive else { return }
        let pbText = UIPasteboard.general.hasStrings ? UIPasteboard.general.string : nil
        let fallbackClip = store.loadClips().first?.text
        if let pasteText = ((pbText?.isEmpty == false) ? pbText : fallbackClip), !pasteText.isEmpty {
            triggerHaptic()
            playClickIfEnabled(.click)
            lastSimulatedContext = nil
            lastAutoSpaceContext = nil
            didJustInsertDoubleSpacePeriod = false
            selectionCopiedFeedbackExpiresAt = 0
            textDocumentProxy.insertText(pasteText)
            updateAutoShiftState()
            schedulePredictionsRefresh()
        } else if let selected = textDocumentProxy.selectedText, !selected.isEmpty {
            triggerHaptic()
            playClickIfEnabled(.click)
            lastSimulatedContext = nil
            lastAutoSpaceContext = nil
            selectionCopiedFeedbackExpiresAt = 0
            textDocumentProxy.insertText("\"\(selected)\"")
            updateAutoShiftState()
            schedulePredictionsRefresh()
        }
    }

    private func applyPrediction(_ slot: PredictionSlot) {
        guard !slot.display.isEmpty else { return }
        cancelAllCharTouches()
        pendingSwipeAlternates = nil
        lastCommittedSwipeWord = nil
        lastAutoCorrection = nil
        lastDeletedRecovery = nil
        lastCaseCycledText = nil
        didJustInsertDoubleSpacePeriod = false

        triggerHaptic()
        playClickIfEnabled()

        isManualShiftActive = false
        let before = currentBeforeContext()
        let rawBefore = before ?? ""

        if let otp = slot.consumedOTP {
            predictor.consumeOTP(otp)
            textDocumentProxy.insertText(slot.insertion)
            let sim = rawBefore + slot.insertion
            recordSimulatedContext(sim)
            updateAutoShiftState(overrideContext: sim)
            refreshAllKeysAndTheme()
            return
        }

        let parsed = TurkishPredictor.parseContext(before)
        let simulated: String
        if slot.isLiteralKeep {
            textDocumentProxy.insertText(slot.insertion)
            simulated = rawBefore + slot.insertion
            if shouldLearnPersonalWords {
                predictor.recordWord(parsed.currentPrefix, previousWord: parsed.previousWord, boost: 2, teachSystemChecker: true)
            }
        } else {
            for _ in 0..<slot.replaceCount {
                textDocumentProxy.deleteBackward()
            }
            textDocumentProxy.insertText(slot.insertion)
            simulated = String(rawBefore.dropLast(min(rawBefore.count, slot.replaceCount))) + slot.insertion
            if shouldLearnPersonalWords && slot.display != "↺ Geri Getir" {
                let cleanWord = slot.insertion.trimmingCharacters(in: .whitespacesAndNewlines)
                predictor.recordWord(cleanWord, previousWord: parsed.previousWord, boost: 1)
            }
        }
        recordSimulatedContext(simulated)

        if page != .letters && page != .numberPad {
            page = .letters
            updateAutoShiftState(overrideContext: simulated)
            updateDesiredHeight()
            refreshAllKeysAndTheme()
        } else {
            updateAutoShiftState(overrideContext: simulated)
            schedulePredictionsRefresh()
        }
    }

    // MARK: - Spacebar & 2D Cursor Trackpad Scrubbing (Left / Right / Up / Down)

    private func stopSpaceTrackpadTimer() {
        spaceTrackpadTimer?.invalidate()
        spaceTrackpadTimer = nil
    }

    private func beginTrackpadMode(at initialTranslation: CGPoint, hapticTick: Bool) {
        stopSpaceTrackpadTimer()
        guard !isTrackpadMode else { return }
        isTrackpadMode = true
        didScrubTrackpadInCurrentTouch = true
        trackpadLastTranslation = initialTranslation
        trackpadResidualX = 0
        trackpadResidualY = 0
        trackpadPreferredColumn = nil
        trackpadVirtualSnapshot = nil
        enterTrackpadVisuals()
        selectionFeedback.prepare()
        if hapticTick && settings.haptic != .off && hasFullAccess {
            selectionFeedback.selectionChanged()
            selectionFeedback.prepare()
        }
    }

    private func currentTrackpadSnapshot() -> (chars: [Character], cursor: Int) {
        let now = ProcessInfo.processInfo.systemUptime
        if let snap = trackpadVirtualSnapshot, (now - snap.updatedAt) < 0.09 {
            return (snap.chars, snap.cursor)
        }
        let b = Array((textDocumentProxy.documentContextBeforeInput ?? "").suffix(1600))
        let a = Array((textDocumentProxy.documentContextAfterInput ?? "").prefix(1600))
        let combined = b + a
        trackpadVirtualSnapshot = (combined, b.count, now)
        return (combined, b.count)
    }

    @objc private func handleSpaceDown() {
        commitAllPendingCharacterTouches()
        stopSpaceTrackpadTimer()
        spaceButton.setPressed(true)
        spaceTouchDownTime = ProcessInfo.processInfo.systemUptime
        isTrackpadMode = false
        didScrubTrackpadInCurrentTouch = false
        trackpadLastTranslation = .zero
        trackpadResidualX = 0
        trackpadResidualY = 0
        trackpadPreferredColumn = nil
        trackpadVirtualSnapshot = nil
        triggerHaptic()
        playClickIfEnabled(.modifier)

        spaceTrackpadTimer = Timer.scheduledTimer(withTimeInterval: 0.38, repeats: false) { [weak self] _ in
            guard let self, self.spaceButton.isHighlighted, !self.isTrackpadMode else { return }
            self.beginTrackpadMode(at: .zero, hapticTick: true)
        }
    }

    @objc private func handleSpaceUpInside() {
        stopSpaceTrackpadTimer()
        pendingSwipeAlternates = nil
        spaceButton.setPressed(false)
        guard !isTrackpadMode && !didScrubTrackpadInCurrentTouch else {
            didScrubTrackpadInCurrentTouch = false
            isTrackpadMode = false
            trackpadVirtualSnapshot = nil
            trackpadPreferredColumn = nil
            exitTrackpadVisuals()
            updateAutoShiftState()
            refreshPredictionsBar()
            return
        }

        let now = ProcessInfo.processInfo.systemUptime
        let beforeContext = currentBeforeContext()
        let rawBefore = beforeContext ?? ""
        lastDeletedRecovery = nil
        lastCaseCycledText = nil
        isManualShiftActive = false
        let autoSpaceSnapshot = lastAutoSpaceContext
        lastAutoSpaceContext = nil

        if let autoSpaced = autoSpaceSnapshot,
           (now - autoSpaced.timestamp) < 0.70,
           rawBefore == autoSpaced.text,
           rawBefore.hasSuffix(" ") {
            didJustInsertDoubleSpacePeriod = false
            lastSpaceTapTime = 0
            updateAutoShiftState(overrideContext: rawBefore)
            schedulePredictionsRefresh()
            return
        }

        let simulatedAfter: String

        // 0. Exact User Macro Trigger Auto-Expansion (@@, /iban, /adr)
        if let macro = predictor.exactMacroExpansion(beforeInput: beforeContext) {
            lastAutoCorrection = nil
            for _ in 0..<macro.triggerLength {
                textDocumentProxy.deleteBackward()
            }
            let inserted = macro.expansion + " "
            textDocumentProxy.insertText(inserted)
            simulatedAfter = String(rawBefore.dropLast(min(rawBefore.count, macro.triggerLength))) + inserted
            didJustInsertDoubleSpacePeriod = false
            lastSpaceTapTime = 0
        } else if settings.doubleSpacePeriod,
           (now - lastSpaceTapTime) < 0.30,
           let before = beforeContext,
           before.hasSuffix(" "),
           let prevChar = before.dropLast().last,
           (prevChar.isLetter || prevChar.isNumber) {
            lastAutoCorrection = nil
            textDocumentProxy.deleteBackward()
            textDocumentProxy.insertText(". ")
            simulatedAfter = String(before.dropLast()) + ". "
            didJustInsertDoubleSpacePeriod = true
            lastSpaceTapTime = 0
        } else if shouldAutoCorrectOnSpace,
                  let primary = middlePredictionSlot,
                  primary.replaceCount >= 2 {
            let parsed = TurkishPredictor.parseContext(beforeContext)
            for _ in 0..<primary.replaceCount {
                textDocumentProxy.deleteBackward()
            }
            textDocumentProxy.insertText(primary.insertion)
            simulatedAfter = String(rawBefore.dropLast(min(rawBefore.count, primary.replaceCount))) + primary.insertion
            let cleanWord = primary.insertion.trimmingCharacters(in: .whitespacesAndNewlines)
            if !parsed.currentPrefix.isEmpty,
               ShadowKeyText.lower(cleanWord) != ShadowKeyText.lower(parsed.currentPrefix) {
                lastAutoCorrection = AutoCorrectionUndoState(
                    originalTyped: parsed.currentPrefix,
                    insertedReplacement: primary.insertion,
                    previousWord: parsed.previousWord
                )
            } else {
                lastAutoCorrection = nil
            }
            if shouldLearnPersonalWords {
                predictor.recordWord(cleanWord, previousWord: parsed.previousWord)
            }
            didJustInsertDoubleSpacePeriod = false
            lastSpaceTapTime = now
        } else {
            lastAutoCorrection = nil
            if shouldLearnPersonalWords {
                predictor.recordCompletedBeforeSpace(beforeContext)
            }
            textDocumentProxy.insertText(" ")
            simulatedAfter = rawBefore + " "
            didJustInsertDoubleSpacePeriod = false
            lastSpaceTapTime = now
        }
        recordSimulatedContext(simulatedAfter)

        if page != .letters && page != .numberPad {
            page = .letters
            updateAutoShiftState(overrideContext: simulatedAfter)
            updateDesiredHeight()
            refreshAllKeysAndTheme()
        } else {
            updateAutoShiftState(overrideContext: simulatedAfter)
            schedulePredictionsRefresh()
        }
    }

    @objc private func handleSpaceUpOutside(_ sender: KeyControl, forEvent event: UIEvent?) {
        stopSpaceTrackpadTimer()
        spaceButton.setPressed(false)
        guard !isTrackpadMode && !didScrubTrackpadInCurrentTouch else {
            didScrubTrackpadInCurrentTouch = false
            isTrackpadMode = false
            trackpadVirtualSnapshot = nil
            trackpadPreferredColumn = nil
            exitTrackpadVisuals()
            updateAutoShiftState()
            refreshPredictionsBar()
            return
        }
        if let touch = event?.touches(for: sender)?.first {
            let pt = touch.location(in: sender)
            if sender.bounds.insetBy(dx: -26, dy: -28).contains(pt) {
                handleSpaceUpInside()
            }
        }
    }

    @objc private func handleSpaceCancel() {
        stopSpaceTrackpadTimer()
        spaceButton.setPressed(false)
        didScrubTrackpadInCurrentTouch = false
        trackpadVirtualSnapshot = nil
        trackpadPreferredColumn = nil
        if isTrackpadMode {
            isTrackpadMode = false
            exitTrackpadVisuals()
        }
    }

    @objc private func handleSpacePan(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: spaceButton)

        switch gesture.state {
        case .changed:
            let heldDuration = ProcessInfo.processInfo.systemUptime - spaceTouchDownTime
            // Require >=180ms hold before Spacebar turns into 2D Cursor Trackpad so fast "bu akşam" space slaps NEVER drop!
            if !isTrackpadMode && heldDuration >= 0.18 && hypot(translation.x, translation.y) > 13.0 {
                beginTrackpadMode(at: translation, hapticTick: false)
            }

            guard isTrackpadMode else { return }
            let incX = translation.x - trackpadLastTranslation.x
            let incY = translation.y - trackpadLastTranslation.y
            trackpadLastTranslation = translation

            // Dominant-axis cone filter prevents curved horizontal thumb scrubs from jumping lines
            // and prevents vertical pulls from drifting sideways off the sticky column.
            if abs(incX) > abs(incY) * 1.45 {
                trackpadResidualX += incX
                trackpadResidualY *= 0.5
            } else if abs(incY) > abs(incX) * 1.45 {
                trackpadResidualY += incY
                trackpadResidualX *= 0.5
            } else {
                trackpadResidualX += incX
                trackpadResidualY += incY
            }

            var didMoveCursor = false
            let now = ProcessInfo.processInfo.systemUptime

            let stepX = settings.cursorSpeed.pointsPerCharacter
            let stepsX = Int(trackpadResidualX / stepX)
            if stepsX != 0 {
                trackpadResidualX -= CGFloat(stepsX) * stepX
                trackpadPreferredColumn = nil
                let snap = currentTrackpadSnapshot()
                let nextCursor = max(0, min(snap.chars.count, snap.cursor + stepsX))
                trackpadVirtualSnapshot = (snap.chars, nextCursor, now)
                textDocumentProxy.adjustTextPosition(byCharacterOffset: stepsX)
                didMoveCursor = true
            }

            let stepY = settings.cursorSpeed.pointsPerLine
            let lineSteps = Int(trackpadResidualY / stepY)
            if lineSteps != 0 {
                trackpadResidualY -= CGFloat(lineSteps) * stepY
                let snap = currentTrackpadSnapshot()
                let kbWidth = view.bounds.width > 0 ? view.bounds.width : 393.0
                let estWrapCols = max(26, min(84, Int(round((kbWidth - 48.0) / 8.7))))
                let vertical = ShadowKeyText.verticalCursorOffset(
                    in: snap.chars,
                    cursorIndex: snap.cursor,
                    lineDelta: lineSteps,
                    preferredColumn: trackpadPreferredColumn,
                    wrapColumns: estWrapCols
                )
                trackpadPreferredColumn = vertical.preferredColumn
                if vertical.characterOffset != 0 {
                    let nextCursor = max(0, min(snap.chars.count, snap.cursor + vertical.characterOffset))
                    trackpadVirtualSnapshot = (snap.chars, nextCursor, now)
                    textDocumentProxy.adjustTextPosition(byCharacterOffset: vertical.characterOffset)
                    didMoveCursor = true
                }
            }

            if didMoveCursor {
                lastSimulatedContext = nil
                lastAutoSpaceContext = nil
                didJustInsertDoubleSpacePeriod = false
                if settings.haptic != .off && hasFullAccess {
                    selectionFeedback.selectionChanged()
                    selectionFeedback.prepare()
                }
            }

        case .ended, .cancelled, .failed:
            stopSpaceTrackpadTimer()
            spaceButton.setPressed(false)
            trackpadVirtualSnapshot = nil
            trackpadPreferredColumn = nil
            if isTrackpadMode {
                exitTrackpadVisuals()
                updateAutoShiftState()
                refreshPredictionsBar()
            }
            isTrackpadMode = false

        default:
            break
        }
    }

    private var currentSpacebarTitle: String? {
        if isTrackpadMode { return nil }
        if page == .numberPad { return "␣" }
        return settings.showSpacebarLabel ? "NumBoard" : nil
    }

    private func enterTrackpadVisuals() {
        spaceCornerBadge.isHidden = true
        spaceButton.text = nil
        UIView.animate(withDuration: 0.12) {
            for sub in self.keyGridContainer.subviews where sub !== self.spaceButton {
                sub.alpha = 0.16
            }
        }
    }

    private func exitTrackpadVisuals() {
        spaceCornerBadge.isHidden = (page == .numberPad)
        spaceButton.text = currentSpacebarTitle
        UIView.animate(withDuration: 0.14) {
            for sub in self.keyGridContainer.subviews {
                sub.alpha = 1.0
            }
        }
    }

    // MARK: - Hold-to-Delete + Swipe-Left Word-by-Word Delete

    @objc private func handleDeleteDown() {
        pendingSwipeAlternates = nil
        lastCommittedSwipeWord = nil
        lastCaseCycledText = nil
        lastDeletedRecovery = nil
        currentDeleteBurstBuffer = ""
        currentDeleteBurstWasScrubOrHold = false
        isDeleteWordScrub = false
        deleteScrubConsumedX = 0
        commitAllPendingCharacterTouches()
        deleteButton.setPressed(true)
        stopDeleteTimer()
        deleteRepeatTicks = 0

        // Feature: 1-Tap Backspace Auto-Correction Undo ("Merve " -> "Meyve " + ⌫ -> restores "Merve" & learns it!)
        if let undo = lastAutoCorrection,
           let before = currentBeforeContext(),
           before.hasSuffix(undo.insertedReplacement) {
            lastAutoCorrection = nil
            isManualShiftActive = false
            didJustInsertDoubleSpacePeriod = false
            triggerHaptic()
            playClickIfEnabled(.delete)
            for _ in 0..<undo.insertedReplacement.count {
                textDocumentProxy.deleteBackward()
            }
            textDocumentProxy.insertText(undo.originalTyped)
            let restoredContext = String(before.dropLast(undo.insertedReplacement.count)) + undo.originalTyped
            recordSimulatedContext(restoredContext)
            if shouldLearnPersonalWords {
                predictor.recordWord(undo.originalTyped, previousWord: undo.previousWord, boost: 3, teachSystemChecker: true)
            }
            updateAutoShiftState(overrideContext: restoredContext)
            refreshPredictionsBar()
            return
        }
        lastAutoCorrection = nil

        performSingleDelete(withHaptic: true)

        deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.36, repeats: false) { [weak self] _ in
            guard let self, !self.isDeleteWordScrub else { return }
            self.startRapidDeleteLoop(interval: 0.082)
        }
    }

    @objc private func handleDeleteUp() {
        deleteButton.setPressed(false)
        isDeleteWordScrub = false
        stopDeleteTimer()
        finalizeDeleteRecoveryIfNeeded()
        updateAutoShiftState()
        refreshPredictionsBar()
    }

    @objc private func handleDeletePan(_ pan: UIPanGestureRecognizer) {
        let tx = pan.translation(in: deleteButton).x
        switch pan.state {
        case .changed:
            if !isDeleteWordScrub && tx < -14 {
                isDeleteWordScrub = true
                deleteScrubConsumedX = -14
                stopDeleteTimer()
                selectionFeedback.prepare()
                deleteOneWordBackward()
            } else if isDeleteWordScrub {
                let leftward = -tx
                let stepPt: CGFloat = 24.0
                while leftward - deleteScrubConsumedX >= stepPt {
                    deleteScrubConsumedX += stepPt
                    deleteOneWordBackward()
                }
            }
        case .ended, .cancelled, .failed:
            deleteButton.setPressed(false)
            isDeleteWordScrub = false
            stopDeleteTimer()
            finalizeDeleteRecoveryIfNeeded()
            updateAutoShiftState()
            refreshPredictionsBar()
        default:
            break
        }
    }

    private func finalizeDeleteRecoveryIfNeeded() {
        defer {
            currentDeleteBurstBuffer = ""
            currentDeleteBurstWasScrubOrHold = false
        }
        guard currentDeleteBurstWasScrubOrHold,
              textDocumentProxy.isSecureTextEntry != true else { return }
        let trimmed = currentDeleteBurstBuffer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return }
        let recoverable = String(currentDeleteBurstBuffer.suffix(400))
        let exp = ProcessInfo.processInfo.systemUptime + 5.5
        lastDeletedRecovery = (text: recoverable, expiresAt: exp)
        DispatchQueue.main.asyncAfter(deadline: .now() + 5.6) { [weak self] in
            guard let self, let cur = self.lastDeletedRecovery else { return }
            if ProcessInfo.processInfo.systemUptime >= cur.expiresAt {
                self.lastDeletedRecovery = nil
                self.refreshPredictionsBar()
            }
        }
    }

    private func deleteOneWordBackward() {
        isManualShiftActive = false
        lastAutoSpaceContext = nil
        didJustInsertDoubleSpacePeriod = false
        guard let before = currentBeforeContext(), !before.isEmpty else { return }
        var chars = Array(before)
        var deleteCount = 0

        while let last = chars.last, last.isWhitespace, deleteCount < 8 {
            chars.removeLast()
            deleteCount += 1
        }
        if let last = chars.last {
            let deletingLetters = last.isLetter || last.isNumber
            while let cur = chars.last, deleteCount < 36 {
                if cur.isWhitespace { break }
                if deletingLetters && !(cur.isLetter || cur.isNumber || cur == "'" || cur == "’") { break }
                if !deletingLetters && (cur.isLetter || cur.isNumber) { break }
                chars.removeLast()
                deleteCount += 1
            }
        }
        guard deleteCount > 0 else { return }
        currentDeleteBurstWasScrubOrHold = true
        currentDeleteBurstBuffer = String(before.suffix(deleteCount)) + currentDeleteBurstBuffer
        for _ in 0..<deleteCount {
            textDocumentProxy.deleteBackward()
        }
        let remaining = String(chars)
        recordSimulatedContext(remaining)
        updateAutoShiftState(overrideContext: remaining)
        if settings.haptic != .off && hasFullAccess {
            selectionFeedback.selectionChanged()
            selectionFeedback.prepare()
        }
        refreshPredictionsBar()
    }

    private func startRapidDeleteLoop(interval: TimeInterval) {
        stopDeleteTimer()
        deleteTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.deleteRepeatTicks += 1
            if self.deleteRepeatTicks >= 3 {
                self.currentDeleteBurstWasScrubOrHold = true
            }
            if self.deleteRepeatTicks == 14 {
                self.startRapidDeleteLoop(interval: 0.044)
                return
            }
            if self.deleteRepeatTicks > 30 {
                self.performSingleDelete(withHaptic: false)
                self.performSingleDelete(withHaptic: false)
            } else {
                self.performSingleDelete(withHaptic: self.deleteRepeatTicks % 2 == 0)
            }
        }
    }

    private func stopDeleteTimer() {
        deleteTimer?.invalidate()
        deleteTimer = nil
    }

    private func performSingleDelete(withHaptic: Bool) {
        isManualShiftActive = false
        lastAutoSpaceContext = nil
        didJustInsertDoubleSpacePeriod = false
        if withHaptic {
            if deleteRepeatTicks == 0 {
                triggerHaptic()
                playClickIfEnabled(.delete)
            } else {
                if settings.haptic != .off && hasFullAccess {
                    lightImpact.impactOccurred(intensity: 0.55)
                }
                playClickIfEnabled(.delete, scale: 0.62)
            }
        }
        if let cur = currentBeforeContext(), let lastChar = cur.last {
            currentDeleteBurstBuffer = String(lastChar) + currentDeleteBurstBuffer
            recordSimulatedContext(String(cur.dropLast()))
        } else {
            lastSimulatedContext = nil
        }
        textDocumentProxy.deleteBackward()
    }

    // MARK: - Auto Shift

    private func updateAutoShiftState(overrideContext: String? = nil) {
        guard page == .letters, shiftMode != .capsLock else { return }
        if isManualShiftActive && shiftMode == .shifted { return }
        guard settings.autoCapitalize else {
            if shiftMode == .shifted {
                shiftMode = .lower
                updateLetterCaseFast()
            }
            return
        }
        if let capType = textDocumentProxy.autocapitalizationType, capType == UITextAutocapitalizationType.none {
            if shiftMode != .lower {
                shiftMode = .lower
                updateLetterCaseFast()
            }
            return
        }

        let context = overrideContext ?? currentBeforeContext()
        let shouldCap = ShadowKeyText.shouldAutoCapitalize(before: context)
        let target: ShiftMode = shouldCap ? .shifted : .lower
        if shiftMode != target {
            shiftMode = target
            updateLetterCaseFast()
        }
    }

    // MARK: - Clipboard Capture & Quick Paste

    @objc private func handlePasteboardChange() {
        if !Thread.isMainThread {
            DispatchQueue.main.async { [weak self] in
                self?.handlePasteboardChange()
            }
            return
        }
        syncClipboardIfNeeded()
        predictor.refreshClipboardOTP()
        dismissKeyboardControl.configureIcon(
            systemName: "keyboard.chevron.compact.down",
            color: palette.textPrimary.withAlphaComponent(0.82),
            pointSize: 15.5,
            weight: .medium
        )
        dismissKeyboardControl.isEnabled = true

        if isShowingClipboard {
            clipboardPanel.reload(hasFullAccess: hasFullAccess, background: palette.drawerBackground, isLight: isResolvedLightUI)
        }
        refreshAllKeysAndTheme()
    }

    private func syncClipboardIfNeeded() {
        guard hasFullAccess else { return }
        let pb = UIPasteboard.general
        let currentChange = pb.changeCount
        guard currentChange != store.lastPasteboardChangeCount else { return }
        guard pb.hasStrings, let copied = pb.string else {
            store.lastPasteboardChangeCount = currentChange
            return
        }
        store.captureClipboardString(copied, changeCount: currentChange)
    }

    @objc private func toggleClipboardView() {
        triggerHaptic()
        playClickIfEnabled(.modifier)
        setClipboardVisible(!isShowingClipboard)
    }

    private func checkExternalPasteboardChangeIfNeeded() {
        guard hasFullAccess else { return }
        if UIPasteboard.general.changeCount != store.lastPasteboardChangeCount {
            handlePasteboardChange()
        }
    }

    private func startClipboardWatchTimerIfNeeded() {
        stopClipboardWatchTimer()
        guard hasFullAccess else { return }
        clipboardWatchTimer = Timer.scheduledTimer(withTimeInterval: 0.65, repeats: true) { [weak self] _ in
            self?.checkExternalPasteboardChangeIfNeeded()
        }
    }

    private func stopClipboardWatchTimer() {
        clipboardWatchTimer?.invalidate()
        clipboardWatchTimer = nil
    }

    private func setClipboardVisible(_ visible: Bool) {
        if visible {
            cancelAllCharTouches()
        }
        isShowingClipboard = visible
        if visible {
            syncClipboardIfNeeded()
            clipboardPanel.reload(hasFullAccess: hasFullAccess, background: palette.drawerBackground, isLight: isResolvedLightUI)
            startClipboardWatchTimerIfNeeded()
        } else {
            stopClipboardWatchTimer()
        }
        keyGridContainer.isHidden = visible
        clipboardPanel.isHidden = !visible
        keyCallout.hide()
        refreshAllKeysAndTheme()
    }

    private func pinSelectionOrPasteboard() {
        triggerHaptic()
        if let selected = textDocumentProxy.selectedText, !selected.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            store.upsertSnippet(title: nil, text: selected, isPinned: true)
        } else if hasFullAccess, UIPasteboard.general.hasStrings, let str = UIPasteboard.general.string {
            store.lastPasteboardChangeCount = UIPasteboard.general.changeCount
            store.upsertSnippet(title: nil, text: str, isPinned: true)
        }
        dismissKeyboardControl.configureIcon(
            systemName: "keyboard.chevron.compact.down",
            color: palette.textPrimary.withAlphaComponent(0.82),
            pointSize: 15.5,
            weight: .medium
        )
        dismissKeyboardControl.isEnabled = true

        if isShowingClipboard {
            clipboardPanel.reload(hasFullAccess: hasFullAccess, background: palette.drawerBackground, isLight: isResolvedLightUI)
        }
        refreshAllKeysAndTheme()
    }

    // MARK: - Glide Word Commit

    @discardableResult
    private func commitGlideWord() -> Bool {
        isManualShiftActive = false
        lastDeletedRecovery = nil
        lastAutoSpaceContext = nil
        didJustInsertDoubleSpacePeriod = false
        let before = currentBeforeContext()
        let allCaps = (shiftMode == .capsLock)
        let shouldCap = allCaps || shiftMode == .shifted || (settings.autoCapitalize && ShadowKeyText.shouldAutoCapitalize(before: before))

        let decoded = swipeDecoder.decode(
            rawPath: glidePoints,
            predictor: predictor,
            capitalize: shouldCap,
            allCaps: allCaps
        )
        guard let winner = decoded.first, !winner.isEmpty else { return false }

        triggerHaptic()
        playClickIfEnabled()

        var needsLeadingSpace = false
        if let lastChar = before?.last {
            if lastChar.isLetter || lastChar.isNumber || "),.!?;:\"'…".contains(lastChar) {
                needsLeadingSpace = true
            }
        }
        if needsLeadingSpace {
            textDocumentProxy.insertText(" ")
        }
        textDocumentProxy.insertText(winner)
        let simulated = (before ?? "") + (needsLeadingSpace ? " " : "") + winner
        recordSimulatedContext(simulated)

        if shouldLearnPersonalWords {
            let parsedPrev = TurkishPredictor.parseContext(before).previousWord
            predictor.recordWord(winner, previousWord: parsedPrev, boost: 1)
        }

        if shiftMode == .shifted {
            shiftMode = .lower
        }
        updateAutoShiftState(overrideContext: simulated)

        let wLen = winner.count
        let alt1 = decoded.count > 1 ? decoded[1] : ""
        let alt2 = decoded.count > 2 ? decoded[2] : ""
        let bestRightAlt = !alt1.isEmpty ? alt1 : alt2
        lastCommittedSwipeWord = winner
        pendingSwipeAlternates = [
            PredictionSlot(display: alt2, insertion: alt2 + " ", replaceCount: alt2.isEmpty ? 0 : wLen),
            PredictionSlot(display: winner, insertion: " ", replaceCount: 0, isPrimary: true, isLiteralKeep: true),
            PredictionSlot(display: bestRightAlt, insertion: bestRightAlt + " ", replaceCount: bestRightAlt.isEmpty ? 0 : wLen)
        ]
        refreshAllKeysAndTheme()
        return true
    }

    @objc private func handleRightOneHandLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else { return }
        returnButton.setPressed(false)
        setOneHandedMode(settings.oneHandedMode == .right ? .off : .right)
    }

    @objc private func handleOneHandExpand() {
        setOneHandedMode(.off)
    }

    @objc private func handleOneHandSwapSide() {
        setOneHandedMode(settings.oneHandedMode == .right ? .left : .right)
    }

    private func setOneHandedMode(_ mode: OneHandedMode) {
        triggerHaptic()
        settings.oneHandedMode = mode
        store.saveSettings(settings)
        UIView.animate(withDuration: 0.18, delay: 0, options: [.curveEaseOut]) {
            self.refreshAllKeysAndTheme()
            self.view.layoutIfNeeded()
        }
    }

    // MARK: - Haptics & Audio

    private func prepareHaptics() {
        if hasFullAccess {
            StableKeySoundEngine.shared.prepareIfNeeded(enabled: settings.keyClickSound)
        }
        guard hasFullAccess, settings.haptic != .off else { return }
        switch settings.haptic {
        case .tok: rigidImpact.prepare()
        case .heavy: heavyImpact.prepare()
        case .medium: mediumImpact.prepare()
        case .light: lightImpact.prepare()
        case .off: break
        }
    }

    private func triggerHaptic() {
        guard hasFullAccess else { return }
        switch settings.haptic {
        case .off:
            break
        case .tok:
            rigidImpact.impactOccurred(intensity: 0.95)
            rigidImpact.prepare()
        case .heavy:
            heavyImpact.impactOccurred(intensity: 0.90)
            heavyImpact.prepare()
        case .medium:
            mediumImpact.impactOccurred(intensity: 0.75)
            mediumImpact.prepare()
        case .light:
            lightImpact.impactOccurred(intensity: 0.55)
            lightImpact.prepare()
        }
    }

    private func playClickIfEnabled(_ kind: KeySoundKind = .click, scale: Float = 1.0) {
        guard settings.keyClickSound else { return }
        if hasFullAccess {
            StableKeySoundEngine.shared.play(kind, scale: scale)
        } else {
            UIDevice.current.playInputClick()
        }
    }
}

// MARK: - Top-Expanded Hitbox Container (allows pulled-up -9pt top bar slots to receive all taps)

private final class PassthroughTopView: UIView {
    var onWindowAttachmentChanged: ((UIWindow?) -> Void)?

    override func didMoveToWindow() {
        super.didMoveToWindow()
        onWindowAttachmentChanged?(window)
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        let expanded = bounds.inset(by: UIEdgeInsets(top: -14, left: 0, bottom: 0, right: 0))
        return expanded.contains(point)
    }
}

// MARK: - Direct Multi-Touch Grid Container

private final class TouchForwardingGridView: UIView {
    var onTouchesBegan: ((Set<UITouch>, UIEvent?) -> Void)?
    var onTouchesMoved: ((Set<UITouch>, UIEvent?) -> Void)?
    var onTouchesEnded: ((Set<UITouch>, UIEvent?) -> Void)?
    var onTouchesCancelled: ((Set<UITouch>, UIEvent?) -> Void)?

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        onTouchesBegan?(touches, event)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        onTouchesMoved?(touches, event)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        onTouchesEnded?(touches, event)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        onTouchesCancelled?(touches, event)
    }
}

// MARK: - Borderless Predictive-Bar Top Slot Control ("Ben | Tamam | Sen" 1:1 style)

private final class TopSlotControl: UIControl {
    private let label = UILabel()
    private let iconView = UIImageView()

    override var isHighlighted: Bool {
        didSet {
            backgroundColor = isHighlighted ? UIColor(white: 0.5, alpha: 0.22) : .clear
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.cornerRadius = 8
        layer.cornerCurve = .continuous
        backgroundColor = .clear

        label.textAlignment = .center
        label.lineBreakMode = .byTruncatingTail
        label.numberOfLines = 1
        label.isUserInteractionEnabled = false
        addSubview(label)

        iconView.contentMode = .center
        iconView.isUserInteractionEnabled = false
        iconView.isHidden = true
        addSubview(iconView)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(text: String, color: UIColor, weight: UIFont.Weight, fontSize: CGFloat = 15.5) {
        iconView.isHidden = true
        label.isHidden = false
        label.text = text
        label.textColor = color
        label.font = .systemFont(ofSize: fontSize, weight: weight)
    }

    func configureIcon(systemName: String, color: UIColor, pointSize: CGFloat = 16.5, weight: UIImage.SymbolWeight = .medium) {
        label.isHidden = true
        iconView.isHidden = false
        iconView.tintColor = color
        let cfg = UIImage.SymbolConfiguration(pointSize: pointSize, weight: weight)
        iconView.image = UIImage(systemName: systemName, withConfiguration: cfg)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        label.frame = bounds.insetBy(dx: 6, dy: 0)
        iconView.frame = bounds
    }
}

// MARK: - 1:1 iOS 27 KeyControl (8.5pt Continuous Squircle + Zero Button-Shape Underlines + Full Gap Hitbox)

private final class KeyControl: UIControl {
    enum Kind {
        case character
        case special
        case space
        case returnKey
    }

    let kind: Kind
    var keyValue: String?
    var showsSecondaryHint: Bool = false {
        didSet { updateHintVisibility() }
    }
    var alternateValues: [String] = [] {
        didSet {
            hintLabel.text = alternateValues.first
            updateHintVisibility()
        }
    }
    private func updateHintVisibility() {
        let primaryAlt = alternateValues.first
        hintLabel.isHidden = !showsSecondaryHint || primaryAlt == nil || primaryAlt?.isEmpty == true
    }
    var hintColor: UIColor = UIColor(white: 1, alpha: 0.36) {
        didSet { hintLabel.textColor = hintColor }
    }
    var showsCallout = false
    var normalColor: UIColor = .black
    var pressedColor: UIColor = .darkGray
    var borderColor: UIColor = .clear {
        didSet { resolveDynamicLayerTraits() }
    }
    var lightModeShadowOpacity: Float = 0 {
        didSet { resolveDynamicLayerTraits() }
    }

    private func resolveDynamicLayerTraits() {
        layer.borderColor = borderColor.resolvedColor(with: traitCollection).cgColor
        let isDark = (traitCollection.userInterfaceStyle == .dark)
        if !isDark && lightModeShadowOpacity > 0 {
            layer.shadowColor = UIColor.black.cgColor
            layer.shadowOpacity = lightModeShadowOpacity
            layer.shadowOffset = CGSize(width: 0, height: 1)
            layer.shadowRadius = 0
            layer.masksToBounds = false
        } else {
            layer.shadowOpacity = 0
        }
    }

    private let titleLabel = UILabel()
    private let hintLabel = UILabel()
    private let symbolView = UIImageView()

    var text: String? {
        get { titleLabel.text }
        set {
            titleLabel.text = newValue
            titleLabel.isHidden = (newValue == nil)
        }
    }

    var font: UIFont {
        get { titleLabel.font }
        set { titleLabel.font = newValue }
    }

    var foregroundColor: UIColor = .white {
        didSet {
            titleLabel.textColor = foregroundColor
            symbolView.tintColor = foregroundColor
        }
    }

    init(kind: Kind) {
        self.kind = kind
        super.init(frame: .zero)
        layer.cornerRadius = 8.5
        layer.cornerCurve = .continuous
        isExclusiveTouch = false
        isMultipleTouchEnabled = true

        titleLabel.textAlignment = .center
        titleLabel.isUserInteractionEnabled = false
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.75
        addSubview(titleLabel)

        hintLabel.font = .systemFont(ofSize: 9.5, weight: .semibold)
        hintLabel.textAlignment = .right
        hintLabel.isUserInteractionEnabled = false
        hintLabel.isHidden = true
        addSubview(hintLabel)

        symbolView.contentMode = .center
        symbolView.isUserInteractionEnabled = false
        symbolView.isHidden = true
        addSubview(symbolView)

        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (self: Self, _) in
            self.resolveDynamicLayerTraits()
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        titleLabel.frame = bounds.insetBy(dx: 1, dy: 0)
        hintLabel.frame = CGRect(x: max(0, bounds.width - 14), y: 2, width: 11, height: 11)
        symbolView.frame = bounds
    }

    func setSymbol(_ systemName: String, pointSize: CGFloat, weight: UIImage.SymbolWeight) {
        let cfg = UIImage.SymbolConfiguration(pointSize: pointSize, weight: weight)
        symbolView.image = UIImage(systemName: systemName, withConfiguration: cfg)
        symbolView.isHidden = false
        titleLabel.isHidden = true
    }

    func clearSymbol() {
        symbolView.image = nil
        symbolView.isHidden = true
    }

    func setPressed(_ pressed: Bool) {
        backgroundColor = pressed ? pressedColor : normalColor
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        let expanded = bounds.insetBy(dx: -1.5, dy: -2.0)
        return expanded.contains(point)
    }
}

// MARK: - Single & Multi-Variant Reusable Apple Key Callout Strip

private final class KeyCalloutView: UIView {
    private let label = UILabel()
    private var optionLabels: [UILabel] = []
    private var optionCellCentersInCanvas: [CGFloat] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        layer.cornerRadius = 10
        layer.cornerCurve = .continuous
        layer.borderWidth = 0.6

        label.font = .systemFont(ofSize: 28, weight: .medium)
        label.textAlignment = .center
        addSubview(label)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show(text: String, above keyFrame: CGRect, in containerBounds: CGRect, isLight: Bool = false) {
        optionLabels.forEach { $0.isHidden = true }
        optionCellCentersInCanvas = []
        label.isHidden = false
        label.text = text
        backgroundColor = isLight ? UIColor.white : UIColor(white: 0.28, alpha: 0.98)
        layer.borderColor = isLight ? UIColor(white: 0.75, alpha: 1).cgColor : UIColor(white: 0.42, alpha: 1).cgColor
        label.textColor = isLight ? .black : .white

        let availableAbove = keyFrame.minY - 3
        let isTopRowConstrained = availableAbove < 50
        let h: CGFloat = isTopRowConstrained ? max(30, min(34, availableAbove - 2)) : 50
        let w: CGFloat = max(isTopRowConstrained ? 40 : 44, keyFrame.width + (isTopRowConstrained ? 12 : 16))
        label.font = .systemFont(ofSize: isTopRowConstrained ? 21 : 28, weight: .semibold)
        layer.cornerRadius = isTopRowConstrained ? 9 : 10

        let y = max(2.5, keyFrame.minY - h - (isTopRowConstrained ? 2.5 : 4))
        // Keep top-row callouts inside iOS 27's rounded glass platter corners (~24pt radius) so '1' and '0' never clip
        let horizontalMargin: CGFloat = (y < 16) ? 18 : 6
        let rawX = keyFrame.midX - w / 2
        let clampedX = min(max(horizontalMargin, rawX), containerBounds.width - w - horizontalMargin)

        frame = CGRect(x: clampedX, y: y, width: w, height: h)
        label.frame = bounds
        isHidden = false
    }

    func showVariants(_ options: [String], selectedIndex: Int, above keyFrame: CGRect, in containerBounds: CGRect, isLight: Bool = false) {
        guard !options.isEmpty else {
            hide()
            return
        }
        if options.count == 1 {
            show(text: options[0], above: keyFrame, in: containerBounds, isLight: isLight)
            // Subtle Apple selection accent when single long-press variant activates
            label.backgroundColor = UIColor.systemBlue
            label.textColor = .white
            label.layer.cornerRadius = layer.cornerRadius - 3
            label.layer.cornerCurve = .continuous
            label.layer.masksToBounds = true
            label.frame = bounds.insetBy(dx: 3.5, dy: 3.5)
            optionCellCentersInCanvas = [frame.midX]
            return
        }

        label.isHidden = true
        label.backgroundColor = .clear
        label.layer.masksToBounds = false

        backgroundColor = isLight ? UIColor.white : UIColor(white: 0.24, alpha: 0.98)
        layer.borderColor = isLight ? UIColor(white: 0.75, alpha: 1).cgColor : UIColor(white: 0.42, alpha: 1).cgColor

        while optionLabels.count < options.count {
            let lbl = UILabel()
            lbl.textAlignment = .center
            lbl.layer.cornerRadius = 7
            lbl.layer.cornerCurve = .continuous
            lbl.layer.masksToBounds = true
            addSubview(lbl)
            optionLabels.append(lbl)
        }
        for (i, lbl) in optionLabels.enumerated() where i >= options.count {
            lbl.isHidden = true
        }

        let availableAbove = keyFrame.minY - 3
        let isTopRowConstrained = availableAbove < 50
        let h: CGFloat = isTopRowConstrained ? max(32, min(36, availableAbove - 2)) : 46
        let y = max(2.5, keyFrame.minY - h - (isTopRowConstrained ? 2.5 : 4))
        let horizontalMargin: CGFloat = (y < 16) ? 18 : 6

        let maxAllowedW = max(80, containerBounds.width - horizontalMargin * 2)
        let pad: CGFloat = 4
        let rawCellW: CGFloat = options.count >= 6 ? 34 : 38
        let cellW = min(rawCellW, floor((maxAllowedW - pad * 2) / CGFloat(options.count)))
        let totalW = CGFloat(options.count) * cellW + pad * 2
        layer.cornerRadius = isTopRowConstrained ? 9 : 11

        // Match Apple's `Direction: left` for keys on the right half of the keyboard so option 0 sits right over the key and variants expand inward!
        let expandLeft = keyFrame.midX > (containerBounds.width * 0.56)
        let rawX = expandLeft ? (keyFrame.midX + cellW / 2 + pad - totalW) : (keyFrame.midX - cellW / 2 - pad)
        let clampedX = min(max(horizontalMargin, rawX), containerBounds.width - totalW - horizontalMargin)
        frame = CGRect(x: clampedX, y: y, width: totalW, height: h)

        var centers = [CGFloat](repeating: 0, count: options.count)
        let fontSz: CGFloat = isTopRowConstrained ? 18.5 : 21.5
        for idx in 0..<options.count {
            let visualSlot = expandLeft ? (options.count - 1 - idx) : idx
            let cellX = pad + CGFloat(visualSlot) * cellW
            let lbl = optionLabels[idx]
            lbl.isHidden = false
            lbl.text = options[idx]
            lbl.font = .systemFont(ofSize: fontSz, weight: idx == selectedIndex ? .semibold : .regular)
            lbl.frame = CGRect(x: cellX, y: 3.5, width: cellW, height: h - 7)
            if idx == selectedIndex {
                lbl.backgroundColor = UIColor.systemBlue
                lbl.textColor = .white
            } else {
                lbl.backgroundColor = .clear
                lbl.textColor = isLight ? .black : .white
            }
            centers[idx] = clampedX + cellX + cellW / 2
        }
        optionCellCentersInCanvas = centers
        isHidden = false
    }

    func nearestOptionIndex(forCanvasX x: CGFloat) -> Int {
        guard !optionCellCentersInCanvas.isEmpty else { return 0 }
        var bestIdx = 0
        var bestDist = CGFloat.greatestFiniteMagnitude
        for (i, cx) in optionCellCentersInCanvas.enumerated() {
            let d = abs(cx - x)
            if d < bestDist {
                bestDist = d
                bestIdx = i
            }
        }
        return bestIdx
    }

    func hide() {
        isHidden = true
        label.backgroundColor = .clear
        label.layer.masksToBounds = false
        optionCellCentersInCanvas = []
    }
}

// MARK: - 120Hz Smooth Tapering Comet Trail for Swipe-to-Type

private final class SwipeTrailView: UIView {
    var strokeColor: UIColor = UIColor(white: 1.0, alpha: 0.82)
    private var recentPoints: [CGPoint] = []
    private let maxTrailPoints = 26

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        isUserInteractionEnabled = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func appendPoint(_ pt: CGPoint) {
        alpha = 1.0
        isHidden = false
        if let last = recentPoints.last, hypot(pt.x - last.x, pt.y - last.y) < 2.5 {
            return
        }
        recentPoints.append(pt)
        if recentPoints.count > maxTrailPoints {
            recentPoints.removeFirst(recentPoints.count - maxTrailPoints)
        }
        setNeedsDisplay()
    }

    func fadeOut() {
        UIView.animate(withDuration: 0.16, animations: {
            self.alpha = 0.0
        }, completion: { _ in
            self.clearImmediately()
        })
    }

    func clearImmediately() {
        recentPoints.removeAll(keepingCapacity: true)
        isHidden = true
        setNeedsDisplay()
    }

    override func draw(_ rect: CGRect) {
        guard recentPoints.count >= 2, let ctx = UIGraphicsGetCurrentContext() else { return }
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        let total = recentPoints.count
        for i in 1..<total {
            let progress = CGFloat(i) / CGFloat(total - 1)
            let width = 1.2 + 5.2 * progress
            let segAlpha = 0.08 + 0.78 * (progress * progress)
            ctx.setStrokeColor(strokeColor.withAlphaComponent(segAlpha).cgColor)
            ctx.setLineWidth(width)
            ctx.beginPath()
            ctx.move(to: recentPoints[i - 1])
            ctx.addLine(to: recentPoints[i])
            ctx.strokePath()
        }
    }
}
