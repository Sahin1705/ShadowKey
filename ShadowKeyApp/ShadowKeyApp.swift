import SwiftUI
import UIKit
import CoreFoundation
import UniformTypeIdentifiers

struct NumBoardBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data = Data()) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

@main
struct ShadowKeyApp: App {
    var body: some Scene {
        WindowGroup {
            RootTabView()
        }
    }
}

// MARK: - ViewModel

@MainActor
final class AppViewModel: ObservableObject {
    @Published var settings: ShadowKeySettings {
        didSet {
            if !isApplyingExternalSettings {
                store.saveSettings(settings)
            }
        }
    }
    @Published var clips: [ClipItem] = []
    @Published var shortcuts: [TextShortcut] = []
    @Published var learnedWords: [LearnedWordEntry] = []
    @Published var isKeyboardEnabled = false
    @Published var toastMessage: String?

    private let store = ShadowKeyStore.shared
    private var isApplyingExternalSettings = false
    private var toastTask: Task<Void, Never>?

    init() {
        self.settings = store.loadSettings()
        refresh()
        registerDarwinSettingsObserver()
    }

    deinit {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterRemoveEveryObserver(center, Unmanaged.passUnretained(self).toOpaque())
    }

    private func registerDarwinSettingsObserver() {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        let observer = Unmanaged.passUnretained(self).toOpaque()
        let name = CFNotificationName(ShadowKeyStore.settingsChangedDarwinNotification as CFString)
        CFNotificationCenterAddObserver(
            center,
            observer,
            { _, observerPtr, _, _, _ in
                guard let observerPtr else { return }
                let vm = Unmanaged<AppViewModel>.fromOpaque(observerPtr).takeUnretainedValue()
                Task { @MainActor [weak vm] in
                    vm?.syncExternalSettingsIfNeeded()
                }
            },
            name.rawValue,
            nil,
            .deliverImmediately
        )
    }

    private func syncExternalSettingsIfNeeded() {
        learnedWords = store.loadLearnedWords()
        let latest = store.loadSettings()
        guard latest != settings else { return }
        isApplyingExternalSettings = true
        settings = latest
        isApplyingExternalSettings = false
    }

    func refresh() {
        isApplyingExternalSettings = true
        settings = store.loadSettings()
        isApplyingExternalSettings = false
        clips = store.loadClips()
        shortcuts = store.loadShortcuts()
        learnedWords = store.loadLearnedWords()
        checkKeyboardStatus()
    }

    func checkKeyboardStatus() {
        let modes = UITextInputMode.activeInputModes
        isKeyboardEnabled = modes.contains { mode in
            guard let id = mode.value(forKey: "identifier") as? String else { return false }
            return id.contains("com.sahin.shadowkey")
        }
    }

    func saveSnippet(id: UUID?, title: String, text: String) {
        store.upsertSnippet(id: id, title: title, text: text, isPinned: true)
        clips = store.loadClips()
        notifySuccess(id == nil ? "Sabit metin eklendi" : "Değişiklikler kaydedildi")
    }

    func togglePin(_ item: ClipItem) {
        let willPin = !item.isPinned
        store.togglePin(id: item.id)
        clips = store.loadClips()
        notifySuccess(willPin ? "Sabitlenenlere eklendi" : "Sabitleme kaldırıldı")
    }

    func deleteClip(_ item: ClipItem) {
        store.deleteClip(id: item.id)
        clips = store.loadClips()
        notifySuccess("Metin silindi")
    }

    func copyText(_ text: String, message: String = "Panoya kopyalandı") {
        UIPasteboard.general.string = text
        store.captureClipboardString(text, changeCount: UIPasteboard.general.changeCount)
        clips = store.loadClips()
        notifySuccess(message)
    }

    func clearUnpinned() {
        store.clearUnpinned()
        clips = store.loadClips()
        notifySuccess("Geçmiş temizlendi")
    }

    func resetLearnedWords() {
        store.resetLearnedWords()
        learnedWords = []
        notifySuccess("Kelime hafızası sıfırlandı")
    }

    func deleteLearnedWord(_ word: String) {
        if store.deleteLearnedWord(word) {
            learnedWords = store.loadLearnedWords()
            notifySuccess("“\(word)” hafızadan silindi")
        }
    }

    @discardableResult
    func addLearnedWord(_ rawWord: String) -> Bool {
        let clean = rawWord.trimmingCharacters(in: .whitespacesAndNewlines)
        guard store.addLearnedWord(clean) else {
            notifySuccess("Geçerli bir kelime girin (2–28 harf)")
            return false
        }
        learnedWords = store.loadLearnedWords()
        notifySuccess("“\(ShadowKeyText.lower(clean))” sözlüğe eklendi")
        return true
    }

    func makeBackupDocument() -> NumBoardBackupDocument? {
        guard let data = try? store.exportBackupData() else {
            notifySuccess("Yedek oluşturulamadı")
            return nil
        }
        return NumBoardBackupDocument(data: data)
    }

    func notifyBackupSaved() {
        notifySuccess("Yedek dosyası kaydedildi")
    }

    func importBackupFile(from url: URL) {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed { url.stopAccessingSecurityScopedResource() }
        }
        guard let data = try? Data(contentsOf: url),
              let summary = try? store.importBackupData(data) else {
            notifySuccess("Geçersiz yedek dosyası")
            return
        }
        refresh()
        notifySuccess("Yedek yüklendi (\(summary.clipsCount) pano, \(summary.shortcutsCount) kısayol)")
    }

    func saveShortcut(id: UUID?, trigger: String, expansion: String) {
        store.upsertShortcut(id: id, trigger: trigger, expansion: expansion)
        shortcuts = store.loadShortcuts()
        notifySuccess(id == nil ? "Kısayol eklendi" : "Kısayol güncellendi")
    }

    func deleteShortcut(_ sc: TextShortcut) {
        store.deleteShortcut(id: sc.id)
        shortcuts = store.loadShortcuts()
        notifySuccess("Kısayol silindi")
    }

    func playSelectionTap() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    func playHapticSample(_ level: HapticLevel) {
        switch level {
        case .off:
            break
        case .tok:
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.95)
        case .heavy:
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred(intensity: 0.90)
        case .medium:
            UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: 0.75)
        case .light:
            UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.55)
        }
    }

    func openSystemSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }

    private func notifySuccess(_ text: String) {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        toastTask?.cancel()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
            toastMessage = text
        }
        toastTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.22)) {
                toastMessage = nil
            }
        }
    }
}

// MARK: - Root 5-Tab Navigation (Klavyem, Kabin, Panom, Rehber, Ayarlar)

struct RootTabView: View {
    @StateObject private var vm = AppViewModel()
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("shadowkey.hasCompletedOnboarding.v1") private var hasCompletedOnboarding = false

    @State private var selectedTab = 0
    @State private var boothColorOverride: ColorScheme? = nil
    @State private var onboardingInitialStep: OnboardingStep?

    private var effectiveAppColorScheme: ColorScheme? {
        if selectedTab == 1, let preview = boothColorOverride {
            return preview
        }
        return vm.settings.appAppearanceMode.preferredColorScheme
    }

    private func syncNormalWindowAppearance(_ scheme: ColorScheme?) {
        let style: UIUserInterfaceStyle
        switch scheme {
        case .light: style = .light
        case .dark: style = .dark
        case nil: style = .unspecified
        @unknown default: style = .unspecified
        }
        for scene in UIApplication.shared.connectedScenes {
            guard let ws = scene as? UIWindowScene else { continue }
            for win in ws.windows where win.windowLevel == .normal {
                win.overrideUserInterfaceStyle = style
                win.backgroundColor = .systemGroupedBackground
            }
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $selectedTab) {
                HomeKeyboardTab(
                    vm: vm,
                    onOpenGuide: { selectedTab = 3 },
                    onOpenSetupDetails: { selectedTab = 3 },
                    onOpenBooth: { selectedTab = 1 }
                )
                .tabItem {
                    Label("Klavyem", systemImage: "keyboard.fill")
                }
                .tag(0)

                KeyboardBoothTab(
                    vm: vm,
                    previewColorScheme: $boothColorOverride,
                    onOpenGuide: { selectedTab = 3 }
                )
                .tabItem {
                    Label("Kabin", systemImage: "slider.horizontal.below.rectangle")
                }
                .tag(1)

                ClipboardAndShortcutsTab(
                    vm: vm,
                    onOpenGuide: { selectedTab = 3 }
                )
                .tabItem {
                    Label("Panom", systemImage: "doc.on.clipboard.fill")
                }
                .tag(2)

                GuideHubTab(
                    vm: vm,
                    onOpenWelcome: { onboardingInitialStep = .welcome }
                )
                .tabItem {
                    Label("Rehber", systemImage: "book.pages.fill")
                }
                .tag(3)

                TypingPreferencesTab(vm: vm)
                    .tabItem {
                        Label("Ayarlar", systemImage: "gearshape.fill")
                    }
                    .tag(4)
            }

            if let toast = vm.toastMessage {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text(toast)
                        .font(.subheadline.weight(.semibold))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
                )
                .shadow(color: .black.opacity(0.14), radius: 10, y: 4)
                .padding(.top, 8)
                .transition(.move(edge: .top).combined(with: .opacity))
                .allowsHitTesting(false)
            }
        }
        .preferredColorScheme(effectiveAppColorScheme)
        .onChange(of: selectedTab) { _, newTab in
            if newTab != 1 && boothColorOverride != nil {
                boothColorOverride = nil
            }
            syncNormalWindowAppearance(effectiveAppColorScheme)
        }
        .onChange(of: vm.settings.appAppearanceMode) { _, _ in
            syncNormalWindowAppearance(effectiveAppColorScheme)
        }
        .onAppear {
            syncNormalWindowAppearance(effectiveAppColorScheme)
            if !hasCompletedOnboarding {
                onboardingInitialStep = .welcome
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                vm.refresh()
            }
        }
        .fullScreenCover(item: $onboardingInitialStep) { startStep in
            WelcomeOnboardingView(vm: vm, initialStep: startStep) {
                hasCompletedOnboarding = true
                onboardingInitialStep = nil
            }
        }
    }
}

// MARK: - Tab 1: Klavyem (Durum, Görsel Tema & Boyut)

struct HomeKeyboardTab: View {
    @ObservedObject var vm: AppViewModel
    let onOpenGuide: () -> Void
    let onOpenSetupDetails: () -> Void
    let onOpenBooth: () -> Void

    private let themeColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            List {
                statusSection
                boothShortcutSection
                visualThemeSection
                sizeAndHandSection
            }
            .listStyle(.insetGrouped)
            .navigationTitle("NumBoard")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HelpToolbarButton(action: onOpenGuide)
                }
            }
        }
    }

    @ViewBuilder
    private var statusSection: some View {
        if vm.isKeyboardEnabled {
            Section {
                Button {
                    onOpenSetupDetails()
                } label: {
                    HStack(spacing: 14) {
                        AppleIconBadge(symbol: "checkmark.seal.fill", color: .green)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Klavyeniz Hazır ve Aktif")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text("Kurulum ve izin detayları için dokunun")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 4)
                }
                .buttonStyle(.plain)
            }
        } else {
            Section {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 12) {
                        AppleIconBadge(symbol: "sparkles", color: .blue)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Kurulum Bekleniyor")
                                .font(.headline)
                            Text("NumBoard'u etkinleştirmek için adımları izleyin.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }

                    SetupStepRow(number: "1", title: "Klavyelere Ekleyin", detail: "Ayarlar'da NumBoard → Klavyeler menüsünden NumBoard'u açın.")
                    SetupStepRow(number: "2", title: "Tam Erişimi Açın", detail: "Titreşim, ses ve pano geçmişi için \"Tam Erişim'e İzin Ver\"i açın.")
                    SetupStepRow(number: "3", title: "Yapıştırma İznini Açın", detail: "Ayarlar → Uygulamalar → NumBoard → Diğer uygulamalardan yapıştır → İzin Ver seçerek uyarıyı kapatın.")
                    SetupStepRow(number: "4", title: "Yerleşik Klavyeyi Kaldırın", detail: "Genel → Klavye → Klavyeler → Düzenle'den iOS klavyesini silip yalnızca NumBoard ve Emoji bırakın.")

                    BuiltInKeyboardInfoBox(actionTitle: nil, onAction: nil)

                    HStack(spacing: 10) {
                        Button {
                            onOpenSetupDetails()
                        } label: {
                            Text("Detaylı Rehber")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        Button {
                            vm.openSystemSettings()
                        } label: {
                            HStack(spacing: 6) {
                                Text("Ayarları Aç")
                                    .font(.subheadline.weight(.semibold))
                                Image(systemName: "arrow.up.right")
                                    .font(.caption.weight(.bold))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 6)
            }
        }
    }

    private var boothShortcutSection: some View {
        Section {
            Button(action: onOpenBooth) {
                HStack(spacing: 14) {
                    AppleIconBadge(symbol: "slider.horizontal.below.rectangle", color: .indigo)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Canlı Deneme Kabinini Aç")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text("Klavye açıkken milimetrik boyutu, tek el modunu ve hızınızı canlı test edin")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.vertical, 4)
            }
            .buttonStyle(.plain)
        }
    }

    private var visualThemeSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    ChoicePillButton(
                        title: "Otomatik",
                        icon: "circle.lefthalf.filled",
                        isSelected: vm.settings.appearanceMode == .system
                    ) {
                        vm.playSelectionTap()
                        vm.settings.appearanceMode = .system
                    }
                    ChoicePillButton(
                        title: "Açık Tema",
                        icon: "sun.max.fill",
                        isSelected: vm.settings.appearanceMode == .light
                    ) {
                        vm.playSelectionTap()
                        vm.settings.appearanceMode = .light
                    }
                    ChoicePillButton(
                        title: "Koyu Tema",
                        icon: "moon.stars.fill",
                        isSelected: vm.settings.appearanceMode == .dark
                    ) {
                        vm.playSelectionTap()
                        vm.settings.appearanceMode = .dark
                    }
                }

                LazyVGrid(columns: themeColumns, spacing: 12) {
                    ForEach(ThemeCardSpec.all) { spec in
                        ThemePreviewCard(
                            spec: spec,
                            appearanceMode: vm.settings.appearanceMode,
                            isSelected: vm.settings.theme == spec.theme
                        ) {
                            vm.playSelectionTap()
                            vm.settings.theme = spec.theme
                        }
                    }
                }
            }
            .padding(.vertical, 6)
        } header: {
            Text("Tema ve Tuş Stili")
        } footer: {
            Text("Otomatik seçeneği iPhone'un Gündüz/Gece moduna uyum sağlar; isterseniz klavyeyi her zaman Açık veya Koyu temaya sabitleyebilirsiniz.")
        }
    }

    private var sizeAndHandSection: some View {
        Section("Tuş Boyutu ve Tek El Kullanımı") {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    AppleIconBadge(symbol: "textformat.size", color: .indigo)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Klavye Boyutu")
                            .font(.body.weight(.medium))
                        Text("Daha rahat basmak için Büyük seçeneğini veya Kabin'deki ince ayarı kullanın")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                HStack(spacing: 8) {
                    ChoicePillButton(title: "Küçük", icon: nil, isSelected: vm.settings.heightPreset == .compact) {
                        vm.playSelectionTap()
                        vm.settings.heightPreset = .compact
                        vm.settings.heightOffset = 0
                    }
                    ChoicePillButton(title: "Normal", icon: nil, isSelected: vm.settings.heightPreset == .standard) {
                        vm.playSelectionTap()
                        vm.settings.heightPreset = .standard
                        vm.settings.heightOffset = 0
                    }
                    ChoicePillButton(title: "Büyük", icon: nil, isSelected: vm.settings.heightPreset == .tall) {
                        vm.playSelectionTap()
                        vm.settings.heightPreset = .tall
                        vm.settings.heightOffset = 0
                    }
                }
            }
            .padding(.vertical, 6)

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    AppleIconBadge(symbol: "hand.raised.fill", color: .teal)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Tek El Modu")
                            .font(.body.weight(.medium))
                        Text("Başparmağınızla tek elle rahat yetişmek için yaslayın")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                HStack(spacing: 8) {
                    ChoicePillButton(title: "Sol El", icon: "chevron.left", isSelected: vm.settings.oneHandedMode == .left) {
                        vm.playSelectionTap()
                        vm.settings.oneHandedMode = .left
                    }
                    ChoicePillButton(title: "Tam Ekran", icon: nil, isSelected: vm.settings.oneHandedMode == .off) {
                        vm.playSelectionTap()
                        vm.settings.oneHandedMode = .off
                    }
                    ChoicePillButton(title: "Sağ El", icon: "chevron.right", isSelected: vm.settings.oneHandedMode == .right) {
                        vm.playSelectionTap()
                        vm.settings.oneHandedMode = .right
                    }
                }
            }
            .padding(.vertical, 6)
        }
    }
}

