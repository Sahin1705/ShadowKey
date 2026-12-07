import UIKit

final class PillActionControl: UIControl {
    let iconView = UIImageView()
    let titleLabel = UILabel()

    var normalBackground: UIColor = UIColor(white: 0.12, alpha: 1) {
        didSet { if !isHighlighted { backgroundColor = normalBackground } }
    }
    var highlightedBackground: UIColor = UIColor(white: 0.24, alpha: 1)

    override var isHighlighted: Bool {
        didSet { backgroundColor = isHighlighted ? highlightedBackground : normalBackground }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.cornerRadius = 8
        layer.cornerCurve = .continuous
        backgroundColor = normalBackground

        iconView.contentMode = .scaleAspectFit
        iconView.isUserInteractionEnabled = false

        titleLabel.isUserInteractionEnabled = false
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.numberOfLines = 1

        addSubview(iconView)
        addSubview(titleLabel)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(
        title: String?,
        symbol: String?,
        font: UIFont = .systemFont(ofSize: 12.5, weight: .semibold),
        foreground: UIColor = .white
    ) {
        titleLabel.text = title
        titleLabel.font = font
        titleLabel.textColor = foreground

        if let symbol {
            let cfg = UIImage.SymbolConfiguration(pointSize: 13, weight: .medium)
            iconView.image = UIImage(systemName: symbol, withConfiguration: cfg)
            iconView.tintColor = foreground
            iconView.isHidden = false
        } else {
            iconView.image = nil
            iconView.isHidden = true
        }
        setNeedsLayout()
    }

    func preferredWidth(horizontalPadding: CGFloat = 20) -> CGFloat {
        var total = horizontalPadding
        if !iconView.isHidden {
            total += 16
            if let t = titleLabel.text, !t.isEmpty { total += 5 }
        }
        if let t = titleLabel.text, !t.isEmpty {
            let w = ceil((t as NSString).size(withAttributes: [.font: titleLabel.font as Any]).width)
            total += w
        }
        return total
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let h = bounds.height
        let w = bounds.width
        let padX: CGFloat = 9

        if !iconView.isHidden, let t = titleLabel.text, !t.isEmpty {
            iconView.frame = CGRect(x: padX, y: (h - 15) / 2, width: 15, height: 15)
            let textX = iconView.frame.maxX + 5
            titleLabel.frame = CGRect(x: textX, y: 0, width: max(0, w - textX - padX), height: h)
            titleLabel.textAlignment = .left
        } else if !iconView.isHidden {
            iconView.frame = CGRect(x: (w - 17) / 2, y: (h - 17) / 2, width: 17, height: 17)
            titleLabel.frame = .zero
        } else {
            titleLabel.frame = bounds.insetBy(dx: padX, dy: 0)
            titleLabel.textAlignment = .center
        }
    }
}

final class ClipboardPanelView: UIView, UITableViewDataSource, UITableViewDelegate {
    var onSelectClip: ((ClipItem) -> Void)?
    var onPasteCustomText: ((String) -> Void)?
    var onBackToKeyboard: (() -> Void)?
    var onPinCurrentSelectionOrClipboard: (() -> Void)?

    private let store = ShadowKeyStore.shared
    private var allItems: [ClipItem] = []
    private var visibleItems: [ClipItem] = []
    private var showPinnedOnly = false
    private var hasFullAccessFlag = true
    private var isLightMode = false