// MARK: - Tab 2: Kabin (Canlı Boyutlandırma, Tek El, Alan Türü & Yazım Hızı Stüdyosu)

struct KeyboardBoothTab: View {
    @ObservedObject var vm: AppViewModel
    @Binding var previewColorScheme: ColorScheme?
    let onOpenGuide: () -> Void

    enum BoothInputMode: String, CaseIterable, Identifiable {
        case prose = "Yazı"
        case number = "Rakam"
        case email = "E-posta"
        case password = "Şifre"

        var id: String { rawValue }

        var icon: String {
            switch self {
            case .prose: return "text.cursor"
            case .number: return "number"
            case .email: return "at"
            case .password: return "lock.fill"
            }
        }

        var prompt: String {
            switch self {
            case .prose: return "Yazın, kaydırın, 1.000+2.000= veya /saat deneyin…"
            case .number: return "3×4 Rakam Tuş Takımını test edin…"
            case .email: return "@ ve .com kısayol tuşlarını test edin…"
            case .password: return "Şifre korumalı alanı test edin…"
            }
        }
    }

    @FocusState private var focusedMode: BoothInputMode?
    @State private var selectedMode: BoothInputMode = .prose
    @State private var boothText = ""
    @State private var typingStartTime: Date?
    @State private var liveWPM: Int = 0