    private let headerBar = UIView()
    private let backControl = PillActionControl()
    private let filterControl = UISegmentedControl(items: ["Tümü", "Sabitlenenler"])
    private let addPinControl = PillActionControl()
    private let clearControl = PillActionControl()
    private let noticeLabel = UILabel()
    private let emptyLabel = UILabel()
    private let tableView = UITableView(frame: .zero, style: .plain)

    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = true
        backgroundColor = .black
        setupUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        backControl.configure(title: nil, symbol: "keyboard", foreground: UIColor(white: 0.92, alpha: 1))
        backControl.normalBackground = UIColor(white: 0.12, alpha: 1)
        backControl.addTarget(self, action: #selector(handleBack), for: .touchUpInside)

        filterControl.selectedSegmentIndex = 0
        filterControl.apportionsSegmentWidthsByContent = true
        filterControl.backgroundColor = UIColor(white: 0.10, alpha: 1)
        filterControl.selectedSegmentTintColor = UIColor(white: 0.22, alpha: 1)
        filterControl.setTitleTextAttributes([
            .foregroundColor: UIColor(white: 0.65, alpha: 1),
            .font: UIFont.systemFont(ofSize: 12, weight: .medium)
        ], for: .normal)
        filterControl.setTitleTextAttributes([
            .foregroundColor: UIColor.white,
            .font: UIFont.systemFont(ofSize: 12, weight: .semibold)
        ], for: .selected)
        filterControl.addTarget(self, action: #selector(handleFilterChanged), for: .valueChanged)

        addPinControl.configure(
            title: nil,
            symbol: "pin.fill",
            foreground: UIColor(white: 0.92, alpha: 1)
        )
        addPinControl.accessibilityLabel = "Sabitle"
        addPinControl.normalBackground = UIColor(white: 0.12, alpha: 1)
        addPinControl.addTarget(self, action: #selector(handlePinQuick), for: .touchUpInside)

        clearControl.configure(
            title: nil,
            symbol: "trash",
            foreground: UIColor(white: 0.80, alpha: 1)
        )
        clearControl.accessibilityLabel = "Temizle"
        clearControl.normalBackground = UIColor(white: 0.12, alpha: 1)
        clearControl.addTarget(self, action: #selector(handleClear), for: .touchUpInside)

        headerBar.addSubview(backControl)
        headerBar.addSubview(filterControl)
        headerBar.addSubview(addPinControl)
        headerBar.addSubview(clearControl)
        addSubview(headerBar)

        noticeLabel.font = .systemFont(ofSize: 11.5, weight: .regular)
        noticeLabel.textColor = UIColor(white: 0.65, alpha: 1)
        noticeLabel.numberOfLines = 2
        noticeLabel.textAlignment = .center
        noticeLabel.text = "Otomatik pano geçmişi ve tok titreşim için:\nAyarlar → Klavyeler → NumBoard → Tam Erişim'e İzin Ver"
        noticeLabel.isHidden = true
        addSubview(noticeLabel)

        tableView.backgroundColor = .clear
        tableView.separatorStyle = .singleLine
        tableView.separatorColor = UIColor(white: 0.14, alpha: 1)
        tableView.separatorInset = UIEdgeInsets(top: 0, left: 14, bottom: 0, right: 14)
        tableView.rowHeight = 44
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(ClipCell.self, forCellReuseIdentifier: ClipCell.reuseID)
        addSubview(tableView)

        emptyLabel.font = .systemFont(ofSize: 13, weight: .regular)
        emptyLabel.textColor = UIColor(white: 0.45, alpha: 1)
        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 2
        addSubview(emptyLabel)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = bounds.width
        let h = bounds.height
        let pad: CGFloat = w < 350 ? 8 : 14
        let btnW: CGFloat = w < 350 ? 32 : 36

        headerBar.frame = CGRect(x: 0, y: 0, width: w, height: 36)
        backControl.frame = CGRect(x: pad, y: 4, width: btnW, height: 28)
        clearControl.frame = CGRect(x: w - pad - btnW, y: 4, width: btnW, height: 28)
        addPinControl.frame = CGRect(x: clearControl.frame.minX - 6 - btnW, y: 4, width: btnW, height: 28)

        let segLeft = backControl.frame.maxX + 6
        let segMaxW = max(90, addPinControl.frame.minX - segLeft - 6)
        filterControl.frame = CGRect(x: segLeft, y: 4, width: min(204, segMaxW), height: 28)

        var topY: CGFloat = 36
        if !noticeLabel.isHidden {
            noticeLabel.frame = CGRect(x: 14, y: topY, width: w - 28, height: 32)
            topY += 34
        }
        tableView.frame = CGRect(x: 0, y: topY, width: w, height: max(0, h - topY))
        emptyLabel.frame = tableView.frame.insetBy(dx: 24, dy: 12)
    }

    func reload(hasFullAccess: Bool, background: UIColor, isLight: Bool = false) {
        self.hasFullAccessFlag = hasFullAccess
        self.isLightMode = isLight
        self.backgroundColor = background
        noticeLabel.isHidden = hasFullAccess

        let fgPrimary = isLight ? UIColor(white: 0.08, alpha: 1) : UIColor(white: 0.92, alpha: 1)
        let fgMuted = isLight ? UIColor(white: 0.32, alpha: 1) : UIColor(white: 0.65, alpha: 1)
        let pillBG = isLight ? UIColor(red: 0.72, green: 0.74, blue: 0.78, alpha: 1) : UIColor(white: 0.12, alpha: 1)
        let pillHi = isLight ? UIColor(white: 0.62, alpha: 1) : UIColor(white: 0.24, alpha: 1)

        backControl.configure(title: nil, symbol: "keyboard", foreground: fgPrimary)
        backControl.normalBackground = pillBG
        backControl.highlightedBackground = pillHi

        addPinControl.configure(title: nil, symbol: "pin.fill", foreground: fgPrimary)
        addPinControl.normalBackground = pillBG
        addPinControl.highlightedBackground = pillHi

        clearControl.configure(title: nil, symbol: "trash", foreground: fgPrimary)
        clearControl.normalBackground = pillBG
        clearControl.highlightedBackground = pillHi

        filterControl.backgroundColor = isLight
            ? UIColor(red: 0.74, green: 0.76, blue: 0.80, alpha: 1)
            : UIColor(white: 0.10, alpha: 1)
        filterControl.selectedSegmentTintColor = isLight ? .white : UIColor(white: 0.22, alpha: 1)
        filterControl.setTitleTextAttributes([
            .foregroundColor: fgMuted,
            .font: UIFont.systemFont(ofSize: 12, weight: .medium)
        ], for: .normal)
        filterControl.setTitleTextAttributes([
            .foregroundColor: isLight ? UIColor.black : UIColor.white,
            .font: UIFont.systemFont(ofSize: 12, weight: .semibold)
        ], for: .selected)

        noticeLabel.textColor = fgMuted
        emptyLabel.textColor = fgMuted
        tableView.separatorColor = isLight ? UIColor(white: 0, alpha: 0.12) : UIColor(white: 0.14, alpha: 1)

        allItems = store.loadClips()
        applyFilter()
        setNeedsLayout()
    }

    private func applyFilter() {
        visibleItems = showPinnedOnly ? allItems.filter(\.isPinned) : allItems
        emptyLabel.isHidden = !visibleItems.isEmpty
        if visibleItems.isEmpty {
            emptyLabel.text = showPinnedOnly
                ? "Sabitlenmiş metin yok.\nNumBoard uygulamasından veya 'Sabitle' ile IBAN/adres ekleyebilirsin."
                : "Pano geçmişi boş.\nKopyaladığın metinler burada listelenir."
        }
        let canClear = allItems.contains(where: { !$0.isPinned })
        clearControl.isEnabled = canClear
        clearControl.alpha = canClear ? 1.0 : 0.35
        tableView.reloadData()
    }

    @objc private func handleBack() {
        onBackToKeyboard?()
    }

    @objc private func handleFilterChanged() {
        showPinnedOnly = (filterControl.selectedSegmentIndex == 1)
        applyFilter()
    }

    @objc private func handlePinQuick() {
        onPinCurrentSelectionOrClipboard?()
    }

    @objc private func handleClear() {
        store.clearUnpinned()
        reload(hasFullAccess: hasFullAccessFlag, background: backgroundColor ?? .black, isLight: isLightMode)
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        visibleItems.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: ClipCell.reuseID, for: indexPath) as? ClipCell else {
            return UITableViewCell()
        }
        let item = visibleItems[indexPath.row]
        cell.configure(with: item, isLight: isLightMode)
        cell.onPasteCompactIBAN = { [weak self] compact in
            self?.onPasteCustomText?(compact)
        }
        cell.onTogglePin = { [weak self] in
            guard let self else { return }
            self.store.togglePin(id: item.id)
            self.reload(hasFullAccess: self.hasFullAccessFlag, background: self.backgroundColor ?? .black, isLight: self.isLightMode)
        }
        cell.onDelete = { [weak self] in
            guard let self else { return }
            self.store.deleteClip(id: item.id)
            self.reload(hasFullAccess: self.hasFullAccessFlag, background: self.backgroundColor ?? .black, isLight: self.isLightMode)
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard indexPath.row < visibleItems.count else { return }
        onSelectClip?(visibleItems[indexPath.row])
    }
}

private final class ClipCell: UITableViewCell {
    static let reuseID = "ClipCell"

    var onPasteCompactIBAN: ((String) -> Void)?
    var onTogglePin: (() -> Void)?
    var onDelete: (() -> Void)?

    private var currentCompactIBAN: String?
    private let badgeLabel = UILabel()
    private let contentLabel = UILabel()
    private let compactIBANControl = PillActionControl()
    private let pinControl = PillActionControl()
    private let deleteControl = PillActionControl()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        let selectedBG = UIView()
        selectedBG.backgroundColor = UIColor(white: 0.14, alpha: 1)
        selectedBackgroundView = selectedBG

        badgeLabel.font = .systemFont(ofSize: 10.5, weight: .semibold)
        badgeLabel.textColor = UIColor(white: 0.90, alpha: 1)
        badgeLabel.backgroundColor = UIColor(white: 0.18, alpha: 1)
        badgeLabel.layer.cornerRadius = 4
        badgeLabel.layer.masksToBounds = true
        badgeLabel.textAlignment = .center

        contentLabel.font = .systemFont(ofSize: 14, weight: .regular)
        contentLabel.textColor = UIColor(white: 0.95, alpha: 1)
        contentLabel.lineBreakMode = .byTruncatingTail
        contentLabel.numberOfLines = 1

        pinControl.normalBackground = .clear
        pinControl.addTarget(self, action: #selector(pinTapped), for: .touchUpInside)

        compactIBANControl.addTarget(self, action: #selector(compactIBANTapped), for: .touchUpInside)
        compactIBANControl.isHidden = true

        deleteControl.normalBackground = .clear
        deleteControl.configure(title: nil, symbol: "xmark", foreground: UIColor(white: 0.45, alpha: 1))
        deleteControl.addTarget(self, action: #selector(deleteTapped), for: .touchUpInside)

        contentView.addSubview(badgeLabel)
        contentView.addSubview(contentLabel)
        contentView.addSubview(compactIBANControl)
        contentView.addSubview(pinControl)
        contentView.addSubview(deleteControl)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with item: ClipItem, isLight: Bool) {
        let singleLine = item.text
            .replacingOccurrences(of: "\n", with: " ↵ ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        contentLabel.text = singleLine
        contentLabel.textColor = isLight ? UIColor(white: 0.08, alpha: 1) : UIColor(white: 0.95, alpha: 1)
        selectedBackgroundView?.backgroundColor = isLight ? UIColor(white: 0, alpha: 0.08) : UIColor(white: 0.14, alpha: 1)

        if let badge = item.badgeLabel {
            badgeLabel.text = " \(badge) "
            badgeLabel.textColor = isLight ? UIColor(white: 0.12, alpha: 1) : UIColor(white: 0.90, alpha: 1)
            badgeLabel.backgroundColor = isLight ? UIColor(white: 0.96, alpha: 1) : UIColor(white: 0.18, alpha: 1)
            badgeLabel.isHidden = false
        } else {
            badgeLabel.text = nil
            badgeLabel.isHidden = true
        }

        if let compact = item.compactIBAN, compact != singleLine {
            currentCompactIBAN = compact
            compactIBANControl.configure(
                title: "Boşluksuz",
                symbol: nil,
                font: .systemFont(ofSize: 11, weight: .semibold),
                foreground: isLight ? .black : .white
            )
            compactIBANControl.normalBackground = isLight ? UIColor(white: 0.96, alpha: 1) : UIColor(white: 0.20, alpha: 1)
            compactIBANControl.highlightedBackground = isLight ? UIColor(white: 0.82, alpha: 1) : UIColor(white: 0.32, alpha: 1)
            compactIBANControl.isHidden = false
        } else {
            currentCompactIBAN = nil
            compactIBANControl.isHidden = true
        }

        let pinSymbol = item.isPinned ? "pin.fill" : "pin"
        let activePinColor = isLight ? UIColor.black : UIColor.white
        let inactivePinColor = isLight ? UIColor(white: 0.42, alpha: 1) : UIColor(white: 0.45, alpha: 1)
        pinControl.configure(title: nil, symbol: pinSymbol, foreground: item.isPinned ? activePinColor : inactivePinColor)
        deleteControl.configure(title: nil, symbol: "xmark", foreground: inactivePinColor)
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = contentView.bounds.width
        let h = contentView.bounds.height

        deleteControl.frame = CGRect(x: w - 40, y: (h - 32) / 2, width: 32, height: 32)
        pinControl.frame = CGRect(x: w - 74, y: (h - 32) / 2, width: 32, height: 32)

        var rightReserved: CGFloat = 78
        if !compactIBANControl.isHidden {
            let btnW = compactIBANControl.preferredWidth(horizontalPadding: 14)
            compactIBANControl.frame = CGRect(x: pinControl.frame.minX - 4 - btnW, y: (h - 26) / 2, width: btnW, height: 26)
            rightReserved = w - compactIBANControl.frame.minX + 6
        }

        var textX: CGFloat = w < 350 ? 10 : 14
        if !badgeLabel.isHidden, let bText = badgeLabel.text {
            let measured = ceil((bText as NSString).size(withAttributes: [.font: badgeLabel.font as Any]).width) + 6
            let maxBadge = max(44, (w - rightReserved - textX) * 0.36)
            let badgeW = min(min(92, maxBadge), measured)
            badgeLabel.frame = CGRect(x: textX, y: (h - 20) / 2, width: badgeW, height: 20)
            textX += badgeW + 6
        }
        contentLabel.frame = CGRect(x: textX, y: 0, width: max(24, w - textX - rightReserved), height: h)
    }

    @objc private func compactIBANTapped() {
        if let compact = currentCompactIBAN {
            onPasteCompactIBAN?(compact)
        }
    }

    @objc private func pinTapped() {
        onTogglePin?()
    }

    @objc private func deleteTapped() {
        onDelete?()
    }
}

// MARK: - Fast Built-In Emoji Drawer (Zero Lag, Recent Emojis + 4 Curated Categories)

final class EmojiPanelView: UIView {
    var onSelectEmoji: ((String) -> Void)?
    var onDeleteBackward: (() -> Void)?
    var onBackToKeyboard: (() -> Void)?

    private struct Category {
        let icon: String
        let title: String
        let emojis: [String]
    }

    private static let staticCategories: [Category] = [
        Category(
            icon: "clock",
            title: "Sık",
            emojis: [] // Populated dynamically from ShadowKeyStore.loadRecentEmojis()
        ),
        Category(
            icon: "face.smiling",
            title: "Yüzler",
            emojis: [
                "😀", "😃", "😄", "😁", "😆", "😅", "🤣", "😂",
                "🙂", "🙃", "😉", "😊", "😇", "🥰", "😍", "🤩",
                "😘", "😗", "😚", "😋", "😛", "😜", "🤪", "😝",
                "🤗", "🤭", "🤫", "🤔", "🫡", "🤐", "🤨", "😐",
                "😑", "😶", "😏", "😒", "🙄", "😬", "😮‍💨", "🤥",
                "😌", "😔", "😪", "🤤", "😴", "😷", "🤒", "🤕",
                "🤢", "🤮", "🥵", "🥶", "🥴", "😵", "🤯", "🥳",
                "😎", "🤓", "🧐", "😕", "😟", "🙁", "😮", "😯",
                "😲", "😳", "🥺", "🥹", "😦", "😧", "😨", "😰",
                "😥", "😢", "😭", "😱", "😖", "😣", "😞", "😓",
                "😩", "😫", "🥱", "😤", "😡", "😠", "🤬", "💀"
            ]
        ),
        Category(
            icon: "heart.fill",
            title: "Kalp & Jest",
            emojis: [
                "❤️", "🧡", "💛", "💚", "💙", "💜", "🖤", "🤍",
                "🤎", "💔", "❤️‍🔥", "💕", "💞", "💓", "💗", "💖",
                "💘", "💝", "👍", "👎", "👌", "🤌", "🤏", "✌️",
                "🤞", "🫰", "🤟", "🤘", "🤙", "👈", "👉", "👆",
                "👇", "☝️", "✋", "🤚", "🖐️", "🖖", "👋", "🤝",
                "🙏", "✍️", "💪", "👏", "🙌", "🫶", "👐", "🤲",
                "👊", "✊", "🤛", "🤜", "🫡", "🫂", "👀", "🧠"
            ]
        ),
        Category(
            icon: "sparkles",
            title: "Günlük",
            emojis: [
                "🧿", "🔥", "✨", "🎉", "🎊", "🎈", "🎂", "🎁",
                "🏆", "🥇", "⚽", "🏀", "🎵", "🎶", "☕", "🫖",
                "🍵", "🥤", "🍻", "🍽️", "🍕", "🍔", "🍟", "🥙",
                "🍰", "🍫", "🍎", "🍓", "🚗", "🚕", "✈️", "🚀",
                "🏠", "🏢", "🏖️", "📍", "📱", "💻", "⌚", "📷",
                "💸", "💰", "💳", "💎", "🔑", "🔒", "💡", "📌",
                "✅", "❌", "⚠️", "❓", "❗️", "💯", "➕", "➡️"
            ]
        ),
        Category(
            icon: "leaf.fill",
            title: "Doğa & Bayrak",
            emojis: [
                "🇹🇷", "🌍", "☀️", "🌤️", "⛅", "🌧️", "⛈️", "❄️",
                "🌈", "🌙", "⭐️", "🌟", "⚡", "🌊", "🌸", "🌹",
                "🌺", "🌻", "🌼", "🌷", "🌱", "🌲", "🍀", "🍁",
                "🐱", "🐶", "🦁", "🐯", "🐴", "🦄", "🐝", "🦋",
                "🦅", "🦉", "🐢", "🐬", "🐟", "🐾", "💐", "🪴"
            ]
        )
    ]

    private let store: ShadowKeyStore
    private var selectedCategoryIndex = 0
    private var isLight = false

    private let scrollView = UIScrollView()
    private var emojiButtons: [UIButton] = []
    private let bottomBar = UIView()
    private let topHairline = UIView()
    private let backControl = PillActionControl()
    private var tabButtons: [PillActionControl] = []
    private let deleteControl = PillActionControl()
    private var deleteHoldTimer: Timer?

    init(store: ShadowKeyStore = .shared) {
        self.store = store
        super.init(frame: .zero)

        scrollView.showsVerticalScrollIndicator = true
        scrollView.alwaysBounceVertical = true
        addSubview(scrollView)

        bottomBar.addSubview(topHairline)

        backControl.addTarget(self, action: #selector(backTapped), for: .touchUpInside)
        bottomBar.addSubview(backControl)

        for idx in 0..<Self.staticCategories.count {
            let btn = PillActionControl()
            btn.tag = idx
            btn.addTarget(self, action: #selector(categoryTapped(_:)), for: .touchUpInside)
            tabButtons.append(btn)
            bottomBar.addSubview(btn)
        }

        deleteControl.addTarget(self, action: #selector(deleteDown), for: .touchDown)
        deleteControl.addTarget(self, action: #selector(deleteUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        bottomBar.addSubview(deleteControl)

        addSubview(bottomBar)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        deleteHoldTimer?.invalidate()
    }

    func reload(background: UIColor, isLight: Bool) {
        self.isLight = isLight
        backgroundColor = background
        bottomBar.backgroundColor = background
        topHairline.backgroundColor = isLight ? UIColor(white: 0, alpha: 0.10) : UIColor(white: 1, alpha: 0.12)
        scrollView.indicatorStyle = isLight ? .black : .white

        let fg = isLight ? UIColor.black : UIColor.white
        let pillBg = isLight ? UIColor(white: 0.84, alpha: 1) : UIColor(white: 0.18, alpha: 1)
        let pillHi = isLight ? UIColor(white: 0.72, alpha: 1) : UIColor(white: 0.30, alpha: 1)
        let activeBg = UIColor(red: 0.039, green: 0.518, blue: 1.0, alpha: 1)

        backControl.configure(title: "ABC", symbol: nil, font: .systemFont(ofSize: 13, weight: .semibold), foreground: fg)
        backControl.normalBackground = pillBg
        backControl.highlightedBackground = pillHi

        deleteControl.configure(title: nil, symbol: "delete.left", foreground: fg)
        deleteControl.normalBackground = pillBg
        deleteControl.highlightedBackground = pillHi

        for (idx, btn) in tabButtons.enumerated() {
            let isSelected = (idx == selectedCategoryIndex)
            let cat = Self.staticCategories[idx]
            btn.configure(title: nil, symbol: cat.icon, foreground: isSelected ? .white : fg.withAlphaComponent(0.78))
            btn.normalBackground = isSelected ? activeBg : pillBg
            btn.highlightedBackground = pillHi
        }

        populateEmojiGrid()
        setNeedsLayout()
    }

    private func activeEmojis() -> [String] {
        if selectedCategoryIndex == 0 {
            return store.loadRecentEmojis()
        }
        return Self.staticCategories[selectedCategoryIndex].emojis
    }

    private func populateEmojiGrid() {
        let items = activeEmojis()
        while emojiButtons.count < items.count {
            let b = UIButton(type: .custom)
            b.titleLabel?.font = .systemFont(ofSize: 26)
            b.layer.cornerRadius = 8
            b.layer.cornerCurve = .continuous
            b.addTarget(self, action: #selector(emojiTapped(_:)), for: .touchUpInside)
            scrollView.addSubview(b)
            emojiButtons.append(b)
        }
        for (i, btn) in emojiButtons.enumerated() {
            if i < items.count {
                btn.setTitle(items[i], for: .normal)
                btn.isHidden = false
            } else {
                btn.isHidden = true
            }
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = bounds.width
        let h = bounds.height
        guard w > 40, h > 60 else { return }

        let barH: CGFloat = h < 170 ? 34 : 38
        scrollView.frame = CGRect(x: 0, y: 0, width: w, height: h - barH)
        bottomBar.frame = CGRect(x: 0, y: h - barH, width: w, height: barH)
        topHairline.frame = CGRect(x: 0, y: 0, width: w, height: 0.6)

        let padX: CGFloat = 6
        let btnH = barH - 6
        let btnY: CGFloat = 3
        let sideW: CGFloat = w < 350 ? 44 : 50
        backControl.frame = CGRect(x: padX, y: btnY, width: sideW, height: btnH)
        deleteControl.frame = CGRect(x: w - padX - sideW, y: btnY, width: sideW, height: btnH)

        let innerLeft = backControl.frame.maxX + 5
        let innerRight = deleteControl.frame.minX - 5
        let tabGap: CGFloat = 4
        let count = CGFloat(tabButtons.count)
        let tabW = max(26, (innerRight - innerLeft - tabGap * (count - 1)) / count)
        for (idx, tab) in tabButtons.enumerated() {
            tab.frame = CGRect(x: innerLeft + CGFloat(idx) * (tabW + tabGap), y: btnY, width: tabW, height: btnH)
        }

        // Layout Emoji Grid inside scrollView (only after reload() has populated emojiButtons)
        guard !emojiButtons.isEmpty else {
            scrollView.contentSize = .zero
            return
        }
        let cols = w > 500 ? 11 : (w < 340 ? 7 : 8)
        let gridMargin: CGFloat = 6
        let cellW = floor((w - gridMargin * 2) / CGFloat(cols))
        let cellH: CGFloat = h < 170 ? 38 : 42
        let visibleCount = min(emojiButtons.count, activeEmojis().count)

        for i in 0..<visibleCount {
            let r = i / cols
            let c = i % cols
            emojiButtons[i].frame = CGRect(
                x: gridMargin + CGFloat(c) * cellW,
                y: 4 + CGFloat(r) * cellH,
                width: cellW,
                height: cellH
            )
        }
        let rows = (visibleCount + cols - 1) / cols
        scrollView.contentSize = CGSize(width: w, height: CGFloat(rows) * cellH + 8)
    }

    @objc private func emojiTapped(_ sender: UIButton) {
        guard let em = sender.title(for: .normal), !em.isEmpty else { return }
        store.recordRecentEmoji(em)
        onSelectEmoji?(em)
        if selectedCategoryIndex == 0 {
            populateEmojiGrid()
            setNeedsLayout()
        }
    }

    @objc private func categoryTapped(_ sender: PillActionControl) {
        selectedCategoryIndex = sender.tag
        scrollView.setContentOffset(.zero, animated: false)
        reload(background: backgroundColor ?? .black, isLight: isLight)
    }

    @objc private func backTapped() {
        deleteHoldTimer?.invalidate()
        deleteHoldTimer = nil
        onBackToKeyboard?()
    }

    @objc private func deleteDown() {
        onDeleteBackward?()
        deleteHoldTimer?.invalidate()
        deleteHoldTimer = Timer.scheduledTimer(withTimeInterval: 0.35, repeats: false) { [weak self] _ in
            self?.deleteHoldTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
                self?.onDeleteBackward?()
            }
        }
    }

    @objc private func deleteUp() {
        deleteHoldTimer?.invalidate()
        deleteHoldTimer = nil
    }
}