    private var offsetSummaryText: String {
        let rounded = Int(vm.settings.heightOffset.rounded())
        if rounded == 0 { return "Standart" }
        return rounded > 0 ? "+\(rounded) pt" : "\(rounded) pt"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    inputStageCard
                    liveHeightCard
                    liveOneHandAndAppearanceCard
                }
                .padding(.horizontal, 14)
                .padding(.top, 8)
                .padding(.bottom, 18)
            }
            .scrollDismissesKeyboard(.never)
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Canlı Kabin")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if liveWPM > 0 {
                        Label("\(liveWPM) DKS", systemImage: "bolt.fill")
                            .font(.caption.monospacedDigit().weight(.bold))
                            .foregroundStyle(.orange)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        Button(focusedMode != nil ? "Gizle" : "Klavyeyi Aç") {
                            if focusedMode != nil {
                                focusedMode = nil
                            } else {
                                focusedMode = selectedMode
                            }
                        }
                        .font(.subheadline.weight(.semibold))

                        HelpToolbarButton(action: onOpenGuide)
                    }
                }
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                    if focusedMode == nil {
                        focusedMode = selectedMode
                    }
                }
            }
            .onDisappear {
                if previewColorScheme != nil {
                    previewColorScheme = nil
                }
                applyWindowInterfaceStyle(vm.settings.appAppearanceMode.preferredColorScheme)
            }
            .onChange(of: boothText) { _, newValue in
                updateWPM(for: newValue)
            }
        }
    }

    private var inputStageCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(BoothInputMode.allCases) { mode in
                        let active = (selectedMode == mode)
                        Button {
                            vm.playSelectionTap()
                            selectedMode = mode
                            boothText = ""
                            typingStartTime = nil
                            liveWPM = 0
                            focusedMode = mode
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: mode.icon)
                                    .font(.caption2.weight(.bold))
                                Text(mode.rawValue)
                                    .font(.caption.weight(.semibold))
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .foregroundStyle(active ? .white : .primary)
                            .background(active ? Color.accentColor : Color(.tertiarySystemFill), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            HStack(alignment: .top, spacing: 8) {
                Group {
                    switch selectedMode {
                    case .prose:
                        TextField(selectedMode.prompt, text: $boothText, axis: .vertical)
                            .focused($focusedMode, equals: .prose)
                            .lineLimit(2...5)
                    case .number:
                        TextField(selectedMode.prompt, text: $boothText)
                            .keyboardType(.decimalPad)
                            .focused($focusedMode, equals: .number)
                    case .email:
                        TextField(selectedMode.prompt, text: $boothText)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .focused($focusedMode, equals: .email)
                    case .password:
                        SecureField(selectedMode.prompt, text: $boothText)
                            .focused($focusedMode, equals: .password)
                    }
                }
                .font(.body)

                if !boothText.isEmpty {
                    Button {
                        boothText = ""
                        typingStartTime = nil
                        liveWPM = 0
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(10)
            .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var liveHeightCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Label("Canlı Klavye Boyutu", systemImage: "arrow.up.and.down.square.fill")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text(offsetSummaryText)
                    .font(.caption.monospacedDigit().weight(.semibold))
                    .foregroundStyle(.secondary)
                if Int(vm.settings.heightOffset.rounded()) != 0 {
                    Button("Sıfırla") {
                        vm.playSelectionTap()
                        vm.settings.heightOffset = 0
                    }
                    .font(.caption.weight(.semibold))
                }
            }

            HStack(spacing: 8) {
                ChoicePillButton(title: "Küçük", icon: nil, isSelected: vm.settings.heightPreset == .compact && Int(vm.settings.heightOffset.rounded()) == 0) {
                    vm.playSelectionTap()
                    vm.settings.heightPreset = .compact
                    vm.settings.heightOffset = 0
                }
                ChoicePillButton(title: "Normal", icon: nil, isSelected: vm.settings.heightPreset == .standard && Int(vm.settings.heightOffset.rounded()) == 0) {
                    vm.playSelectionTap()
                    vm.settings.heightPreset = .standard
                    vm.settings.heightOffset = 0
                }
                ChoicePillButton(title: "Büyük", icon: nil, isSelected: vm.settings.heightPreset == .tall && Int(vm.settings.heightOffset.rounded()) == 0) {
                    vm.playSelectionTap()
                    vm.settings.heightPreset = .tall
                    vm.settings.heightOffset = 0
                }
            }

            HStack(spacing: 8) {
                Image(systemName: "minus")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
                Slider(value: $vm.settings.heightOffset, in: -24...30, step: 2)
                Image(systemName: "plus")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var liveOneHandAndAppearanceCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                ForEach([
                    (nil as ColorScheme?, "Sistem", "circle.lefthalf.filled"),
                    (.light as ColorScheme?, "Gündüz", "sun.max.fill"),
                    (.dark as ColorScheme?, "Gece", "moon.stars.fill")
                ], id: \.1) { scheme, label, icon in
                    let active = (previewColorScheme == scheme)
                    Button {
                        vm.playSelectionTap()
                        previewColorScheme = scheme
                        applyWindowInterfaceStyle(scheme)
                        // Nudge keyboard session so RemoteKeyboardWindow outer capsule updates in lockstep
                        if let currentFocus = focusedMode {
                            focusedMode = nil
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
                                focusedMode = currentFocus
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: icon)
                                .font(.caption2.weight(.bold))
                            Text(label)
                                .font(.caption.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .foregroundStyle(active ? .white : .primary)
                        .background(active ? Color.indigo : Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 8) {
                ChoicePillButton(title: "Sol El", icon: "chevron.left", isSelected: vm.settings.oneHandedMode == .left) {
                    vm.playSelectionTap()
                    vm.settings.oneHandedMode = .left
                }
                ChoicePillButton(title: "Tam Ekran", icon: nil, isSelected: vm.settings.oneHandedMode == .off) {
                    vm.playSelectionTap()
                    vm.settings.oneHandedMode = .off
                }
                ChoicePillButton(title: "Sağ El", icon: "chevron.right", isSelected: vm.settings.oneHandedMode == .right) {
                    vm.playSelectionTap()
                    vm.settings.oneHandedMode = .right
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(ThemeCardSpec.all) { spec in
                        let selected = (vm.settings.theme == spec.theme)
                        Button {
                            vm.playSelectionTap()
                            vm.settings.theme = spec.theme
                        } label: {
                            Text(spec.shortTitle)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .foregroundStyle(selected ? .white : .primary)
                                .background(selected ? Color.accentColor : Color(.tertiarySystemFill), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    boothQuickToggle(
                        title: "1–0 Rakam Satırı",
                        icon: "number.square.fill",
                        isOn: vm.settings.showNumberRow
                    ) {
                        vm.playSelectionTap()
                        vm.settings.showNumberRow.toggle()
                    }

                    boothQuickToggle(
                        title: "Boşlukta NumBoard",
                        icon: "space",
                        isOn: vm.settings.showSpacebarLabel
                    ) {
                        vm.playSelectionTap()
                        vm.settings.showSpacebarLabel.toggle()
                    }

                    boothQuickToggle(
                        title: "Sembol İpuçları",
                        icon: "character.textbox",
                        isOn: vm.settings.showSymbolHints
                    ) {
                        vm.playSelectionTap()
                        vm.settings.showSymbolHints.toggle()
                    }

                    boothQuickToggle(
                        title: "Tuş Sesi",
                        icon: "speaker.wave.2.fill",
                        isOn: vm.settings.keyClickSound
                    ) {
                        vm.settings.keyClickSound.toggle()
                        if vm.settings.keyClickSound {
                            StableKeySoundEngine.shared.prepareIfNeeded(enabled: true)
                            StableKeySoundEngine.shared.play(.click)
                        } else {
                            vm.playSelectionTap()
                            StableKeySoundEngine.shared.deactivateSession()
                        }
                    }

                    Button {
                        let all = HapticLevel.allCases
                        let nextIdx = ((all.firstIndex(of: vm.settings.haptic) ?? 0) + 1) % all.count
                        let next = all[nextIdx]
                        vm.settings.haptic = next
                        vm.playHapticSample(next)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "iphone.radiowaves.left.and.right")
                            Text("Titreşim: \(vm.settings.haptic.friendlyTitle)")
                                .lineLimit(1)
                        }
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.orange.opacity(0.15), in: Capsule())
                        .foregroundStyle(.orange)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func boothQuickToggle(title: String, icon: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                Text(title)
                    .lineLimit(1)
            }
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .foregroundStyle(isOn ? .white : .primary)
            .background(isOn ? Color.indigo : Color(.tertiarySystemFill), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func applyWindowInterfaceStyle(_ scheme: ColorScheme?) {
        let style: UIUserInterfaceStyle
        switch scheme {
        case .light: style = .light
        case .dark: style = .dark
        case nil: style = .unspecified
        @unknown default: style = .unspecified
        }
        for scene in UIApplication.shared.connectedScenes {
            guard let ws = scene as? UIWindowScene else { continue }
            // Only modify the app's normal UIWindow — never touch UITextEffectsWindow / UIRemoteKeyboardWindow
            // (setting backgroundColor on system overlay windows paints an opaque curtain over the entire app!)
            for win in ws.windows where win.windowLevel == .normal {
                win.overrideUserInterfaceStyle = style
                win.backgroundColor = .systemGroupedBackground
            }
        }
    }

    private func updateWPM(for text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            typingStartTime = nil
            liveWPM = 0
            return
        }
        let now = Date()
        if typingStartTime == nil {
            typingStartTime = now
            return
        }
        guard let start = typingStartTime else { return }
        let elapsedMin = now.timeIntervalSince(start) / 60.0
        guard elapsedMin >= 0.03, trimmed.count >= 5 else { return }
        // Standard 5-char word equivalent for smooth Turkish WPM measurement
        let estimatedWords = Double(trimmed.count) / 5.0
        liveWPM = min(260, max(1, Int((estimatedWords / elapsedMin).rounded())))
    }
}

// MARK: - Tab 2: Panom & Kısayollar (Birleşik Sekme)

private enum ClipboardHubSection: String, CaseIterable, Identifiable {
    case clipboard = "Panom"
    case shortcuts = "Kısayollar"
    var id: String { rawValue }
}

struct ClipboardAndShortcutsTab: View {
    @ObservedObject var vm: AppViewModel
    let onOpenGuide: () -> Void
    @State private var activeSection: ClipboardHubSection = .clipboard

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Bölüm", selection: $activeSection) {
                    Text("Panom (\(vm.clips.count))").tag(ClipboardHubSection.clipboard)
                    Text("Kısayollar (\(vm.shortcuts.count))").tag(ClipboardHubSection.shortcuts)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 8)
                .background(Color(.systemGroupedBackground))

                if activeSection == .clipboard {
                    ClipboardManagerContent(vm: vm)
                } else {
                    ShortcutsManagerContent(vm: vm)
                }
            }
            .navigationTitle(activeSection == .clipboard ? "Panom" : "Kısayollar")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HelpToolbarButton(action: onOpenGuide)
                }
            }
        }
    }
}

private struct ClipboardManagerContent: View {
    @ObservedObject var vm: AppViewModel
    @State private var filterPinnedOnly = false
    @State private var editorItem: SnippetDraft?
    @State private var clipPendingDelete: ClipItem?
    @State private var confirmingClearHistory = false

    private var pinnedCount: Int {
        vm.clips.filter(\.isPinned).count
    }

    private var unpinnedCount: Int {
        vm.clips.filter { !$0.isPinned }.count
    }

    private var displayedClips: [ClipItem] {
        filterPinnedOnly ? vm.clips.filter(\.isPinned) : vm.clips
    }

    var body: some View {
        List {
                Section {
                    Button {
                        editorItem = SnippetDraft()
                    } label: {
                        HStack(spacing: 14) {
                            AppleIconBadge(symbol: "plus", color: .blue)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Yeni Sabit Metin Ekle")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(Color.accentColor)
                                Text("IBAN, açık adres veya sık kullandığınız bilgiler")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .padding(.vertical, 4)
                    }
                }

                if !vm.clips.isEmpty {
                    Section {
                        Picker("Görünüm", selection: $filterPinnedOnly) {
                            Text("Tümü (\(vm.clips.count))").tag(false)
                            Text("Sabitlenenler (\(pinnedCount))").tag(true)
                        }
                        .pickerStyle(.segmented)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 4, trailing: 0))
                    }
                }

                if displayedClips.isEmpty {
                    Section {
                        VStack(spacing: 12) {
                            Image(systemName: filterPinnedOnly ? "pin.slash" : "doc.on.clipboard")
                                .font(.system(size: 38))
                                .foregroundStyle(.secondary)
                            Text(filterPinnedOnly ? "Sabitlenmiş Metin Yok" : "Panonuz Henüz Boş")
                                .font(.headline)
                            Text("IBAN numaranızı veya ev adresinizi buraya ekleyin; klavyedeki pano tuşundan her yerde tek dokunuşla yapıştırın.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                    }
                } else {
                    Section(filterPinnedOnly ? "Sabitlenen Metinler" : "Kayıtlı Metinler") {
                        ForEach(displayedClips) { item in
                            ClipCardRow(
                                item: item,
                                onCopy: {
                                    vm.copyText(item.text)
                                },
                                onCopyCompactIBAN: (item.compactIBAN ?? item.compactPhone).map { compact in
                                    let msg = item.compactIBAN != nil ? "Boşluksuz IBAN kopyalandı" : "Boşluksuz numara kopyalandı"
                                    return { vm.copyText(compact, message: msg) }
                                },
                                onTogglePin: {
                                    vm.togglePin(item)
                                },
                                onEdit: {
                                    editorItem = SnippetDraft(from: item)
                                },
                                onDelete: {
                                    if item.isPinned {
                                        clipPendingDelete = item
                                    } else {
                                        vm.deleteClip(item)
                                    }
                                }
                            )
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    if item.isPinned {
                                        clipPendingDelete = item
                                    } else {
                                        vm.deleteClip(item)
                                    }
                                } label: {
                                    Label("Sil", systemImage: "trash")
                                }
                            }
                        }
                    }
                }

                if unpinnedCount > 0 {
                    Section {
                        Button(role: .destructive) {
                            confirmingClearHistory = true
                        } label: {
                            HStack(spacing: 12) {
                                AppleIconBadge(symbol: "trash.fill", color: .red)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Sabitlenmeyen Geçmişi Temizle")
                                        .font(.body.weight(.medium))
                                    Text("Sabitlediğiniz IBAN ve adresler silinmez (\(unpinnedCount) geçici kayıt)")
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .sheet(item: $editorItem) { draft in
                SnippetEditorSheet(draft: draft) { title, bodyText in
                    vm.saveSnippet(id: draft.existingID, title: title, text: bodyText)
                }
            }
            .confirmationDialog(
                "Sabit metin silinsin mi?",
                isPresented: Binding(
                    get: { clipPendingDelete != nil },
                    set: { if !$0 { clipPendingDelete = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Sabit Metni Sil", role: .destructive) {
                    if let target = clipPendingDelete {
                        vm.deleteClip(target)
                    }
                    clipPendingDelete = nil
                }
                Button("Vazgeç", role: .cancel) {
                    clipPendingDelete = nil
                }
            } message: {
                Text("Bu metni sabitlemiştiniz. Silerseniz klavye panonuzdan kaldırılır.")
            }
            .confirmationDialog(
                "Geçici kopyalar temizlensin mi?",
                isPresented: $confirmingClearHistory,
                titleVisibility: .visible
            ) {
                Button("Geçmişi Temizle", role: .destructive) {
                    vm.clearUnpinned()
                }
                Button("Vazgeç", role: .cancel) {}
            } message: {
                Text("Sabitlediğiniz IBAN ve adresler güvende kalır, yalnızca geçici kopyalar silinir.")
            }
    }
}

private struct ShortcutsManagerContent: View {
    @ObservedObject var vm: AppViewModel
    @State private var editorDraft: ShortcutDraft?

    private struct StarterTemplate: Identifiable {
        let id: String
        let trigger: String
        let label: String
        let placeholder: String
        let icon: String
        let color: Color
    }

    private let starters: [StarterTemplate] = [
        StarterTemplate(id: "email", trigger: "@@", label: "E-postam", placeholder: "ornek@gmail.com", icon: "envelope.fill", color: .blue),
        StarterTemplate(id: "iban", trigger: "/iban", label: "IBAN Numaram", placeholder: "TR00 0000 0000 0000 0000 0000 00", icon: "creditcard.fill", color: .green),
        StarterTemplate(id: "tracking", trigger: "/kargo", label: "Son Kopyalanan Kod ({pano})", placeholder: "Takip / referans kodunuz: {pano}", icon: "shippingbox.fill", color: .indigo),
        StarterTemplate(id: "home", trigger: "/ev", label: "Ev Adresim", placeholder: "Mahalle, sokak, bina ve daire no…", icon: "house.fill", color: .orange),
        StarterTemplate(id: "phone", trigger: "/tel", label: "Telefonum", placeholder: "05XX XXX XX XX", icon: "phone.fill", color: .purple)
    ]

    private var unusedStarters: [StarterTemplate] {
        let existing = Set(vm.shortcuts.map { ShadowKeyText.lower($0.trigger) })
        return starters.filter { !existing.contains(ShadowKeyText.lower($0.trigger)) }
    }

    var body: some View {
        List {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 12) {
                            AppleIconBadge(symbol: "bolt.fill", color: .orange)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Nasıl Çalışır?")
                                    .font(.headline)
                                Text("Kısa kodu yazıp boşluğa basın, uzun metniniz kendiliğinden yazılsın.")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        HStack(spacing: 10) {
                            Text("/iban")
                                .font(.subheadline.monospaced().weight(.bold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                .foregroundStyle(Color.accentColor)

                            Image(systemName: "arrow.right")
                                .font(.footnote.weight(.bold))
                                .foregroundStyle(.secondary)

                            Text("TR33 0006 1005…")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.primary)
                            Spacer()
                        }
                        .padding(10)
                        .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .padding(.vertical, 4)

                    Button {
                        editorDraft = ShortcutDraft()
                    } label: {
                        HStack(spacing: 14) {
                            AppleIconBadge(symbol: "plus", color: .blue)
                            Text("Yeni Kısayol Oluştur")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(Color.accentColor)
                            Spacer()
                        }
                        .padding(.vertical, 2)
                    }
                }

                if !unusedStarters.isEmpty {
                    Section {
                        ForEach(unusedStarters) { tpl in
                            Button {
                                editorDraft = ShortcutDraft(
                                    trigger: tpl.trigger,
                                    placeholderHint: tpl.placeholder,
                                    focusExpansionImmediately: true
                                )
                            } label: {
                                HStack(spacing: 12) {
                                    AppleIconBadge(symbol: tpl.icon, color: tpl.color)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(tpl.label) Ekle")
                                            .font(.body.weight(.medium))
                                            .foregroundStyle(.primary)
                                        Text("Klavyede \"\(tpl.trigger)\" yazınca otomatik doldurur")
                                            .font(.footnote)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "plus.circle.fill")
                                        .font(.title3)
                                        .foregroundStyle(Color.accentColor)
                                }
                                .padding(.vertical, 3)
                            }
                        }
                    } header: {
                        Text("Hazır Şablonlar (Tek Dokunuşla Ekle)")
                    }
                }

                if !vm.shortcuts.isEmpty {
                    Section("Kayıtlı Kısayollarım (\(vm.shortcuts.count))") {
                        ForEach(vm.shortcuts) { sc in
                            HStack(alignment: .center, spacing: 12) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(sc.trigger)
                                        .font(.subheadline.monospaced().weight(.bold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(Color.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                                        .foregroundStyle(Color.accentColor)

                                    Text(sc.expansion)
                                        .font(.body)
                                        .foregroundStyle(.primary)
                                        .lineLimit(3)
                                }

                                Spacer(minLength: 6)

                                HStack(spacing: 6) {
                                    Button {
                                        editorDraft = ShortcutDraft(existing: sc)
                                    } label: {
                                        Image(systemName: "pencil")
                                            .font(.subheadline.weight(.semibold))
                                            .frame(width: 34, height: 34)
                                            .background(Color(.tertiarySystemFill), in: Circle())
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Düzenle")

                                    Button(role: .destructive) {
                                        vm.deleteShortcut(sc)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.red)
                                            .frame(width: 34, height: 34)
                                            .background(Color.red.opacity(0.12), in: Circle())
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Sil")
                                }
                            }
                            .padding(.vertical, 4)
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    vm.deleteShortcut(sc)
                                } label: {
                                    Label("Sil", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .sheet(item: $editorDraft) { draft in
                ShortcutEditorSheet(draft: draft) { trigger, expansion in
                    vm.saveShortcut(id: draft.existingID, trigger: trigger, expansion: expansion)
                }
            }
    }
}

// MARK: - Tab 4: Ayarlar (Sade, Açıklamalı iOS Ayarları)

struct TypingPreferencesTab: View {
    @ObservedObject var vm: AppViewModel
    @State private var confirmingResetWords = false
    @State private var showingChangelog = false
    @State private var exportDocument: NumBoardBackupDocument?
    @State private var showingBackupExporter = false
    @State private var showingBackupImporter = false

    private var appVersionText: String {
        let ver = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "24"
        return "v\(ver) (Build \(build))"
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 8) {
                        ChoicePillButton(
                            title: "Otomatik",
                            icon: "circle.lefthalf.filled",
                            isSelected: vm.settings.appAppearanceMode == .system
                        ) {
                            vm.playSelectionTap()
                            vm.settings.appAppearanceMode = .system
                        }
                        ChoicePillButton(
                            title: "Açık Tema",
                            icon: "sun.max.fill",
                            isSelected: vm.settings.appAppearanceMode == .light
                        ) {
                            vm.playSelectionTap()
                            vm.settings.appAppearanceMode = .light
                        }
                        ChoicePillButton(
                            title: "Koyu Tema",
                            icon: "moon.stars.fill",
                            isSelected: vm.settings.appAppearanceMode == .dark
                        ) {
                            vm.playSelectionTap()
                            vm.settings.appAppearanceMode = .dark
                        }
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("Uygulama Teması")
                } footer: {
                    Text("NumBoard uygulamasının görünümünü sistemden bağımsız olarak Açık veya Koyu temaya sabitleyebilirsiniz.")
                }

                Section("Ses ve Titreşim") {
                    HStack(spacing: 13) {
                        AppleIconBadge(symbol: "iphone.radiowaves.left.and.right", color: .orange)
                        Picker(selection: $vm.settings.haptic) {
                            ForEach(HapticLevel.allCases, id: \.self) { level in
                                Text(level.friendlyTitle).tag(level)
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Tuş Titreşimi")
                                    .font(.body)
                                Text("Harflere basarken hissedilen dokunuş gücü")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .onChange(of: vm.settings.haptic) { _, newValue in
                            vm.playHapticSample(newValue)
                        }
                    }
                    .padding(.vertical, 2)

                    AppleSettingToggleRow(
                        symbol: "speaker.wave.2.fill",
                        color: .pink,
                        title: "Tuş Sesi",
                        subtitle: "Kendi kendine yükselmeyen, sabit seviyeli orijinal Apple tuş sesi",
                        isOn: $vm.settings.keyClickSound
                    )
                    .onChange(of: vm.settings.keyClickSound) { _, isOn in
                        if isOn {
                            StableKeySoundEngine.shared.prepareIfNeeded(enabled: true)
                            StableKeySoundEngine.shared.play(.click)
                        } else {
                            StableKeySoundEngine.shared.deactivateSession()
                        }
                    }
                }

                Section("Akıllı Yazım Yardımcıları") {
                    AppleSettingToggleRow(
                        symbol: "text.bubble.fill",
                        color: .blue,
                        title: "Kelime Önerileri",
                        subtitle: "Üst şeritte kelime tahminlerini ve gelen SMS kodlarını gösterir",
                        isOn: $vm.settings.predictiveText
                    )

                    if vm.settings.predictiveText {
                        AppleSettingToggleRow(
                            symbol: "wand.and.stars",
                            color: .indigo,
                            title: "Boşlukla Otomatik Düzelt",
                            subtitle: "Boşluğa basınca yanlış yazılan kelimeyi otomatik düzeltir",
                            isOn: $vm.settings.autoCorrectOnSpace
                        )
                    }

                    AppleSettingToggleRow(
                        symbol: "scope",
                        color: .purple,
                        title: "Akıllı Tuş Hedefleme",
                        subtitle: "Parmağınız komşu tuşa kaysa bile sıradaki en olası harfin dokunma alanını büyütür",
                        isOn: $vm.settings.smartKeyHitbox
                    )

                    AppleSettingToggleRow(
                        symbol: "hand.draw.fill",
                        color: .cyan,
                        title: "Kaydırarak Yazma",
                        subtitle: "Parmağınızı kaldırmadan harfler üzerinde gezdirerek yazın",
                        isOn: $vm.settings.swipeTyping
                    )

                    AppleSettingToggleRow(
                        symbol: "textformat.abc",
                        color: .green,
                        title: "Otomatik Büyük Harf",
                        subtitle: "Nokta, soru işareti ve yeni satırdan sonra büyük harfle başlar",
                        isOn: $vm.settings.autoCapitalize
                    )

                    AppleSettingToggleRow(
                        symbol: "smallcircle.filled.circle.fill",
                        color: .teal,
                        title: "Çift Boşlukla Nokta",
                        subtitle: "Boşluk tuşuna art arda iki kez basınca nokta koyar",
                        isOn: $vm.settings.doubleSpacePeriod
                    )
                }

                Section("Tuş Düzeni ve İmleç") {
                    AppleSettingToggleRow(
                        symbol: "number.square.fill",
                        color: .purple,
                        title: "Üstte Rakam Satırı (1–0)",
                        subtitle: "Harflerin üstünde her zaman rakam tuşlarını gösterir",
                        isOn: $vm.settings.showNumberRow
                    )

                    AppleSettingToggleRow(
                        symbol: "space",
                        color: .indigo,
                        title: "Boşluk Tuşunda NumBoard Yazısı",
                        subtitle: "Boşluk çubuğunun ortasında silik NumBoard imzasını gösterir",
                        isOn: $vm.settings.showSpacebarLabel
                    )

                    AppleSettingToggleRow(
                        symbol: "ellipsis.rectangle.fill",
                        color: .orange,
                        title: "Basılı Tutunca Noktalama",
                        subtitle: "Harflere basılı tutarak nokta, virgül ve soru işareti yazın",
                        isOn: $vm.settings.longPressSymbols
                    )

                    if vm.settings.longPressSymbols {
                        AppleSettingToggleRow(
                            symbol: "character.textbox",
                            color: .gray,
                            title: "Tuş Üstünde Sembolleri Göster",
                            subtitle: "Harflerin sağ üst köşesinde küçük noktalama ipuçları gösterir",
                            isOn: $vm.settings.showSymbolHints
                        )
                    }

                    HStack(spacing: 13) {
                        AppleIconBadge(symbol: "arrow.left.and.right.square.fill", color: .blue)
                        Picker(selection: $vm.settings.cursorSpeed) {
                            ForEach(CursorSpeed.allCases, id: \.self) { speed in
                                Text(speed.title).tag(speed)
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("İmleç Kaydırma Hızı")
                                    .font(.body)
                                Text("Boşluk tuşuna basılı tutup sağa-sola ve yukarı-aşağı çekerken imleç hızı")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 2)
                }

                Section("Hafıza ve Sistem") {
                    HStack(spacing: 13) {
                        AppleIconBadge(symbol: "clock.arrow.circlepath", color: .teal)
                        Picker("Pano Kayıt Kapasitesi", selection: $vm.settings.maxHistoryCount) {
                            Text("20 Kayıt").tag(20)
                            Text("40 Kayıt").tag(40)
                            Text("80 Kayıt").tag(80)
                        }
                    }

                    if let privacyURL = URL(string: "https://github.com/Sahin1705/ShadowKey/blob/main/PRIVACY_POLICY.md") {
                        Link(destination: privacyURL) {
                            HStack(spacing: 13) {
                                AppleIconBadge(symbol: "hand.raised.fill", color: .indigo)
                                Text("Gizlilik Politikası")
                                    .foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    }

                    Button {
                        if let doc = vm.makeBackupDocument() {
                            exportDocument = doc
                            showingBackupExporter = true
                        }
                    } label: {
                        HStack(spacing: 13) {
                            AppleIconBadge(symbol: "square.and.arrow.up.fill", color: .teal)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Verileri Yedekle (Dışa Aktar)")
                                    .foregroundStyle(.primary)
                                Text("Sabit IBAN, kısayol, ayar ve öğrenilen kelimeleri .json olarak kaydeder")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    .buttonStyle(.plain)

                    Button {
                        showingBackupImporter = true
                    } label: {
                        HStack(spacing: 13) {
                            AppleIconBadge(symbol: "square.and.arrow.down.fill", color: .green)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Yedekten Geri Yükle")
                                    .foregroundStyle(.primary)
                                Text("Mevcut kayıtlarınızı silmeden yedek dosyasındaki verileri birleştirir")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        LearnedWordsManagerView(vm: vm)
                    } label: {
                        HStack(spacing: 13) {
                            AppleIconBadge(symbol: "character.book.closed.fill", color: .purple)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Öğrenilen Kelimelerim")
                                    .foregroundStyle(.primary)
                                Text("Yanlış öğrenilen tekil kelimeleri arayın, silin veya özel kelime ekleyin")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if !vm.learnedWords.isEmpty {
                                Text("\(vm.learnedWords.count)")
                                    .font(.subheadline.monospacedDigit().weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 2)
                    }

                    Button(role: .destructive) {
                        confirmingResetWords = true
                    } label: {
                        HStack(spacing: 13) {
                            AppleIconBadge(symbol: "arrow.counterclockwise", color: .red)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Öğrenilen Kelimeleri Sıfırla")
                                    .font(.body)
                                Text("Klavyenin yazımınızdan öğrendiği kişisel kelimeleri temizler")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }

                Section {
                    HStack(spacing: 13) {
                        AppleIconBadge(symbol: "tag.fill", color: .blue)
                        Text("Yüklü Sürüm")
                        Spacer()
                        Text(appVersionText)
                            .font(.subheadline.monospacedDigit().weight(.semibold))
                            .foregroundStyle(.secondary)
                    }

                    Button {
                        showingChangelog = true
                    } label: {
                        HStack(spacing: 13) {
                            AppleIconBadge(symbol: "sparkles.rectangle.stack.fill", color: .purple)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Eklenen ve Değişen Yenilikler")
                                    .foregroundStyle(.primary)
                                Text("Son 10 sürümün tüm geliştirme geçmişi")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 2)
                    }
                    .buttonStyle(.plain)
                } header: {
                    Text("Sürüm ve Yenilikler")
                } footer: {
                    Text("NumBoard \(appVersionText) • %100 Cihaz İçi Türkçe Klavye")
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Ayarlar")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $showingChangelog) {
                ChangelogSheet(currentVersionText: appVersionText)
            }
            .fileExporter(
                isPresented: $showingBackupExporter,
                document: exportDocument,
                contentType: .json,
                defaultFilename: "NumBoard-Yedek.json"
            ) { result in
                if case .success = result {
                    vm.notifyBackupSaved()
                }
            }
            .fileImporter(
                isPresented: $showingBackupImporter,
                allowedContentTypes: [.json]
            ) { result in
                if case .success(let url) = result {
                    vm.importBackupFile(from: url)
                }
            }
            .confirmationDialog(
                "Öğrenilen kelimeler sıfırlansın mı?",
                isPresented: $confirmingResetWords,
                titleVisibility: .visible
            ) {
                Button("Kelime Hafızasını Sıfırla", role: .destructive) {
                    vm.resetLearnedWords()
                }
                Button("Vazgeç", role: .cancel) {}
            } message: {
                Text("Sabit metinleriniz ve kısayollarınız silinmez; yalnızca kişisel kelime tahmin hafızası sıfırlanır.")
            }
        }
    }
}

// MARK: - Sheets (Sabit Metin, Kısayol, Kurulum Rehberi)

private struct SnippetDraft: Identifiable {
    let id = UUID()
    var existingID: UUID?
    var title: String = ""
    var bodyText: String = ""

    init() {}

    init(from item: ClipItem) {
        self.existingID = item.id
        self.title = item.title ?? ""
        self.bodyText = item.text
    }
}

private struct SnippetEditorSheet: View {
    let draft: SnippetDraft
    let onSave: (String, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedBody: Bool
    @State private var title: String
    @State private var bodyText: String

    init(draft: SnippetDraft, onSave: @escaping (String, String) -> Void) {
        self.draft = draft
        self.onSave = onSave
        _title = State(initialValue: draft.title)
        _bodyText = State(initialValue: draft.bodyText)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Örn: Ziraat IBAN, Ev Adresim, İş E-postam", text: $title)
                        .font(.body)
                } header: {
                    Text("Başlık (İsteğe Bağlı)")
                } footer: {
                    Text("Panoda kolayca tanımanız için kısa bir isim verebilirsiniz.")
                }

                Section {
                    TextField("TR00 0000… veya kaydetmek istediğiniz metni yazın", text: $bodyText, axis: .vertical)
                        .focused($focusedBody)
                        .lineLimit(4...8)
                        .font(.body)

                    if UIPasteboard.general.hasStrings, bodyText.isEmpty {
                        PasteButton(payloadType: String.self) { strings in
                            if let first = strings.first {
                                bodyText = first
                            }
                        }
                        .buttonBorderShape(.capsule)
                    }
                } header: {
                    Text("Kaydedilecek Metin")
                }
            }
            .navigationTitle(draft.existingID == nil ? "Sabit Metin Ekle" : "Sabit Metni Düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        onSave(title, bodyText)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(bodyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if draft.existingID == nil {
                    focusedBody = true
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

private struct ShortcutDraft: Identifiable {
    let id = UUID()
    var existingID: UUID?
    var trigger: String = ""
    var expansion: String = ""
    var placeholderHint: String = "Tam e-posta, IBAN veya açık adresinizi yazın…"
    var focusExpansionImmediately = false

    init() {}

    init(trigger: String, placeholderHint: String, focusExpansionImmediately: Bool) {
        self.trigger = trigger
        self.placeholderHint = placeholderHint
        self.focusExpansionImmediately = focusExpansionImmediately
    }

    init(existing: TextShortcut) {
        self.existingID = existing.id
        self.trigger = existing.trigger
        self.expansion = existing.expansion
    }
}

private struct ShortcutEditorSheet: View {
    let draft: ShortcutDraft
    let onSave: (String, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: Field?
    @State private var trigger: String
    @State private var expansion: String

    private enum Field {
        case trigger
        case expansion
    }

    init(draft: ShortcutDraft, onSave: @escaping (String, String) -> Void) {
        self.draft = draft
        self.onSave = onSave
        _trigger = State(initialValue: draft.trigger)
        _expansion = State(initialValue: draft.expansion)
    }

    private var canSave: Bool {
        !trigger.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !expansion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Örn: @@, /iban, /ev, /tel", text: $trigger)
                        .focused($focusedField, equals: .trigger)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.body.monospaced().weight(.semibold))
                } header: {
                    Text("Kısa Kod")
                } footer: {
                    Text("Klavyede bu kısa kodu yazıp boşluğa bastığınızda aşağıdaki metne dönüşür.")
                }

                Section {
                    TextField(draft.placeholderHint, text: $expansion, axis: .vertical)
                        .focused($focusedField, equals: .expansion)
                        .lineLimit(3...7)
                        .font(.body)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach([("{pano}", "Son Kopya"), ("{saat}", "Saat"), ("{tarih}", "Tarih")], id: \.0) { token, label in
                                Button {
                                    expansion += (expansion.isEmpty || expansion.hasSuffix(" ")) ? token : " \(token)"
                                } label: {
                                    Text("+ \(token) (\(label))")
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Color.accentColor.opacity(0.14), in: Capsule())
                                        .foregroundStyle(Color.accentColor)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if UIPasteboard.general.hasStrings, expansion.isEmpty {
                        PasteButton(payloadType: String.self) { strings in
                            if let first = strings.first {
                                expansion = first
                            }
                        }
                        .buttonBorderShape(.capsule)
                    }
                } header: {
                    Text("Yerine Yazılacak Uzun Metin")
                } footer: {
                    Text("İpucu: Metnin içine {pano} eklerseniz son kopyaladığınız takip numarası veya bilgiyi cümlenin içine otomatik yerleştirir.")
                }
            }
            .navigationTitle(draft.existingID == nil ? "Kısayol Ekle" : "Kısayolu Düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        onSave(trigger, expansion)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(!canSave)
                }
            }
            .onAppear {
                focusedField = draft.focusExpansionImmediately ? .expansion : .trigger
            }
        }
        .presentationDetents([.medium, .large])
    }
}

// MARK: - First-Launch Welcome Onboarding & Detailed Setup Menu

enum OnboardingStep: String, Identifiable {
    case welcome
    case setup

    var id: String { rawValue }
}

private struct HelpToolbarButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "questionmark.circle")
                .font(.title3)
        }
        .accessibilityLabel("Tüm Özellikler ve Kullanım Rehberi")
    }
}

private struct WelcomeOnboardingView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("shadowkey.dismissedSetupLoopTip.v1") private var dismissedSetupLoopTip = false
    @State private var step: OnboardingStep
    let onFinish: () -> Void

    init(vm: AppViewModel, initialStep: OnboardingStep, onFinish: @escaping () -> Void) {
        self.vm = vm
        _step = State(initialValue: initialStep)
        self.onFinish = onFinish
    }

    var body: some View {
        NavigationStack {
            Group {
                switch step {
                case .welcome:
                    welcomePage
                case .setup:
                    setupDetailsPage
                }
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if step == .setup {
                        Button("Geri") {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                step = .welcome
                            }
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(step == .welcome ? "Atla" : "Kapat") {
                        onFinish()
                    }
                    .fontWeight(.medium)
                }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    vm.refresh()
                }
            }
        }
    }

    private var welcomePage: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 26) {
                    VStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [Color.blue, Color.indigo],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 84, height: 84)
                                .shadow(color: Color.blue.opacity(0.28), radius: 16, y: 8)

                            Image(systemName: "keyboard.fill")
                                .font(.system(size: 38, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                        .padding(.top, 18)

                        Text("NumBoard'a\nHoş Geldiniz")
                            .font(.largeTitle.weight(.bold))
                            .multilineTextAlignment(.center)

                        Text("Sade, hızlı ve günlük kullanımınızı kolaylaştıran Türkçe iPhone klavyesi.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }

                    VStack(alignment: .leading, spacing: 18) {
                        OnboardingFeatureRow(
                            symbol: "hand.draw.fill",
                            color: .blue,
                            title: "Akıllı Türkçe Yazım ve Kaydırma",
                            detail: "275.000+ kelimelik Türkçe sözlük, kaydırarak yazma ve cümle sonu akıllı noktalama."
                        )
                        OnboardingFeatureRow(
                            symbol: "doc.on.clipboard.fill",
                            color: .orange,
                            title: "Akıllı Pano, IBAN ve Kod Cımbızı",
                            detail: "Kopyaladığınız IBAN numaralarını boşluksuz yapıştırır, gelen SMS doğrulama kodlarını tek dokunuşla sunar."
                        )
                        OnboardingFeatureRow(
                            symbol: "text.badge.plus",
                            color: .green,
                            title: "Zaman Kazandıran Kısayollar",
                            detail: "\"/iban\" veya \"@@\" yazıp boşluğa basın; uzun e-posta ve adresleriniz anında yazılsın."
                        )
                        OnboardingFeatureRow(
                            symbol: "lock.shield.fill",
                            color: .indigo,
                            title: "%100 Cihaz İçi Tam Gizlilik",
                            detail: "Hesap açılmaz, internet bağlantısı veya sunucu kullanılmaz. Tüm verileriniz yalnızca iPhone'unuzda kalır."
                        )
                    }
                    .padding(20)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .padding(.horizontal, 20)
                }
                .padding(.bottom, 24)
            }

            VStack(spacing: 10) {
                Button {
                    withAnimation(.easeInOut(duration: 0.22)) {
                        step = .setup
                    }
                } label: {
                    Text("Kurulum Adımlarına Geç")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 16)
            .background(.bar)
        }
    }

    private var setupDetailsPage: some View {
        VStack(spacing: 0) {
            List {
                Section {
                    HStack(spacing: 14) {
                        AppleIconBadge(
                            symbol: vm.isKeyboardEnabled ? "checkmark.seal.fill" : "clock.badge.exclamationmark.fill",
                            color: vm.isKeyboardEnabled ? .green : .orange
                        )
                        VStack(alignment: .leading, spacing: 2) {
                            Text(vm.isKeyboardEnabled ? "NumBoard Etkinleştirildi" : "Etkinleştirme Bekleniyor")
                                .font(.body.weight(.semibold))
                            Text(vm.isKeyboardEnabled
                                 ? "Aşağıdaki Tam Erişim ve Yapıştırma adımlarını da kontrol edebilirsiniz."
                                 : "Ayarlar butonuna dokunup aşağıdaki adımları sırayla uygulayın.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Adım Adım Detaylı Kurulum") {
                    SetupDetailCardRow(
                        stepNumber: "1",
                        symbol: "keyboard.badge.ellipsis",
                        color: .blue,
                        title: "NumBoard Klavyesini Etkinleştirin",
                        instruction: "Aşağıdaki \"iPhone Ayarlarını Aç\" butonuna dokunun → Klavyeler menüsüne girin → \"NumBoard\" anahtarını açık konuma getirin. (Alternatif yol: Ayarlar → Genel → Klavye → Klavyeler → Yeni Klavye Ekle → NumBoard)"
                    )

                    SetupDetailCardRow(
                        stepNumber: "2",
                        symbol: "hand.tap.fill",
                        color: .green,
                        title: "Tam Erişim'e İzin Verin",
                        instruction: "Aynı ekranda \"Tam Erişim'e İzin Ver\" anahtarını açıp onaylayın. iOS, Tam Erişim kapalıyken klavyenin ana uygulamayla iletişimini engeller; tuş titreşimi, sabit tuş sesi, seçtiğiniz tema/boyut, kısayollar ve pano geçmişi bu izinle çalışır."
                    )

                    SetupDetailCardRow(
                        stepNumber: "3",
                        symbol: "doc.on.clipboard.fill",
                        color: .orange,
                        title: "\"Diğer uygulamalardan yapıştır\"ı İzin Ver Yapın",
                        instruction: "Ayarlar → Uygulamalar → NumBoard → Diğer uygulamalardan yapıştır yoluna girin ve \"Sor\" yerine \"İzin Ver\" olarak değiştirin."
                    )

                    PastePermissionExplanationCard()
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 8, trailing: 16))

                    SetupDetailCardRow(
                        stepNumber: "4",
                        symbol: "slider.horizontal.3",
                        color: .purple,
                        title: "Yerleşik iOS Klavyesini Kaldırın",
                        instruction: "Ayarlar → Genel → Klavye → Klavyeler → sağ üstten \"Düzenle\"ye dokunun ve iOS'un yerleşik Türkçe/İngilizce klavyesini silip yalnızca NumBoard ve Emoji bırakın."
                    )
                }

                if !vm.isKeyboardEnabled || !dismissedSetupLoopTip {
                    Section {
                        BuiltInKeyboardInfoBox(
                            actionTitle: vm.isKeyboardEnabled ? "Tamam, Yalnızca İkisi Ekli (Gizle)" : nil,
                            onAction: vm.isKeyboardEnabled ? { dismissedSetupLoopTip = true } : nil
                        )
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                    } header: {
                        Text("Kurulum İpucu")
                    }
                }

                Section {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "lock.fill")
                            .foregroundStyle(.secondary)
                            .padding(.top, 2)
                        Text("iOS, Tam Erişim açılırken standart bir güvenlik uyarısı gösterir. NumBoard hiçbir ağ veya sunucu iznine sahip değildir; yazdıklarınız telefonunuzdan dışarı çıkmaz.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                } header: {
                    Text("Gizlilik Güvencesi")
                }
            }
            .listStyle(.insetGrouped)

            VStack(spacing: 10) {
                Button {
                    vm.openSystemSettings()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "gear")
                        Text("iPhone Ayarlarını Aç")
                        Image(systemName: "arrow.up.right")
                            .font(.footnote.weight(.bold))
                    }
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    onFinish()
                } label: {
                    Text(vm.isKeyboardEnabled ? "Kurulumu Tamamla ve Başla" : "Uygulamaya Geç")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 14)
            .background(.bar)
        }
        .navigationTitle("Kurulum Detayları")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct OnboardingFeatureRow: View {
    let symbol: String
    let color: Color
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(color.gradient, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct SetupDetailCardRow: View {
    let stepNumber: String
    let symbol: String
    let color: Color
    let title: String
    let instruction: String

    var body: some View {
        HStack(alignment: .top, spacing: 13) {
            ZStack(alignment: .bottomTrailing) {
                AppleIconBadge(symbol: symbol, color: color)
                Text(stepNumber)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 15, height: 15)
                    .background(Color.primary.opacity(0.85), in: Circle())
                    .offset(x: 4, y: 4)
            }
            .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(instruction)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Tab 3: Rehber (Detaylı Kurulum, İzinler ve Tüm Özellikler)

private struct PastePermissionExplanationCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.shield.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.orange)
                Text("Yapıştırma İzni Neden \"İzin Ver\" Olmalı?")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary)
            }

            VStack(alignment: .leading, spacing: 8) {
                bulletRow(
                    icon: "bell.slash.fill",
                    color: .orange,
                    title: "Sürekli Çıkan Apple Uyarısını Kapatır",
                    text: "iOS bu ayarı varsayılan olarak \"Sor\" modunda tutar. \"İzin Ver\" yapılmazsa WhatsApp, Safari veya bankadan bir metin kopyalayıp klavyeyi her açtığınızda iOS ekranın ortasında onay penceresi çıkarır ve yazma hızınızı böler."
                )
                bulletRow(
                    icon: "key.fill",
                    color: .blue,
                    title: "SMS Kodu, IBAN Cımbızı ve Akıllı Pano İçin Gerekli",
                    text: "Üst çubukta tek dokunuşlu 6 haneli doğrulama kodunun (🔑 Kod), Boşluksuz IBAN butonunun, seçili metin Yapıştır tuşunun ve {pano} kısayollarının anında görünmesi için klavyenin panoyu kesintisiz okuyabilmesi gerekir."
                )
                bulletRow(
                    icon: "lock.fill",
                    color: .green,
                    title: "%100 Cihaz İçi — Dışarı Veri Çıkmaz",
                    text: "NumBoard internet izni içermez. Panodan okunan hiçbir metin sunucuya gönderilmez; yalnızca kendi iPhone'unuzdaki güvenli alanda tutulur ve istediğiniz an tek dokunuşla silinir."
                )
            }

            HStack(spacing: 6) {
                Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text("Yol: Ayarlar → Uygulamalar → NumBoard → Diğer uygulamalardan yapıştır → İzin Ver")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 2)
        }
        .padding(12)
        .background(Color.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.orange.opacity(0.24), lineWidth: 1)
        )
    }

    private func bulletRow(icon: String, color: Color, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: icon)
                .font(.caption.weight(.bold))
                .foregroundStyle(color)
                .frame(width: 16, alignment: .center)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(text)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct GuideEntry: Identifiable {
    let id = UUID()
    let category: String
    let symbol: String
    let color: Color
    let title: String
    let detail: String
}

struct GuideHubTab: View {
    @ObservedObject var vm: AppViewModel
    let onOpenWelcome: () -> Void

    @State private var searchQuery = ""
    @AppStorage("shadowkey.dismissedSetupLoopTip.v1") private var dismissedSetupLoopTip = false

    private static let categories = [
        "Pratik Parmak Hareketleri",
        "Akıllı Noktalama ve Büyük Harf",
        "Türkçe Tahmin ve Kaydırarak Yazma",
        "Akıllı Pano, IBAN ve Doğrulama Kodu",
        "Otomatik Kısayollar",
        "Görünüm, Titreşim ve Gizlilik"
    ]

    private static let allEntries: [GuideEntry] = [
        GuideEntry(
            category: "Pratik Parmak Hareketleri",
            symbol: "keyboard.chevron.compact.down",
            color: .blue,
            title: "Üst Şeritten Tek Dokunuşla Klavyeyi Kapatma",
            detail: "Pano simgesinin hemen yanındaki klavye indirme tuşuna dokunarak, klavyeyi zorunlu açık tutan uygulamalarda bile tek dokunuşta klavyeyi gizleyebilirsiniz."
        ),
        GuideEntry(
            category: "Pratik Parmak Hareketleri",
            symbol: "textformat.123",
            color: .orange,
            title: "123 Tuşuna Basılı Tutup Sürükleyerek Seçme",
            detail: "Sol alttaki 123 tuşuna basıp parmağınızı kaldırmadan istediğiniz noktalama işaretine veya rakama sürükleyip bırakın. İşaret anında yazılır ve klavye kendiliğinden harflere (ABC) döner. Sürüklerken #+= ve ±∞ üzerinden geçerek tüm ek sembol sayfalarına da ulaşabilirsiniz."
        ),
        GuideEntry(
            category: "Pratik Parmak Hareketleri",
            symbol: "space",
            color: .blue,
            title: "Boşluk Tuşu ile İmleç Taşıma (Trackpad)",
            detail: "Boşluk tuşuna kısa süre basılı tutup parmağınızı sağa veya sola kaydırarak imleci metnin içinde harf harf istediğiniz noktaya getirebilirsiniz."
        ),
        GuideEntry(
            category: "Pratik Parmak Hareketleri",
            symbol: "delete.left.fill",
            color: .red,
            title: "Silme Tuşundan Sola Kaydırarak Kelime Silme ve ↩ Geri Getir",
            detail: "⌫ Silme tuşuna basıp parmağınızı sola çektiğinizde kelimeleri bütün halinde siler. Yanlışlıkla fazla silerseniz üst sağ barda 5 saniyeliğine beliren \"↩ Geri Getir\" butonuyla tek dokunuşta geri alabilirsiniz."
        ),
        GuideEntry(
            category: "Pratik Parmak Hareketleri",
            symbol: "shift.fill",
            color: .indigo,
            title: "Seçili Metni ⇧ ile Büyük/Küçük Harfe Çevirme",
            detail: "Yazdığınız bir kelimeyi seçip ⇧ büyütme tuşuna her bastığınızda sırasıyla küçük harf → Baş Harfler Büyük → TÜMÜ BÜYÜK (Türkçe İ/ı uyumlu) olarak dönüştürür. Çift dokunuş Caps Lock kilidini açar."
        ),
        GuideEntry(
            category: "Pratik Parmak Hareketleri",
            symbol: "ellipsis.rectangle.fill",
            color: .purple,
            title: "Harflere Basılı Tutarak Hızlı Noktalama",
            detail: "123 sayfasına geçmeden harf tuşlarına kısa süre basılı tutarak nokta, virgül, soru işareti, ünlem veya @ gibi sembolleri yazabilirsiniz. Tuş üstündeki küçük sembol ipuçlarını Ayarlar'dan gizleyip açabilirsiniz."
        ),
        GuideEntry(
            category: "Pratik Parmak Hareketleri",
            symbol: "hand.raised.fill",
            color: .teal,
            title: "Tek El Modu (Sağ veya Sol El)",
            detail: "Büyük ekranda tek başparmakla rahat yazmak için uygulama ana ekranından veya klavyedeki ⏎ tuşuna basılı tutarak klavyeyi sağa ya da sola yaslayabilirsiniz."
        ),
        GuideEntry(
            category: "Akıllı Noktalama ve Büyük Harf",
            symbol: "checkmark.bubble.fill",
            color: .green,
            title: "1 Boşluk Sonrası Kelimeye Yapıştırma",
            detail: "Bir kelime yazıp 1 boşluk bıraktıktan sonra nokta, virgül, soru veya ünlem koyarsanız aradaki boşluğu otomatik silip işareti kelimenin sonuna bitişik yerleştirir (\"gidelim mi \" + \"?\" → \"gidelim mi? \")."
        ),
        GuideEntry(
            category: "Akıllı Noktalama ve Büyük Harf",
            symbol: "arrow.right.to.line",
            color: .cyan,
            title: "2 Boşluk Sonrası Ayrı Noktalama",
            detail: "Noktalama işaretinden önce bilerek boşluk bırakmak isterseniz 2 kez boşluğa basıp işareti koyun; kelimeye yapıştırmaz ve tek boşluk bırakarak devam eder (\"kelime  \" + \".\" → \"kelime .\")."
        ),
        GuideEntry(
            category: "Akıllı Noktalama ve Büyük Harf",
            symbol: "at",
            color: .blue,
            title: "E-posta ve İnternet Adresi Koruması (.com)",
            detail: "Noktadan hemen sonra boşluk bırakmadığınızda klavye büyük harfe geçmez; böylece e-posta ve site adreslerinde \".Com\" hatası oluşmaz. Yalnızca cümle sonu işareti + boşluk sonrasında büyük harfe geçer."
        ),
        GuideEntry(
            category: "Akıllı Noktalama ve Büyük Harf",
            symbol: "smallcircle.filled.circle.fill",
            color: .teal,
            title: "Çift Boşlukla Hızlı Nokta",
            detail: "Cümle sonunda boşluk tuşuna art arda iki kez dokunduğunuzda otomatik olarak nokta ve boşluk koyup yeni cümleyi büyük harfle başlatır."
        ),
        GuideEntry(
            category: "Pratik Parmak Hareketleri",
            symbol: "quote.opening",
            color: .pink,
            title: "Seçili Metni Tırnak veya Parantez İçine Alma",
            detail: "Bir kelimeyi veya cümleyi seçip \", ', (, [ veya { tuşuna bastığınızda metni silmek yerine otomatik olarak \"kelime\" veya (kelime) şeklinde iki yandan sarmalar."
        ),
        GuideEntry(
            category: "Pratik Parmak Hareketleri",
            symbol: "number.square.fill",
            color: .green,
            title: "E-posta / URL Tuşları ve Büyük 3×4 Rakam Takımı",
            detail: "E-posta ve adres çubuklarında boşluk tuşunun yanına otomatik @, / ve .com (.com.tr / .tr basılı tutma) gelir; telefon ve tutar kutularında ise büyük 3×4 sayısal tuş takımı açılır."
        ),
        GuideEntry(
            category: "Türkçe Tahmin ve Kaydırarak Yazma",
            symbol: "arrow.uturn.backward.circle.fill",
            color: .orange,
            title: "Otomatik Düzeltmeyi Tek ⌫ ile Geri Alma",
            detail: "Boşluğa bastığınızda klavye bir kelimeyi yanlışlıkla düzeltirse hemen ardından bir kez ⌫ Sil tuşuna basın; tek dokunuşta ilk yazdığınız kelimeye geri döner ve o kelimeyi hafızaya alır."
        ),
        GuideEntry(
            category: "Türkçe Tahmin ve Kaydırarak Yazma",
            symbol: "character.cursor.ibeam",
            color: .indigo,
            title: "Otomatik Özel İsim & Şehir Kesme Ayırıcı",
            detail: "Kesme işaretiyle uğraşmadan düz \"istanbula\", \"ankaradan\", \"türkiyenin\" veya \"ahmetle\" yazdığınızda üst barda \"İstanbul'a\", \"Ankara'dan\", \"Türkiye'nin\" olarak hazır sunar."
        ),
        GuideEntry(
            category: "Türkçe Tahmin ve Kaydırarak Yazma",
            symbol: "function",
            color: .teal,
            title: "Yazarken Satır İçi Hesap Makinesi",
            detail: "Uygulamadan çıkmadan metin kutusuna \"450+320=\" veya \"1450*1,20=\" yazdığınızda sonucu üst öneri çubuğunda anında hesaplayıp tek dokunuşla cevabı yazar."
        ),
        GuideEntry(
            category: "Türkçe Tahmin ve Kaydırarak Yazma",
            symbol: "face.smiling.fill",
            color: .yellow,
            title: "Türkçe Kelimeye Göre Akıllı Emoji Tahmini",
            detail: "Yazarken \"kalp\", \"tebrikler\", \"maşallah\", \"kahve\" gibi kelimelerde üst sağ öneri bölmesinde uyumlu emojiyi (❤️, 🎉, 🧿, ☕) hazır sunar; tüm emojiler için alttaki sistem tuşunu kullanabilirsiniz."
        ),
        GuideEntry(
            category: "Türkçe Tahmin ve Kaydırarak Yazma",
            symbol: "scope",
            color: .purple,
            title: "Görünmez Dinamik Tuş Büyütme (Akıllı Hedefleme)",
            detail: "Ekrandaki tuşlar sabit kalırken arka planda sıradaki en olası Türkçe harfin dokunma alanı büyütülür. Hızlı yazarken parmağınız komşu tuşun kenarına kaysa bile doğru harf yazılır."
        ),
        GuideEntry(
            category: "Türkçe Tahmin ve Kaydırarak Yazma",
            symbol: "hand.draw.fill",
            color: .cyan,
            title: "Kaydırarak Yazma (Glide Typing)",
            detail: "Parmağınızı ekrandan kaldırmadan kelimenin harfleri üzerinden gezdirerek tek hamlede tam kelimeler yazabilirsiniz. Alternatif tahmin üst sağ bölmede belirir."
        ),
        GuideEntry(
            category: "Türkçe Tahmin ve Kaydırarak Yazma",
            symbol: "text.bubble.fill",
            color: .blue,
            title: "500.000 Kelimelik Türkçe Sözlük, Atasözleri ve Kişisel Öğrenme",
            detail: "TDK ve günlük konuşma derleminden oluşan 500 bin kelimelik dil haznesi, konuşma kısaltmalarını (\"geliyrm\" → \"geliyorum\"), atasözleri ve deyimleri (\"geç olsun\" → \"güç olmasın\", \"sakla samanı\" → \"gelir zamanı\") tek dokunuşta tamamlar."
        ),
        GuideEntry(
            category: "Akıllı Pano, IBAN ve Doğrulama Kodu",
            symbol: "doc.on.clipboard.fill",
            color: .orange,
            title: "Üst Sol Pano Çekmecesi ve Sabitleme",
            detail: "Klavyenin üst şeridinin solundaki Pano simgesine dokunarak son kopyaladığınız metinleri görebilir, önemli bilgileri sabitleyerek silinmelerini önleyebilirsiniz."
        ),
        GuideEntry(
            category: "Akıllı Pano, IBAN ve Doğrulama Kodu",
            symbol: "creditcard.fill",
            color: .green,
            title: "Akıllı IBAN Cımbızı (Boşluksuz Yapıştırma)",
            detail: "Uzun bir mesajın içindeki TR... IBAN numarasını otomatik ayıklar. Panodaki \"Boşluksuz\" butonuyla banka uygulamalarına tek dokunuşta hatasız yapıştırabilirsiniz."
        ),
        GuideEntry(
            category: "Akıllı Pano, IBAN ve Doğrulama Kodu",
            symbol: "key.fill",
            color: .orange,
            title: "SMS Doğrulama Kodu (OTP) Yakalayıcı",
            detail: "Kopyaladığınız doğrulama mesajındaki 4–8 haneli güvenlik kodunu tanır ve üst öneri barında \"🔑 Kod\" olarak tek dokunuşla yapıştırmaya hazır çıkarır."
        ),
        GuideEntry(
            category: "Otomatik Kısayollar",
            symbol: "clock.fill",
            color: .teal,
            title: "Canlı Saat ve Tarih Kısayolları (/saat, /tarih, /bugün)",
            detail: "Herhangi bir metin kutusuna \"/saat\", \"/tarih\", \"/bugün\" veya \"/şimdi\" yazıp boşluğa bastığınızda o anın gerçek saat ve tarihini otomatik olarak yazar."
        ),
        GuideEntry(
            category: "Otomatik Kısayollar",
            symbol: "bolt.fill",
            color: .green,
            title: "Kısa Kod ve Dinamik {pano} Şablonları",
            detail: "Kısayollar sekmesinden \"@@\", \"/iban\", \"/kargo\" gibi kodlar tanımlayın. Metnin içine {pano}, {saat} veya {tarih} eklerseniz son kopyaladığınız kodu veya güncel zamanı cümlenin içine otomatik yerleştirir."
        ),
        GuideEntry(
            category: "Görünüm, Titreşim ve Gizlilik",
            symbol: "paintpalette.fill",
            color: .indigo,
            title: "4 Akıllı Tuş Stili, Canlı Boyut ve Tok Titreşim",
            detail: "Orijinal iOS, Derin Antrasit, Çerçevesiz Minimal ve Yüksek Kontrast stilleri iPhone'un Gündüz/Gece moduyla tek parça çalışır; Kabin içinden milimetrik boyutu ve Gündüz/Gece önizlemesini canlı deneyebilirsiniz."
        ),
        GuideEntry(
            category: "Görünüm, Titreşim ve Gizlilik",
            symbol: "lock.shield.fill",
            color: .blue,
            title: "Tam Cihaz İçi Gizlilik",
            detail: "NumBoard internet izni içermez ve hiçbir veriyi dış sunuculara aktarmaz. Pano geçmişiniz, kısayollarınız ve öğrenilen kelimeleriniz yalnızca kendi iPhone'unuzdaki güvenli uygulama grubunda tutulur."
        )
    ]

    private var filteredCategories: [(name: String, items: [GuideEntry])] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        return Self.categories.compactMap { cat in
            let items = Self.allEntries.filter { entry in
                guard entry.category == cat else { return false }
                if q.isEmpty { return true }
                return entry.title.localizedCaseInsensitiveContains(q)
                    || entry.detail.localizedCaseInsensitiveContains(q)
                    || entry.category.localizedCaseInsensitiveContains(q)
            }
            return items.isEmpty ? nil : (cat, items)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Section {
                        HStack(spacing: 14) {
                            AppleIconBadge(
                                symbol: vm.isKeyboardEnabled ? "checkmark.seal.fill" : "exclamationmark.triangle.fill",
                                color: vm.isKeyboardEnabled ? .green : .orange
                            )
                            VStack(alignment: .leading, spacing: 3) {
                                Text(vm.isKeyboardEnabled ? "NumBoard Klavyesi Etkin" : "Kurulum Henüz Tamamlanmadı")
                                    .font(.headline)
                                Text(vm.isKeyboardEnabled
                                     ? "Tam Erişim ve Yapıştırma iznini aşağıdan doğrulayabilirsiniz."
                                     : "iPhone Ayarları'ndan aşağıdaki 4 adımı sırayla tamamlayın.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 3)

                        Button {
                            vm.openSystemSettings()
                        } label: {
                            HStack(spacing: 13) {
                                AppleIconBadge(symbol: "gear", color: .blue)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("iPhone Klavye İzinlerini Aç")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(Color.accentColor)
                                    Text("Ayarlar → Uygulamalar → NumBoard ekranına doğrudan gider")
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 2)
                        }
                        .buttonStyle(.plain)
                    } header: {
                        Text("Kurulum Durumu")
                    }

                    Section {
                        SetupDetailCardRow(
                            stepNumber: "1",
                            symbol: "keyboard.badge.ellipsis",
                            color: .blue,
                            title: "NumBoard Klavyesini Etkinleştirin",
                            instruction: "Yukarıdaki \"iPhone Klavye İzinlerini Aç\" butonuna dokunun → Klavyeler menüsüne girin → \"NumBoard\" anahtarını açık konuma getirin. (Alternatif: Ayarlar → Genel → Klavye → Klavyeler → Yeni Klavye Ekle → NumBoard)"
                        )

                        SetupDetailCardRow(
                            stepNumber: "2",
                            symbol: "hand.tap.fill",
                            color: .green,
                            title: "Tam Erişim'e İzin Verin",
                            instruction: "Aynı ekranda \"Tam Erişim'e İzin Ver\" anahtarını açıp onaylayın. iOS, Tam Erişim kapalıyken klavyenin ana uygulamayla iletişimini keser; tuş titreşimi, sabit seviyeli tuş sesi, Kabin'de seçtiğiniz tema/boyut, kısayollar ve pano geçmişi bu izin olmadan çalışmaz."
                        )

                        SetupDetailCardRow(
                            stepNumber: "3",
                            symbol: "doc.on.clipboard.fill",
                            color: .orange,
                            title: "\"Diğer uygulamalardan yapıştır\"ı İzin Ver Yapın",
                            instruction: "Ayarlar → Uygulamalar → NumBoard → Diğer uygulamalardan yapıştır yoluna girin ve \"Sor\" yerine \"İzin Ver\" olarak seçin."
                        )

                        PastePermissionExplanationCard()
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 8, trailing: 16))

                        SetupDetailCardRow(
                            stepNumber: "4",
                            symbol: "slider.horizontal.3",
                            color: .purple,
                            title: "Yerleşik iOS Klavyesini Kaldırın (Önerilen)",
                            instruction: "Ayarlar → Genel → Klavye → Klavyeler → sağ üstten \"Düzenle\"ye dokunun ve iOS'un yerleşik Türkçe/İngilizce klavyesini silip yalnızca NumBoard ve Emoji bırakın. Böylece küre tuşuna basınca klavyeler birbirine karışmaz."
                        )
                    } header: {
                        Text("Adım Adım Detaylı Kurulum")
                    }

                    if !vm.isKeyboardEnabled || !dismissedSetupLoopTip {
                        Section {
                            BuiltInKeyboardInfoBox(
                                actionTitle: vm.isKeyboardEnabled ? "Tamam, Yalnızca İkisi Ekli (Gizle)" : nil,
                                onAction: vm.isKeyboardEnabled ? { dismissedSetupLoopTip = true } : nil
                            )
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                        } header: {
                            Text("Klavye Geçiş İpucu")
                        }
                    }

                    Section {
                        Button(action: onOpenWelcome) {
                            HStack(spacing: 13) {
                                AppleIconBadge(symbol: "sparkles", color: .indigo)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Hoş Geldiniz Tanıtımını Tekrar Göster")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text("Uygulama açılış turunu ve kurulum sihirbazını baştan açar")
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 3)
                        }
                        .buttonStyle(.plain)
                    } header: {
                        Text("Tanıtım Turu")
                    }
                }

                ForEach(filteredCategories, id: \.name) { group in
                    Section(group.name) {
                        ForEach(group.items) { item in
                            TipGuideRow(
                                symbol: item.symbol,
                                color: item.color,
                                title: item.title,
                                detail: item.detail
                            )
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .searchable(text: $searchQuery, prompt: "Özellik, izin veya hareket ara…")
            .navigationTitle("Rehber")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

// MARK: - Reusable Apple HIG Components

private struct BuiltInKeyboardInfoBox: View {
    let actionTitle: String?
    let onAction: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "info.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.blue)
                    .padding(.top, 1)

                VStack(alignment: .leading, spacing: 4) {
                    Text("İpucu: Yalnızca NumBoard ve Emoji Bırakın")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("Klavye geçişinin döngüye girmemesi için Ayarlar → Genel → Klavye → Klavyeler menüsünde iOS yerleşik klavyesini silip yalnızca NumBoard ve Emoji bırakmanız önerilir.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) {
                    pillBadge(title: "NumBoard", icon: "checkmark.circle.fill", color: .green)
                    pillBadge(title: "Emoji", icon: "checkmark.circle.fill", color: .green)
                    pillBadge(title: "iOS Klavye", icon: "xmark.circle.fill", color: .red)
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        pillBadge(title: "NumBoard", icon: "checkmark.circle.fill", color: .green)
                        pillBadge(title: "Emoji", icon: "checkmark.circle.fill", color: .green)
                    }
                    pillBadge(title: "iOS Klavye (Silin)", icon: "xmark.circle.fill", color: .red)
                }
            }

            if let actionTitle, let onAction {
                Button(action: onAction) {
                    HStack(spacing: 5) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption.weight(.bold))
                        Text(actionTitle)
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.blue)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.blue.opacity(0.09), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.blue.opacity(0.24), lineWidth: 0.8)
        )
    }

    private func pillBadge(title: String, icon: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
            Text(title)
                .lineLimit(1)
        }
        .font(.caption.weight(.semibold))
        .fixedSize(horizontal: true, vertical: false)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(color.opacity(0.15), in: Capsule())
        .foregroundStyle(color)
    }
}

private struct AppleIconBadge: View {
    let symbol: String
    let color: Color

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 14.5, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 30, height: 30)
            .background(color.gradient, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
    }
}

private struct AppleSettingToggleRow: View {
    let symbol: String
    let color: Color
    let title: String
    let subtitle: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            HStack(spacing: 13) {
                AppleIconBadge(symbol: symbol, color: color)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.body)
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(.vertical, 2)
    }
}

private struct ChoicePillButton: View {
    let title: String
    let icon: String?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let icon, title == "Sol El" {
                    Image(systemName: icon)
                        .font(.caption.weight(.bold))
                }
                Text(title)
                    .font(.subheadline.weight(isSelected ? .semibold : .medium))
                    .lineLimit(1)
                if let icon, title == "Sağ El" {
                    Image(systemName: icon)
                        .font(.caption.weight(.bold))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .foregroundStyle(isSelected ? .white : .primary)
            .background(
                isSelected ? Color.accentColor : Color(.tertiarySystemFill),
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
        }
        .buttonStyle(.plain)
    }
}

private struct SetupStepRow: View {
    let number: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Color.accentColor, in: Circle())
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Personal Learned Words Manager (Search, Single-Word Delete & Custom Word Teach)

private struct LearnedWordsManagerView: View {
    @ObservedObject var vm: AppViewModel
    @State private var searchText = ""
    @State private var newWordDraft = ""

    private var filteredWords: [LearnedWordEntry] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return vm.learnedWords }
        let foldedQ = TurkishPredictor.foldASCII(q)
        let lowerQ = ShadowKeyText.lower(q)
        return vm.learnedWords.filter { entry in
            entry.word.contains(lowerQ) || TurkishPredictor.foldASCII(entry.word).contains(foldedQ)
        }
    }

    var body: some View {
        List {
            Section {
                HStack(spacing: 10) {
                    TextField("Özel kelime ekle (soyad, marka, kısaltma)…", text: $newWordDraft)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .onSubmit {
                            submitNewWord()
                        }

                    Button {
                        submitNewWord()
                    } label: {
                        Text("Ekle")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .foregroundStyle(.white)
                            .background(
                                newWordDraft.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2
                                    ? Color.accentColor
                                    : Color.gray.opacity(0.45),
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(newWordDraft.trimmingCharacters(in: .whitespacesAndNewlines).count < 2)
                }
            } footer: {
                Text("Eklediğiniz kelimeler tahmin çubuğunda ve kaydırarak yazmada öncelik kazanır; tüm veriler %100 cihaz içinde tutulur.")
            }

            Section {
                if vm.learnedWords.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "character.book.closed")
                            .font(.system(size: 30))
                            .foregroundStyle(.secondary)
                        Text("Henüz Öğrenilen Kelime Yok")
                            .font(.subheadline.weight(.semibold))
                        Text("Siz yazdıkça veya yukarıdan ekledikçe kişisel kelimeleriniz burada listelenir.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 22)
                } else if filteredWords.isEmpty {
                    Text("“\(searchText)” ile eşleşen kelime bulunamadı.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 8)
                } else {
                    ForEach(filteredWords) { entry in
                        HStack(spacing: 12) {
                            Text(entry.word)
                                .font(.body.weight(.medium))

                            Spacer()

                            Text("\(entry.count)×")
                                .font(.caption.monospacedDigit().weight(.semibold))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color(.tertiarySystemFill), in: Capsule())

                            Button(role: .destructive) {
                                vm.playSelectionTap()
                                vm.deleteLearnedWord(entry.word)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.subheadline)
                                    .foregroundStyle(.red.opacity(0.85))
                                    .padding(4)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(entry.word) kelimesini sil")
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                vm.deleteLearnedWord(entry.word)
                            } label: {
                                Label("Sil", systemImage: "trash")
                            }
                        }
                    }
                }
            } header: {
                Text("Kişisel Sözlük (\(vm.learnedWords.count) / 15.000)")
            }
        }
        .navigationTitle("Öğrenilen Kelimelerim")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, prompt: "Kelimelerde ara…")
        .onAppear {
            vm.learnedWords = ShadowKeyStore.shared.loadLearnedWords()
        }
    }

    private func submitNewWord() {
        if vm.addLearnedWord(newWordDraft) {
            newWordDraft = ""
        }
    }
}

private struct TipGuideRow: View {
    let symbol: String
    let color: Color
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 13) {
            AppleIconBadge(symbol: symbol, color: color)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 3)
    }
}

private struct ClipCardRow: View {
    let item: ClipItem
    let onCopy: () -> Void
    let onCopyCompactIBAN: (() -> Void)?
    let onTogglePin: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    private var badgeInfo: (text: String, color: Color, icon: String)? {
        if let title = item.title, !title.isEmpty {
            return (title, .orange, "bookmark.fill")
        }
        if item.compactIBAN != nil {
            return ("Geçerli IBAN", .green, "checkmark.shield.fill")
        }
        if let warn = item.invalidIBANWarningText {
            return (warn, .red, "exclamationmark.triangle.fill")
        }
        if item.compactPhone != nil {
            return ("Telefon", .teal, "phone.fill")
        }
        if item.badgeLabel == "E-posta" {
            return ("E-posta", .blue, "envelope.fill")
        }
        if item.badgeLabel == "Link" {
            return ("Bağlantı", .indigo, "link")
        }
        return nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                if let badge = badgeInfo {
                    Label(badge.text, systemImage: badge.icon)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(badge.color.opacity(0.14), in: Capsule())
                        .foregroundStyle(badge.color)
                }

                // Also warn when a custom-titled pinned snippet contains a malformed/incomplete TR IBAN
                if item.title?.isEmpty == false, let warn = item.invalidIBANWarningText {
                    Label(warn, systemImage: "exclamationmark.triangle.fill")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.red.opacity(0.14), in: Capsule())
                        .foregroundStyle(.red)
                }

                if item.isPinned {
                    Label("Sabit", systemImage: "pin.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.orange)
                }

                Spacer()
            }

            Text(item.text)
                .font(.body)
                .foregroundStyle(.primary)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                Button(action: onCopy) {
                    Label("Kopyala", systemImage: "doc.on.doc")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color.accentColor.opacity(0.14), in: Capsule())
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)

                if let onCopyCompactIBAN {
                    Button(action: onCopyCompactIBAN) {
                        Text("Boşluksuz")
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 7)
                            .background(Color.green.opacity(0.14), in: Capsule())
                            .foregroundStyle(.green)
                    }
                    .buttonStyle(.plain)
                }

                Spacer()

                Button(action: onTogglePin) {
                    Image(systemName: item.isPinned ? "pin.fill" : "pin")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(item.isPinned ? .orange : .secondary)
                        .frame(width: 34, height: 34)
                        .background(
                            item.isPinned ? Color.orange.opacity(0.15) : Color(.tertiarySystemFill),
                            in: Circle()
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.isPinned ? "Sabitlemeyi Kaldır" : "Sabitle")

                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 34, height: 34)
                        .background(Color(.tertiarySystemFill), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Düzenle")

                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.red)
                        .frame(width: 34, height: 34)
                        .background(Color.red.opacity(0.12), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Sil")
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Visual Mini-Keyboard Theme Cards

private struct ThemeCardSpec: Identifiable {
    let theme: KeyboardTheme
    let shortTitle: String
    let subtitle: String
    let lightCanvas: Color
    let darkCanvas: Color
    let lightKey: Color
    let darkKey: Color
    let isBorderless: Bool

    var id: String { theme.rawValue }

    static let all: [ThemeCardSpec] = [
        ThemeCardSpec(
            theme: .iosAuto,
            shortTitle: "Orijinal iOS",
            subtitle: "Birebir Cam",
            lightCanvas: Color(red: 0.84, green: 0.85, blue: 0.87),
            darkCanvas: Color(red: 0.18, green: 0.18, blue: 0.19),
            lightKey: .white,
            darkKey: Color(white: 0.35),
            isBorderless: false
        ),
        ThemeCardSpec(
            theme: .softGraphite,
            shortTitle: "Derin Antrasit",
            subtitle: "Tok Kontrast",
            lightCanvas: Color(red: 0.84, green: 0.85, blue: 0.87),
            darkCanvas: Color(red: 0.18, green: 0.18, blue: 0.19),
            lightKey: Color(red: 0.94, green: 0.95, blue: 0.97),
            darkKey: Color(red: 0.11, green: 0.12, blue: 0.14),
            isBorderless: false
        ),
        ThemeCardSpec(
            theme: .minimalOLED,
            shortTitle: "Çerçevesiz",
            subtitle: "Sade Harfler",
            lightCanvas: Color(red: 0.85, green: 0.86, blue: 0.88),
            darkCanvas: Color(red: 0.16, green: 0.16, blue: 0.17),
            lightKey: Color.black.opacity(0.06),
            darkKey: Color.white.opacity(0.08),
            isBorderless: true
        ),
        ThemeCardSpec(
            theme: .pureOLED,
            shortTitle: "Yüksek Kontrast",
            subtitle: "Saf Siyah / Beyaz",
            lightCanvas: Color(red: 0.84, green: 0.85, blue: 0.87),
            darkCanvas: Color(red: 0.17, green: 0.17, blue: 0.18),
            lightKey: .white,
            darkKey: Color(white: 0.04),
            isBorderless: false
        )
    ]
}

private extension KeyboardAppearanceMode {
    var preferredColorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

private struct ThemePreviewCard: View {
    let spec: ThemeCardSpec
    let appearanceMode: KeyboardAppearanceMode
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                miniKeyboardPreview
                    .frame(height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.6)
                    )

                HStack(alignment: .center, spacing: 6) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(spec.shortTitle)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        Text(spec.subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 2)
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(isSelected ? Color.accentColor : Color(.tertiaryLabel))
                }
            }
            .padding(10)
            .background(
                Color(.tertiarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 13, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }

    private var miniKeyboardPreview: some View {
        ZStack {
            Group {
                switch appearanceMode {
                case .system:
                    HStack(spacing: 0) {
                        spec.lightCanvas
                        spec.darkCanvas
                    }
                case .light:
                    spec.lightCanvas
                case .dark:
                    spec.darkCanvas
                }
            }

            VStack(spacing: 4) {
                HStack(spacing: 3.5) {
                    ForEach(0..<6, id: \.self) { idx in
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(keyFill(forColumn: idx, total: 6))
                            .frame(height: 11)
                    }
                }
                HStack(spacing: 3.5) {
                    ForEach(0..<5, id: \.self) { idx in
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(keyFill(forColumn: idx, total: 5))
                            .frame(height: 11)
                    }
                }
                HStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(appearanceMode == .dark ? spec.darkKey : spec.lightKey)
                        .frame(width: 18, height: 11)
                    Group {
                        switch appearanceMode {
                        case .system:
                            HStack(spacing: 0) {
                                spec.lightKey
                                spec.darkKey
                            }
                        case .light:
                            spec.lightKey
                        case .dark:
                            spec.darkKey
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
                    .frame(maxWidth: .infinity)
                    .frame(height: 11)
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(Color.accentColor)
                        .frame(width: 22, height: 11)
                }
            }
            .padding(6)
        }
    }

    private func keyFill(forColumn idx: Int, total: Int) -> Color {
        switch appearanceMode {
        case .light: return spec.lightKey
        case .dark: return spec.darkKey
        case .system: return idx < (total / 2) ? spec.lightKey : spec.darkKey
        }
    }
}

private extension HapticLevel {
    var friendlyTitle: String {
        switch self {
        case .off: return "Kapalı"
        case .light: return "Hafif"
        case .medium: return "Orta"
        case .tok: return "Tok"
        case .heavy: return "Güçlü"
        }
    }
}

// MARK: - Last 10 Versions Changelog Sheet

private struct AppReleaseNote: Identifiable {
    let version: String
    let build: String
    let title: String
    let highlights: [String]
    let isCurrent: Bool

    var id: String { version }

    static let history: [AppReleaseNote] = [
        AppReleaseNote(
            version: "v1.0",
            build: "Build 32",
            title: "App Store Yayın Adayı & Küre Tuşu (Guideline 4.4.1) Desteği",
            highlights: [
                "Home tuşlu iPhone ve iPad uyumluluk ekranlarında (needsInputModeSwitchKey) otomatik Next Keyboard küre tuşu (handleInputModeList) eklendi.",
                "Tüm proje hedefleri iPhone (TARGETED_DEVICE_FAMILY = 1) olarak eşitlendi ve sürüm 1.0'a yükseltildi."
            ],
            isCurrent: true
        ),
        AppReleaseNote(
            version: "v0.32",
            build: "Build 31",
            title: "Ayarlar'da Uygulama Teması Seçici (Otomatik / Açık / Koyu)",
            highlights: [
                "Ayarlar sekmesine NumBoard uygulamasının kendi görünümü için Otomatik, Açık Tema ve Koyu Tema seçici eklendi."
            ],
            isCurrent: false
        ),
        AppReleaseNote(
            version: "v0.31",
            build: "Build 30",
            title: "Klavyem Sekmesine Otomatik / Açık / Koyu Tema Seçici",
            highlights: [
                "Klavyem sekmesindeki tuş stili kartlarının üstüne Otomatik (Sistem), Açık Tema ve Koyu Tema seçici eklendi; önizleme kartları seçilen moda göre canlı güncellenir."
            ],
            isCurrent: false
        ),
        AppReleaseNote(
            version: "v0.30",
            build: "Build 29",
            title: "Kararlı Sistem Teması Eşitlemesi & Kabin Siyah Ekran Düzeltmesi",
            highlights: [
                "Klavye açılışında XPC pencere bağlanmadan önce traitCollection'ın belirsiz (.unspecified) dönmesi sebebiyle oluşan rastgele beyaz/koyu tema kayması giderildi; görünüm artık viewDidAppear, layout ve textWillChange anlarında birebir kilitlenir.",
                "Kabin sekmesinde Sistem / Gündüz / Gece modlarına geçerken sistem klavye katman penceresinin (UITextEffectsWindow) boyanmasıyla oluşan siyah ekran hatası giderildi."
            ],
            isCurrent: false
        ),
        AppReleaseNote(
            version: "v0.29",
            build: "Build 28",
            title: "1:1 Orijinal iOS Sembol Dizilimi, Uzun Basış Şeridi & ±∞ Ek Sayfası",
            highlights: [
                "123 ve #+= sembol sayfalarındaki tüm rakam ve işaretler, yerleşik iOS Türkçe klavyesiyle %100 birebir aynı 4 satırlı konumlara (1–0 / - / : ; ( ) ₺ & @ \" / . , ? ! ' ve [ ] { } # % ^ * + = / _ \\ | ~ < > € $ £ •) oturtuldu.",
                "Orijinal iOS uzun basış çoklu seçim şeridi (0 → °, ₺ → $ € ¥ £ ₽ ₩, \" → ” “ » «, ' → ’ ‘ `, . → …, a/i/u → â/î/û) eklendi.",
                "#+= sayfasının altındaki ±∞ tuşuyla matematik, ok, kripto ve telif simgeleri (₿, ±, ×, ÷, ≈, ≠, ≤, ≥, √, ∞, ←, →, ↑, ↓, ©, ®, ™) 3. ek sembol sayfasına taşındı."
            ],
            isCurrent: false
        ),
        AppReleaseNote(
            version: "v0.28",
            build: "Build 27",
            title: "2 Boyutlu (Yukarı/Aşağı & Sağ/Sol) Boşluk Trackpad",
            highlights: [
                "Boşluk tuşuna basılı tutup yukarı ve aşağı çekildiğinde hem alt satırlara (Enter) hem de uzun paragraflardaki sarılmış satırlara (word-wrap) aynı sütun hizasını koruyarak geçiş yapar.",
                "Eksen konisi filtresi sayesinde yatay kelime kaydırmalarında yanlışlıkla üst satıra atlamaz, dikey çekişlerde ise sağa-sola kaymadan düz iner/çıkar."
            ],
            isCurrent: false
        ),
        AppReleaseNote(
            version: "v0.27",
            build: "Build 26",
            title: "Sabit Seviyeli Apple Tuş Sesi, Seçim Barı, MOD-97 IBAN & Sözlük Yönetimi",
            highlights: [
                "Orijinal iOS harf, silme ve boşluk/özel tuş sesleri eklendi; bildirim geldiğinde veya ses %100 açıkken kendi kendine yükselmeyen sabit ses seviyesi motoru kuruldu.",
                "Metin seçildiğinde üst şerit otomatik olarak tek dokunuşluk 'Kopyala | Kes | Yapıştır' hızlı eylem barına dönüşür.",
                "Pano ve Panom sekmesine çevrimdışı ISO 13616 MOD-97 gerçek IBAN doğrulaması (✓ Geçerli IBAN / ⚠️ Eksik veya Hatalı IBAN uyarısı) eklendi.",
                "Ayarlar → Öğrenilen Kelimelerim ekranı ile tüm hafızayı sıfırlamadan tekil kelimeleri arama, silme ve özel kelime ekleme desteği getirildi.",
                "iOS 27 Karanlık ve Renkli ana ekran uygulama ikonu varyantları ile Türkçe TestFlight yerelleştirme bildirimleri eklendi."
            ],
            isCurrent: false
        ),
        AppReleaseNote(
            version: "v0.26",
            build: "Build 25",
            title: "Hızlı İşaretlendirme Sonrası Otomatik Boşluk",
            highlights: [
                "123 tuşuna basılı tutup kaydırarak (veya 123'ü basılı tutup diğer parmakla dokunarak / harflere uzun basarak) virgül, nokta, soru ve ünlem işareti konulduğunda arkasına otomatik boşluk eklenir ve cümle sonlarında büyük harf açılır.",
                "Sayısal ifadeler (14,50 / 1.000 / 14:30) ile e-posta/URL yazımı bozulmaz; refleksle fazladan basılan boşluk tuşu çift boşluk üretmez."
            ],
            isCurrent: false
        ),
        AppReleaseNote(
            version: "v0.25",
            build: "Build 24",
            title: "Kabin Köşe Boşluğu & Pano Kavis Hizası",
            highlights: [
                "Kabin ekranında klavye açıldığında yuvarlak klavye köşelerinin dışındaki üçgen boşlukta kalan beyaz pencere zemini (.ignoresSafeArea) giderildi.",
                "Üst şeritteki Pano simgesine kavisli sol üst köşeye göre 5pt optik nefes payı eklendi."
            ],
            isCurrent: false
        ),
        AppReleaseNote(
            version: "v0.24",
            build: "Build 23",
            title: "Akıllı Gündüz/Gece Tuş Stilleri & Sıfır Çerçeve Farkı",
            highlights: [
                "Telefon Açık moddayken koyu temaların dış iOS kapsülünde beyaz çerçeve oluşturmasına yol açan ayrı Açık/Koyu zemin ayrımı kaldırılarak, iOS 27 dış camıyla %100 tek parça çalışan 4 akıllı Tuş Stili'ne (Orijinal iOS, Derin Antrasit, Çerçevesiz, Yüksek Kontrast) geçildi.",
                "Kabin sekmesine 'Sistem / ☀️ Gündüz / 🌙 Gece' canlı önizleme anahtarı eklendi; basıldığında iOS dış kapsülü ve 😊/🎤 barı dahil tüm klavye tek parça halinde mod değiştirir."
            ],
            isCurrent: false
        ),
        AppReleaseNote(
            version: "v0.23",
            build: "Build 22",
            title: "1:1 Yerleşik iOS 27 Renk Kalibrasyonu & Yuvarlak Kapsül Uyumu",
            highlights: [
                "Telefon Koyu moddayken 'iOS Açık' seçildiğinde arka planın koyu kalıp üst şerit yazılarının okunmamasına ve özel tuşların koyu grileşmesine yol açan renk hatası giderildi (#D4D6DB zemin, #FFFFFF harfler, #AEB3BE özel tuşlar).",
                "iOS Koyu ve Otomatik temalar gerçek iOS 27 Liquid Glass piksel değerlerine (RGB 47 zemin, RGB 89 tuşlar ve net ⏎ ikonu) birebir kalibre edildi.",
                "Saf Siyah ve özel temaların yuvarlak iOS 27 klavye kapsülünün dışına keskin dikdörtgen köşe taşırması 22pt yuvarlatılmış iç katman ile giderildi."
            ],
            isCurrent: false
        ),
        AppReleaseNote(
            version: "v0.22",
            build: "Build 21",
            title: "Boşlukta NumBoard İmzası & Kurulum İpucu Düzeltmesi",
            highlights: [
                "Boşluk tuşunun ortasına zarif, silik 'NumBoard' imzası eklendi; Ayarlar ve Kabin içinden tek dokunuşla canlı açılıp kapatılabilir.",
                "iOS'un şifre alanları için arka planda tuttuğu gizli sistem klavyesi nedeniyle yerleşik klavye silinmiş olsa bile çıkan yanlış uyarı kaldırıldı; kurulum notu sakin bilgi kartına ve gizlenebilir yapıya geçirildi."
            ],
            isCurrent: false
        ),
        AppReleaseNote(
            version: "v0.21",
            build: "Build 20",
            title: "Canlı Deneme Kabini, Anlık Boyutlandırma & İmleç Kaydırma Düzeltmesi",
            highlights: [
                "Klavyem ve Ayarlar içindeki test çubukları kaldırılarak alt menüye bağımsız 'Kabin' sekmesi eklendi.",
                "Kabin içinde klavye açık kalırken milimetrik yükseklik sürgüsü (-24…+30 pt), tek el yaslama, renk teması, rakam satırı, alan türü (Yazı / Rakam / E-posta / Şifre) ve canlı DKS hız ölçer eklendi.",
                "Boşluk tuşuyla kelimeler arasında imleç kaydırıp bırakınca araya istenmeyen boşluk veya düzeltme ekleyen dokunma yarış hatası tamamen giderildi."
            ],
            isCurrent: false
        ),
        AppReleaseNote(
            version: "v0.20",
            build: "Build 19",
            title: "Klavye Kapatma Tuşu, Balon Sınır Düzeltmesi & Bilgi Kutusu Cilası",
            highlights: [
                "Üst şeritte Pano simgesinin hemen yanına, klavyeyi zorunlu açık tutan uygulamalarda bile tek dokunuşta gizleyen estetik Klavye Kapatma tuşu eklendi.",
                "Üst rakam satırındaki (1–0) tuşlara basılı tutulduğunda açılan sembol balonunun üst kenar ve köşelerden kesilmesi giderildi; '↺ Geri Getir' simgesi netleştirildi.",
                "Kurulum bilgi kutusundaki başlık taşması, rozetlerin satır bölmesi ve içiçe çerçeve görünümü tamamen düzeltildi."
            ],
            isCurrent: false
        ),
        AppReleaseNote(
            version: "v0.19",
            build: "Build 18",
            title: "Kurulum Bilgi Kutusu, {pano} Şablonları & Hızlı Para Birimi (₺)",
            highlights: [
                "Kurulum ekranlarına ve Klavyem sekmesine, klavyelerin döngüye girip karışmaması için iOS yerleşik klavyesini silip yalnızca NumBoard + Emoji bırakmayı hatırlatan canlı bilgi kutusu eklendi.",
                "Kısayollara dinamik {pano}, {saat} ve {tarih} şablon değişkenleri eklendi (ör. '/kargo' → son kopyalanan kodu cümlenin içine otomatik gömer).",
                "Üst rakam satırında basılı tutarak hızlı sembol ve para birimi yazımı eklendi (0 → ₺, 4 → $, 3 → €, 5 → %).",
                "Ayarlar sekmesine anlık Canlı Deneme Kutusu ve Tam Erişim kapalıyken şeffaf durum bilgilendirmesi eklendi."
            ],
            isCurrent: false
        ),
        AppReleaseNote(
            version: "v0.18",
            build: "Build 17",
            title: "Ağır Stres Testi & Uzun Vadeli Performans Paketi",
            highlights: [
                "Satır içi hesap makinesinde Türkçe binlik nokta ayracı düzeltildi (1.000+2.000= artık 3 yerine doğru şekilde 3.000 üretir; 1450*1.20= ondalık desteği korundu).",
                "Şifre, e-posta, URL ve otomatik düzeltmesi kapalı kutularda kişisel kelime öğrenimi, boşlukla otomatik düzeltme ve silinen şifre kurtarma tamamen engellendi.",
                "Kişisel sözlük 15.000 kelimeye ulaştığında tuş hedefleme hızını 20 kat artıran 2 harfli indeks ve klavye açılışında gereksiz sözlük okumasını atlayan önbellek eklendi.",
                "Noktalama/emoji bitişik kelimelerin hafızaya sızması, çift parmak + Pano dokunma çakışması ve 3×4 rakam tuş takımındaki TR rozet binmesi giderildi."
            ],
            isCurrent: false
        ),
        AppReleaseNote(
            version: "v0.17",
            build: "Build 16",
            title: "Silineni Kurtarma (↩ Geri Getir), TDK İmla, /saat & Telefon Cımbızı",
            highlights: [
                "⌫ tuşundan sola kaydırarak veya basılı tutarak yanlışlıkla fazla kelime silindiğinde üst sağ barda 5 saniyeliğine '↩ Geri Getir' kurtarma butonu eklendi.",
                "Resmi mail ve grup mesajlarında en sık yapılan 85+ klasik yazım yanlışını (yalnış → yanlış, herşey → her şey, malesef → maalesef) düzelten TDK imla motoru eklendi.",
                "Yazarken anlık zaman basan yerleşik '/saat', '/tarih', '/bugün' ve '/şimdi' kısayolları eklendi.",
                "Panodaki karmaşık mesajların içindeki telefon numaralarını (+90 (532)...) ayıklayıp tek dokunuşla '05XXXXXXXXX' olarak yapıştıran telefon cımbızı eklendi."
            ],
            isCurrent: false
        ),
        AppReleaseNote(
            version: "v0.16",
            build: "Build 15",
            title: "Canlı Pano Sayacı & Anlık Kopya Algılama",
            highlights: [
                "Pano çekmecesi açıkken öğe silindiğinde, geçmiş temizlendiğinde veya sabitlendiğinde üstteki Pano (N) sayacının anında güncellenmesi sağlandı.",
                "Pano açıkken dış uygulamalardan yeni bir metin kopyalandığında panoyu kapatıp açmaya gerek kalmadan listenin ve sayacın canlı yenilenmesi eklendi."
            ],
            isCurrent: false
        )
    ]
}

private struct ChangelogSheet: View {
    let currentVersionText: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 13) {
                        AppleIconBadge(symbol: "checkmark.seal.fill", color: .green)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Aktif Kurulu Sürüm")
                                .font(.subheadline.weight(.semibold))
                            Text(currentVersionText)
                                .font(.footnote.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                }

                Section("Son 10 Sürüm Geçmişi") {
                    ForEach(AppReleaseNote.history) { note in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 8) {
                                Text(note.version)
                                    .font(.subheadline.monospacedDigit().weight(.bold))
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 3)
                                    .background(
                                        (note.isCurrent ? Color.accentColor : Color.secondary).opacity(0.16),
                                        in: Capsule()
                                    )
                                    .foregroundStyle(note.isCurrent ? Color.accentColor : .primary)

                                Text(note.build)
                                    .font(.caption.monospacedDigit().weight(.medium))
                                    .foregroundStyle(.secondary)

                                if note.isCurrent {
                                    Text("Güncel")
                                        .font(.caption2.weight(.bold))
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 2)
                                        .background(Color.green.opacity(0.16), in: Capsule())
                                        .foregroundStyle(.green)
                                }
                                Spacer()
                            }

                            Text(note.title)
                                .font(.body.weight(.semibold))

                            VStack(alignment: .leading, spacing: 5) {
                                ForEach(note.highlights, id: \.self) { line in
                                    HStack(alignment: .top, spacing: 7) {
                                        Text("•")
                                            .font(.footnote.weight(.bold))
                                            .foregroundStyle(.secondary)
                                        Text(line)
                                            .font(.footnote)
                                            .foregroundStyle(.secondary)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                            }
                        }
                        .padding(.vertical, 6)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Yenilikler")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kapat") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }
}
