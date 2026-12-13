import AppKit
import EntrelinhaCore
import KeyboardShortcuts

// Settings window: source list on the left, grouped form rows on the right ("Quiet assistance" handoff).
final class SettingsController: NSObject {
    let window: NSWindow
    private var sidebarItems: [SidebarItem] = []
    private var detail: Flipped?
    private var page = "overview"
    private var reviewSwitch: NSSwitch?
    private let executable = NSTextField()
    private let model = NSComboBox()
    private let language = NSPopUpButton()
    private let loadButton = NSButton(), testButton = NSButton(), saveButton = NSButton()
    private let feedback = NSTextField(wrappingLabelWithString: "")
    private var busy = false
    private var lastLoadedPath: String?
    private var feedbackState = "idle"
    private var modelCount = 0
    private var suggestedModel: String?
    private let suggestButton = NSButton()
    private let wordField = NSTextField()
    private var launchLoginError: String?
    private let saveLanguageToolButton = NSButton()
    private let preset = NSPopUpButton()
    private let languageToolURL = NSTextField()
    private let baseURLField = NSTextField()
    private let remoteModelField = NSTextField()
    private let apiKeyField = NSSecureTextField()
    private let checkEngineButton = NSButton()
    private var engineCheckState = "idle"
    private var engineCheckDetail = ""

    private static let pages: [(key: String, pt: String, en: String, symbol: String)] = [
        ("overview", "Visão geral", "Overview", "house"),
        ("apps", "Apps", "Apps", "square.grid.2x2"),
        ("engine", "Motor", "Engine", "cpu"),
        ("rules", "Regras", "Rules", "checklist"),
        ("dictionary", "Dicionário", "Dictionary", "book"),
        ("shortcuts", "Atalhos", "Shortcuts", "keyboard"),
        ("permissions", "Permissões", "Permissions", "accessibility"),
        ("privacy", "Privacidade", "Privacy", "hand.raised")
    ]
    private static let rules: [(id: String, lang: String, title: String, example: String)] = [
        ("pt.a-gente.verb", "PT", "“A gente” + plural verb", "A gente terminamos → terminou"),
        ("pt.agente.two-words", "PT", "“agente” vs. “a gente”", "agente conversa → a gente conversa"),
        ("pt.crase", "PT", "Crase before masculine nouns", "à pé → a pé"),
        ("en.subject-verb", "EN", "“I has” / “he have”", "I has → I have"),
        ("en.its", "EN", "“its” vs. “it's”", "its raining → it's raining"),
        ("en.discuss-about", "EN", "“discuss about”", "discuss about it → discuss it")
    ]

    private static func appURL(_ bundle: String) -> URL? {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundle)
    }
    private var visibleApps: [String] { NativeReview.shared.appList.visible { Self.appURL($0) != nil } }

    override init() {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 720, height: 650),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                          backing: .buffered, defer: false)
        super.init()
        window.isReleasedWhenClosed = false
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.contentMinSize = NSSize(width: 720, height: 560)
        window.center()

        executable.stringValue = UserDefaults.standard.string(forKey: "opencode.executable") ?? OpenCodeLocator.defaultPath()
        executable.font = .monospacedSystemFont(ofSize: 11.5, weight: .regular)
        executable.bezelStyle = .roundedBezel
        executable.lineBreakMode = .byTruncatingMiddle
        executable.setAccessibilityLabel(L.t("Executável OpenCode", "OpenCode executable"))
        model.isEditable = true; model.completes = true; model.numberOfVisibleItems = 9
        model.stringValue = UserDefaults.standard.string(forKey: "opencode.model") ?? OpenCodeDefaults.model
        model.font = .monospacedSystemFont(ofSize: 11.5, weight: .regular)
        model.setAccessibilityLabel(L.t("Modelo", "Model"))
        feedback.font = .systemFont(ofSize: 12)
        feedback.textColor = .secondaryLabelColor
        baseURLField.stringValue = UserDefaults.standard.string(forKey: "openai.baseURL") ?? "https://api.openai.com/v1"
        baseURLField.font = .monospacedSystemFont(ofSize: 11.5, weight: .regular)
        baseURLField.bezelStyle = .roundedBezel
        baseURLField.setAccessibilityLabel(L.t("URL base", "Base URL"))
        languageToolURL.stringValue = UserDefaults.standard.string(forKey: "languagetool.url") ?? "http://localhost:8081"
        languageToolURL.font = .monospacedSystemFont(ofSize: 11.5, weight: .regular)
        languageToolURL.bezelStyle = .roundedBezel
        languageToolURL.setAccessibilityLabel(L.t("Servidor LanguageTool", "LanguageTool server"))
        remoteModelField.stringValue = UserDefaults.standard.string(forKey: "openai.model") ?? "gpt-4o-mini"
        remoteModelField.font = .monospacedSystemFont(ofSize: 11.5, weight: .regular)
        remoteModelField.bezelStyle = .roundedBezel
        remoteModelField.setAccessibilityLabel(L.t("Modelo", "Model"))
        apiKeyField.placeholderString = "sk-…"
        apiKeyField.font = .monospacedSystemFont(ofSize: 11.5, weight: .regular)
        apiKeyField.setAccessibilityLabel(L.t("Chave de API", "API key"))

        NotificationCenter.default.addObserver(self, selector: #selector(localize), name: .interfaceLanguageChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(accessChanged), name: .accessibilityChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(reviewChanged), name: .reviewStateChanged, object: nil)
        build()
    }

    // MARK: - Shell

    private func build() {
        window.title = L.t("Lyno — Ajustes", "Lyno — Settings")
        let root = FilledView(fill: SettingsStyle.canvas)
        window.contentView = root

        let sidebar = FilledView(fill: SettingsStyle.sidebar, edge: SettingsStyle.edge)
        sidebar.edges = .maxX
        let name = NSTextField(labelWithString: "Lyno")
        name.font = .systemFont(ofSize: 20, weight: .semibold)
        let subtitle = NSTextField(labelWithString: L.t("Ajustes", "Settings"))
        subtitle.font = .systemFont(ofSize: 12); subtitle.textColor = .secondaryLabelColor
        let brand = NSStackView(views: [name, subtitle])
        brand.orientation = .vertical; brand.alignment = .leading; brand.spacing = 2
        sidebarItems = Self.pages.map { entry in
            let item = SidebarItem(key: entry.key, title: L.t(entry.pt, entry.en), symbol: entry.symbol)
            item.onClick = { [weak self] in self?.select(entry.key) }
            return item
        }
        let list = NSStackView(views: sidebarItems)
        list.orientation = .vertical; list.alignment = .width; list.spacing = 4
        let footerIcon = ReviewStyle.symbol("text.badge.checkmark", size: 12, color: .secondaryLabelColor)
        let footerText = NSTextField(labelWithString: L.t("Código aberto · MIT · v0.1.0", "Open source · MIT · v0.1.0"))
        footerText.font = .systemFont(ofSize: 11); footerText.textColor = .secondaryLabelColor
        let footer = NSStackView(views: [footerIcon, footerText])
        footer.orientation = .horizontal; footer.spacing = 6
        let separator = NSBox(); separator.boxType = .separator

        let scroll = NSScrollView()
        scroll.drawsBackground = false; scroll.hasVerticalScroller = true; scroll.autohidesScrollers = true
        scroll.borderType = .noBorder
        let document = Flipped()
        document.translatesAutoresizingMaskIntoConstraints = false
        scroll.documentView = document
        detail = document

        for view in [sidebar, brand, list, separator, footer, scroll] as [NSView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            root.addSubview(view)
        }
        NSLayoutConstraint.activate([
            sidebar.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            sidebar.topAnchor.constraint(equalTo: root.topAnchor),
            sidebar.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            sidebar.widthAnchor.constraint(equalToConstant: SettingsStyle.sidebarWidth),

            brand.leadingAnchor.constraint(equalTo: sidebar.leadingAnchor, constant: 18),
            brand.topAnchor.constraint(equalTo: root.topAnchor, constant: 56),
            list.leadingAnchor.constraint(equalTo: sidebar.leadingAnchor, constant: 10),
            list.trailingAnchor.constraint(equalTo: sidebar.trailingAnchor, constant: -10),
            list.topAnchor.constraint(equalTo: brand.bottomAnchor, constant: 20),
            separator.leadingAnchor.constraint(equalTo: sidebar.leadingAnchor, constant: 16),
            separator.trailingAnchor.constraint(equalTo: sidebar.trailingAnchor, constant: -16),
            separator.bottomAnchor.constraint(equalTo: footer.topAnchor, constant: -12),
            footer.leadingAnchor.constraint(equalTo: sidebar.leadingAnchor, constant: 18),
            footer.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -16),

            scroll.leadingAnchor.constraint(equalTo: sidebar.trailingAnchor),
            scroll.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: root.topAnchor),
            scroll.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            document.leadingAnchor.constraint(equalTo: scroll.contentView.leadingAnchor),
            document.trailingAnchor.constraint(equalTo: scroll.contentView.trailingAnchor),
            document.topAnchor.constraint(equalTo: scroll.contentView.topAnchor)
        ])
        select(page)
    }

    private func select(_ key: String) {
        // Older entry points ("general", "appearance") live on Overview now.
        page = Self.pages.contains { $0.key == key } ? key : "overview"
        for item in sidebarItems { item.selected = item.key == page }
        guard let host = detail else { return }
        host.subviews.forEach { $0.removeFromSuperview() }
        host.enclosingScrollView?.contentView.scroll(to: .zero)
        let stack = NSStackView()
        stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        host.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: host.leadingAnchor, constant: SettingsStyle.margin),
            stack.trailingAnchor.constraint(equalTo: host.trailingAnchor, constant: -SettingsStyle.margin),
            stack.topAnchor.constraint(equalTo: host.topAnchor, constant: 28),
            stack.bottomAnchor.constraint(equalTo: host.bottomAnchor, constant: -SettingsStyle.margin)
        ])
        let content = Page(stack: stack)
        switch page {
        case "apps": appsPage(content)
        case "engine": enginePage(content)
        case "rules": rulesPage(content)
        case "dictionary": dictionaryPage(content)
        case "shortcuts": shortcutsPage(content)
        case "permissions": permissionsPage(content)
        case "privacy": privacyPage(content)
        default: overviewPage(content)
        }
    }

    // Collects a page's views so spacing stays on the 8 pt grid.
    private struct Page {
        let stack: NSStackView
        func header(_ title: String, _ subtitle: String) {
            let heading = NSTextField(labelWithString: title)
            heading.font = .systemFont(ofSize: 24, weight: .semibold)
            add(heading)
            let detail = SettingsController.text(subtitle, size: 13, color: .secondaryLabelColor)
            add(detail, spacingBefore: 4)
        }
        func section(_ title: String) {
            let label = NSTextField(labelWithString: title)
            label.font = .systemFont(ofSize: 13, weight: .semibold)
            add(label, spacingBefore: 24)
        }
        func add(_ view: NSView, spacingBefore: CGFloat? = nil, fill: Bool = true) {
            stack.addArrangedSubview(view)
            if fill { view.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true }
            if let spacingBefore, stack.arrangedSubviews.count > 1 {
                stack.setCustomSpacing(spacingBefore, after: stack.arrangedSubviews[stack.arrangedSubviews.count - 2])
            }
        }
    }

    // MARK: - Building blocks

    static func text(_ value: String, size: CGFloat = 13, weight: NSFont.Weight = .regular, color: NSColor = .labelColor) -> NSTextField {
        let field = NSTextField(wrappingLabelWithString: value)
        field.font = .systemFont(ofSize: size, weight: weight); field.textColor = color
        field.isSelectable = false
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return field
    }

    private func group(_ rows: [NSView]) -> NSView {
        let box = FilledView(fill: SettingsStyle.group, edge: SettingsStyle.edge, radius: 10)
        let stack = NSStackView()
        stack.orientation = .vertical; stack.alignment = .width; stack.spacing = 0
        stack.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: box.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: box.trailingAnchor),
            stack.topAnchor.constraint(equalTo: box.topAnchor),
            stack.bottomAnchor.constraint(equalTo: box.bottomAnchor)
        ])
        for (index, row) in rows.enumerated() {
            if index > 0 {
                let line = NSBox(); line.boxType = .separator
                line.translatesAutoresizingMaskIntoConstraints = false
                let holder = Flipped()
                holder.addSubview(line)
                NSLayoutConstraint.activate([
                    line.leadingAnchor.constraint(equalTo: holder.leadingAnchor, constant: 16),
                    line.trailingAnchor.constraint(equalTo: holder.trailingAnchor, constant: -16),
                    line.centerYAnchor.constraint(equalTo: holder.centerYAnchor),
                    holder.heightAnchor.constraint(equalToConstant: 1)
                ])
                stack.addArrangedSubview(holder)
            }
            stack.addArrangedSubview(row)
        }
        return box
    }

    // Title (and optional description) on the left, value or control on the right.
    private func row(_ title: String?, _ subtitle: String? = nil, symbol: String? = nil, symbolColor: NSColor = .secondaryLabelColor,
                     icon: NSImage? = nil, leading: NSView? = nil, accessory: [NSView] = []) -> NSView {
        let container = Flipped()
        let label = NSStackView()
        label.orientation = .vertical; label.alignment = .leading; label.spacing = 2
        if let title { label.addArrangedSubview(Self.text(title, size: 13, weight: .medium)) }
        if let subtitle { label.addArrangedSubview(Self.text(subtitle, size: 11.5, color: .secondaryLabelColor)) }
        var views: [NSView] = []
        if let leading {
            views.append(leading)
        } else if let icon {
            let view = NSImageView(image: icon)
            view.translatesAutoresizingMaskIntoConstraints = false
            view.widthAnchor.constraint(equalToConstant: 24).isActive = true
            view.heightAnchor.constraint(equalToConstant: 24).isActive = true
            views.append(view)
        } else if let symbol {
            let view = ReviewStyle.symbol(symbol, size: 14, color: symbolColor)
            view.widthAnchor.constraint(equalToConstant: 20).isActive = true
            views.append(view)
        }
        if title != nil || subtitle != nil { views.append(label) }
        let spacer = NSView(); spacer.setContentHuggingPriority(.init(1), for: .horizontal)
        views.append(spacer)
        views.append(contentsOf: accessory)
        let line = NSStackView(views: views)
        line.orientation = .horizontal; line.alignment = .centerY; line.spacing = 10
        line.translatesAutoresizingMaskIntoConstraints = false
        for view in accessory { view.setContentCompressionResistancePriority(.required, for: .horizontal) }
        container.addSubview(line)
        NSLayoutConstraint.activate([
            line.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            line.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            line.topAnchor.constraint(equalTo: container.topAnchor, constant: 10),
            line.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -10),
            container.heightAnchor.constraint(greaterThanOrEqualToConstant: 44)
        ])
        return container
    }

    private func value(_ text: String, color: NSColor = .secondaryLabelColor) -> NSTextField {
        let field = NSTextField(labelWithString: text)
        field.font = .systemFont(ofSize: 13); field.textColor = color
        return field
    }

    private func note(_ text: String, symbol: String? = nil, color: NSColor = .secondaryLabelColor) -> NSView {
        let label = Self.text(text, size: 12, color: color)
        guard let symbol else { return label }
        let line = NSStackView(views: [ReviewStyle.symbol(symbol, size: 12, color: color), label])
        line.orientation = .horizontal; line.alignment = .firstBaseline; line.spacing = 6
        return line
    }

    private func toggle(_ on: Bool, label: String, changed: @escaping (Bool) -> Void) -> NSSwitch {
        let control = ClosureSwitch()
        control.state = on ? .on : .off
        control.handler = changed
        control.setAccessibilityLabel(label)
        return control
    }

    private func button(_ title: String, _ action: Selector, primary: Bool = false) -> NSButton {
        let b = NSButton(title: title, target: self, action: action)
        b.bezelStyle = .push; b.controlSize = .regular
        if primary { b.keyEquivalent = "\r"; b.bezelColor = .controlAccentColor }
        return b
    }

    private func link(_ title: String, _ action: Selector) -> NSButton {
        let b = NSButton(title: title, target: self, action: action)
        b.isBordered = false
        b.attributedTitle = NSAttributedString(string: title, attributes: [.font: NSFont.systemFont(ofSize: 13), .foregroundColor: NSColor.linkColor])
        return b
    }

    private func buttons(_ views: [NSView]) -> NSView {
        let line = NSStackView(views: views)
        line.orientation = .horizontal; line.spacing = 8
        return line
    }

    private var destination: ReviewDestination { NativeReview.shared.engineDestination }

    private var resolvedEngine: EngineKind {
        let path = UserDefaults.standard.string(forKey: "opencode.executable") ?? executable.stringValue
        return EngineChoice.resolve(saved: EngineSelection.saved,
                                    openCodeInstalled: FileManager.default.isExecutableFile(atPath: path),
                                    appleAvailable: AppleIntelligenceReview.isAvailable)
    }

    private static let presets: [(name: String, url: String, model: String)] = [
        ("OpenAI", "https://api.openai.com/v1", "gpt-4o-mini"),
        ("Anthropic", "https://api.anthropic.com/v1", "claude-haiku-5-5"),
        ("Google Gemini", "https://generativelanguage.googleapis.com/v1beta/openai", "gemini-3.8-flash"),
        ("Mistral", "https://api.mistral.ai/v1", "mistral-small-latest"),
        ("DeepSeek", "https://api.deepseek.com/v1", "deepseek-chat"),
        ("OpenRouter", "https://openrouter.ai/api/v1", "openai/gpt-4o-mini"),
        ("Groq", "https://api.groq.com/openai/v1", "llama-3.3-70b-versatile"),
        ("Ollama", "http://localhost:11434/v1", "qwen2.5:7b"),
        ("LM Studio", "http://localhost:1234/v1", "local-model"),
        (L.t("Personalizado", "Custom"), "", "")
    ]

    // MARK: - Pages

    private func overviewPage(_ page: Page) {
        page.header(L.t("Visão geral", "Overview"), L.t("Seu assistente de escrita, num relance.", "Your writing assistant, at a glance."))
        let trusted = PermissionMonitor.shared.trusted
        if !trusted { page.add(accessCallout(), spacingBefore: 24) }
        page.section(L.t("Status", "Status"))
        let engine = destination
        page.add(group([
            row(L.t("Acessibilidade", "Accessibility"), symbol: trusted ? "checkmark" : "exclamationmark.triangle",
                symbolColor: trusted ? ReviewStyle.success : ReviewStyle.improvement,
                accessory: [value(trusted ? L.t("Ligada", "On") : L.t("Desligada", "Off"), color: trusted ? ReviewStyle.success : ReviewStyle.improvement)]),
            row(L.t("Motor de IA", "AI engine"), symbol: "cpu",
                accessory: [value(engine.onDevice ? L.t("Neste Mac", "On this Mac") : engine.line)])
        ]))
        page.section(L.t("Geral", "General"))
        let review = toggle(NativeReview.shared.isEnabled, label: L.t("Revisar ao digitar", "Check while typing")) { [weak self] on in
            NativeReview.shared.setEnabled(on); self?.updateReview()
        }
        reviewSwitch = review
        language.target = self; language.action = #selector(changeLanguage)
        language.removeAllItems()
        for (key, title) in [("system", L.t("Seguir o sistema", "Follow system")), ("pt", "Português"), ("en", "English")] {
            language.addItem(withTitle: title); language.lastItem?.representedObject = key
            if key == L.selection { language.select(language.lastItem) }
        }
        language.setAccessibilityLabel(L.t("Idioma", "Language"))
        let theme = NSSegmentedControl(labels: [L.t("Sistema", "System"), L.t("Claro", "Light"), L.t("Escuro", "Dark")],
                                       trackingMode: .selectOne, target: self, action: #selector(changeAppearance(_:)))
        theme.selectedSegment = ["system", "light", "dark"].firstIndex(of: appearanceValue) ?? 0
        theme.setAccessibilityLabel(L.t("Aparência", "Appearance"))
        let launch = toggle(LaunchAtLogin.isEnabled, label: L.t("Abrir no login", "Launch at login")) { [weak self] on in
            if let error = LaunchAtLogin.set(on) {
                self?.launchLoginError = error
            } else {
                self?.launchLoginError = nil
            }
            self?.select("overview")
        }
        page.add(group([
            row(L.t("Revisar ao digitar", "Check while typing"), L.t("Revisa após uma pausa. Nada muda sem seu clique.", "Checks after a pause. Nothing changes without your click."),
                symbol: "text.badge.checkmark", accessory: [review]),
            row(L.t("Idioma", "Language"), L.t("Interface e revisão: português e inglês.", "Interface and review: Portuguese and English."),
                symbol: "globe", accessory: [language]),
            row(L.t("Aparência", "Appearance"), symbol: "circle.lefthalf.filled", accessory: [theme]),
            row(L.t("Abrir no login", "Launch at login"), L.t("Abre junto com o Mac.", "Starts with your Mac."),
                symbol: "power", accessory: [launch])
        ]))
        if let error = launchLoginError {
            page.add(note(error, symbol: "exclamationmark.triangle", color: ReviewStyle.improvement), spacingBefore: 10)
        }
        page.section(L.t("Prévia", "Live preview"))
        let caption = Self.text(L.t("Texto de exemplo, marcado como no seu app.", "Sample text, marked the way it shows in your apps."), size: 12, color: .secondaryLabelColor)
        let preview = PreviewText(text: "I has finished teh draft and we can discuss about it tomorow.\nA gente terminamos o relatório e agente conversa amanhã.",
                                  marks: ["has", "teh", "discuss about it", "tomorow", "terminamos", "agente"])
        let legend = NSStackView(views: [MarkSwatch(), Self.text(L.t("Correção", "Correction"), size: 12, color: .secondaryLabelColor)])
        legend.orientation = .horizontal; legend.spacing = 8; legend.setCustomSpacing(24, after: legend.arrangedSubviews[1])
        let inner = Flipped()
        for view in [caption, preview, legend] as [NSView] { view.translatesAutoresizingMaskIntoConstraints = false; inner.addSubview(view) }
        NSLayoutConstraint.activate([
            caption.leadingAnchor.constraint(equalTo: inner.leadingAnchor, constant: 16),
            caption.trailingAnchor.constraint(lessThanOrEqualTo: inner.trailingAnchor, constant: -16),
            caption.topAnchor.constraint(equalTo: inner.topAnchor, constant: 14),
            preview.leadingAnchor.constraint(equalTo: inner.leadingAnchor, constant: 16),
            preview.trailingAnchor.constraint(equalTo: inner.trailingAnchor, constant: -16),
            preview.topAnchor.constraint(equalTo: caption.bottomAnchor, constant: 12),
            legend.leadingAnchor.constraint(equalTo: inner.leadingAnchor, constant: 16),
            legend.topAnchor.constraint(equalTo: preview.bottomAnchor, constant: 14),
            legend.bottomAnchor.constraint(equalTo: inner.bottomAnchor, constant: -16)
        ])
        page.add(group([inner]))
        page.add(note(L.t("Verificações locais rodam na hora, mesmo sem IA.", "Local checks run instantly, even without AI."), symbol: "lock", color: ReviewStyle.success), spacingBefore: 12)
        page.add(button(L.t("Mostrar boas-vindas novamente", "Show welcome again"), #selector(showWelcome)), spacingBefore: 12, fill: false)
    }

    private func shortcutsPage(_ page: Page) {
        page.header(L.t("Atalhos", "Shortcuts"), L.t("Abrem o cartão e reescrevem nos apps ligados. Pausar funciona em qualquer app.",
                                                     "Open the card and rewrite in enabled apps. Pause works in any app."))
        page.section(L.t("Globais", "Global"))
        page.add(group([
            shortcutRow(.openCard, L.t("Abrir o cartão do campo", "Open the field card")),
            shortcutRow(.rewriteSelection, L.t("Reescrever a seleção", "Rewrite the selection")),
            shortcutRow(.pauseReview, L.t("Pausar ou retomar", "Pause or resume"))
        ]))
        page.add(note(L.t("Clique no atalho para gravar outro. Os três valem só nos apps ativos.",
                          "Click a shortcut to record another one. They only apply to enabled apps.")), spacingBefore: 12)
    }

    private func shortcutRow(_ name: KeyboardShortcuts.Name, _ title: String) -> NSView {
        row(title, nil, symbol: "keyboard", leading: KeyboardShortcuts.RecorderCocoa(for: name))
    }

    @objc private func saveLanguageTool() {
        guard let url = URL(string: languageToolURL.stringValue), EngineChoice.isAllowedBaseURL(url) else { NSSound.beep(); return }
        UserDefaults.standard.set(url.absoluteString, forKey: "languagetool.url")
    }

    @objc private func showWelcome() {
        UserDefaults.standard.set(false, forKey: "onboarding.completed")
        NotificationCenter.default.post(name: .showOnboarding, object: nil)
    }

    private func accessCallout() -> NSView {
        let box = FilledView(fill: SettingsStyle.calloutFill, edge: SettingsStyle.calloutEdge, radius: 10)
        let icon = ReviewStyle.symbol("accessibility", size: 18, color: ReviewStyle.improvement)
        let title = Self.text(L.t("O Lyno ainda não vê o seu texto", "Lyno can't see your text yet"), size: 13, weight: .semibold)
        let detail = Self.text(L.t("Ative a Acessibilidade para ele ler o campo onde você digita. Campos de senha nunca são lidos.",
                                   "Turn on Accessibility so it can read the field you're typing in. Password fields are never read."),
                               size: 12, color: .secondaryLabelColor)
        let allow = button(L.t("Permitir acesso…", "Allow access…"), #selector(requestPermission), primary: true)
        let text = NSStackView(views: [title, detail, allow])
        text.orientation = .vertical; text.alignment = .leading; text.spacing = 4
        text.setCustomSpacing(12, after: detail)
        let line = NSStackView(views: [icon, text])
        line.orientation = .horizontal; line.alignment = .top; line.spacing = 12
        line.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(line)
        NSLayoutConstraint.activate([
            line.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 16),
            line.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -16),
            line.topAnchor.constraint(equalTo: box.topAnchor, constant: 14),
            line.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -14)
        ])
        box.setAccessibilityElement(true)
        box.setAccessibilityRole(.group)
        box.setAccessibilityLabel(title.stringValue)
        return box
    }

    private func appsPage(_ page: Page) {
        page.header(L.t("Apps", "Apps"), L.t("Escolha onde o Lyno revisa sua escrita.", "Choose where Lyno checks your writing."))
        let list = NativeReview.shared.appList
        let shown = visibleApps
        let sections: [(String, [String])] = [
            (L.t("Apps validados", "Validated apps"), shown.filter { list.validated.contains($0) }),
            (L.t("Encontrados neste Mac · ainda não testados", "Detected on this Mac · not tested yet"), shown.filter { !list.validated.contains($0) && !list.canRemove($0) }),
            (L.t("Adicionados por você", "Added by you"), shown.filter { list.canRemove($0) })
        ]
        for (title, bundles) in sections where !bundles.isEmpty {
            page.section(title)
            page.add(group(bundles.compactMap { appRow($0, list: list) }))
        }
        if shown.isEmpty {
            page.section(L.t("Nenhum app", "No apps"))
            page.add(group([row(L.t("Nenhum app de escrita conhecido foi encontrado.", "No known writing app was found."), L.t("Adicione um abaixo.", "Add one below."))]))
        }
        page.add(button(L.t("Adicionar app…", "Add app…"), #selector(addApp)), spacingBefore: 24, fill: false)
        page.add(note(L.t("A revisão só roda nos apps ligados e nunca em campos de senha.", "Checks run only in enabled apps and never in password fields.")), spacingBefore: 12)
    }

    private func appRow(_ bundle: String, list: AppList) -> NSView? {
        guard let url = Self.appURL(bundle) else { return nil }
        let name = FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
        let control = toggle(list.allows(bundle), label: name) { on in NativeReview.shared.setAppEnabled(bundle, on) }
        var accessory: [NSView] = []
        if list.canRemove(bundle) {
            let remove = link(L.t("Remover", "Remove"), #selector(removeApp(_:)))
            remove.identifier = NSUserInterfaceItemIdentifier(bundle)
            remove.setAccessibilityLabel(L.t("Remover \(name)", "Remove \(name)"))
            accessory.append(remove)
        }
        accessory.append(control)
        let status = list.validated.contains(bundle) ? L.t("Testado", "Tested") : L.t("Experimental", "Experimental")
        return row(name, status, icon: NSWorkspace.shared.icon(forFile: url.path), accessory: accessory)
    }

    private func enginePage(_ page: Page) {
        page.header(L.t("Motor", "Engine"), L.t("Escolha como as sugestões de IA são geradas.", "Choose how AI suggestions are generated."))
        page.section(L.t("Motor de IA", "AI engine"))
        let selected = resolvedEngine
        page.add(group([
            engineOption(.opencode, "OpenCode", L.t("Usa o modelo escolhido no OpenCode.", "Uses the model chosen in OpenCode."),
                         symbol: "terminal", selected: selected, accessory: [value(L.t("Avançado", "Advanced"))]),
            engineOption(.apple, "Apple Intelligence",
                         AppleIntelligenceReview.isAvailable
                            ? L.t("Roda neste Mac, sem baixar nada.", "Runs on this Mac, nothing to download.")
                            : (AppleIntelligenceReview.unavailableReason ?? L.t("Indisponível.", "Unavailable.")),
                         symbol: "apple.logo", selected: selected,
                         accessory: [value(AppleIntelligenceReview.isAvailable ? L.t("Neste Mac", "On this Mac") : L.t("Indisponível", "Unavailable"),
                                           color: AppleIntelligenceReview.isAvailable ? ReviewStyle.success : ReviewStyle.improvement)],
                         enabled: AppleIntelligenceReview.isAvailable),
            engineOption(.openai, L.t("API compatível com OpenAI", "OpenAI-compatible API"),
                         L.t("OpenAI, OpenRouter, Groq, Ollama, LM Studio.", "OpenAI, OpenRouter, Groq, Ollama, LM Studio."),
                         symbol: "cloud", selected: selected),
            engineOption(.none, L.t("Somente local", "Local only"), L.t("Ortografia e regras, sem IA.", "Spelling and rules, no AI."),
                         symbol: "minus.circle", selected: selected)
        ]))
        switch selected {
        case .opencode: openCodeConfig(page)
        case .apple:
            page.add(note(L.t("O texto não sai deste Mac. Campos acima de 2.500 caracteres ficam só nas correções locais.",
                              "Text never leaves this Mac. Fields over 2,500 characters stay on local corrections.")), spacingBefore: 16)
        case .openai: remoteConfig(page)
        case .none:
            page.add(note(L.t("Ortografia, gramática e regras continuam funcionando. Reescrever e sugestões de IA ficam desligados.",
                              "Spelling, grammar and rules keep working. Rewrite and AI suggestions stay off.")), spacingBefore: 16)
        }
        page.add(note(L.t("Ortografia e regras locais sempre rodam primeiro. Credenciais ficam no OpenCode ou no Keychain do macOS.",
                          "Local spelling and rules always run first. Credentials stay in OpenCode or in the macOS Keychain.")), spacingBefore: 24)
    }

    private func engineOption(_ kind: EngineKind, _ title: String, _ detail: String, symbol: String,
                              selected: EngineKind, accessory: [NSView] = [], enabled: Bool = true) -> NSView {
        let radio = NSButton(radioButtonWithTitle: "", target: self, action: #selector(chooseEngine(_:)))
        radio.tag = EngineKind.allCases.firstIndex(of: kind) ?? 0
        radio.state = selected == kind ? .on : .off
        radio.isEnabled = enabled
        radio.setAccessibilityLabel(title)
        return row(title, detail, symbol: symbol, leading: radio, accessory: accessory)
    }

    private func openCodeConfig(_ page: Page) {
        page.section(L.t("Configuração", "Configuration"))
        executable.widthAnchor.constraint(equalToConstant: 250).isActive = true
        model.widthAnchor.constraint(equalToConstant: 250).isActive = true
        configure(loadButton, L.t("Atualizar modelos", "Refresh models"), #selector(loadModels))
        configure(testButton, L.t("Verificar serviço", "Check service"), #selector(testConnection))
        configure(suggestButton, "", #selector(useSuggestedModel))
        let status = NSStackView(views: [feedback, suggestButton])
        status.orientation = .vertical; status.alignment = .leading; status.spacing = 6
        page.add(group([
            row(L.t("Executável", "Executable"), accessory: [executable]),
            row(L.t("Modelo", "Model"), accessory: [model]),
            row(L.t("Status", "Status"), accessory: [loadButton, testButton]),
            padded(status)
        ]))
        configure(saveButton, L.t("Salvar", "Save"), #selector(save))
        saveButton.keyEquivalent = "s"; saveButton.keyEquivalentModifierMask = .command
        page.add(saveButton, spacingBefore: 16, fill: false)
        refreshFeedback()
    }

    private func remoteConfig(_ page: Page) {
        page.section(L.t("Conexão", "Connection"))
        preset.removeAllItems()
        for item in Self.presets { preset.addItem(withTitle: item.name) }
        preset.selectItem(withTitle: Self.presets.first { $0.url == baseURLField.stringValue }?.name ?? Self.presets.last!.name)
        preset.target = self; preset.action = #selector(changePreset)
        preset.setAccessibilityLabel(L.t("Predefinição", "Preset"))
        preset.widthAnchor.constraint(equalToConstant: 250).isActive = true
        baseURLField.widthAnchor.constraint(equalToConstant: 300).isActive = true
        remoteModelField.widthAnchor.constraint(equalToConstant: 300).isActive = true
        apiKeyField.widthAnchor.constraint(equalToConstant: 300).isActive = true
        let host = URL(string: baseURLField.stringValue)?.host ?? ""
        apiKeyField.placeholderString = Keychain.read(host: host) == nil ? "sk-…" : "••••••••"
        configure(checkEngineButton, L.t("Verificar", "Check"), #selector(checkRemote))
        page.add(group([
            row(L.t("Predefinição", "Preset"), accessory: [preset]),
            row(L.t("URL base", "Base URL"), L.t("HTTPS ou local.", "HTTPS or local."), accessory: [baseURLField]),
            row(L.t("Modelo", "Model"), accessory: [remoteModelField]),
            row(L.t("Chave de API", "API key"), L.t("Keychain.", "Keychain."), accessory: [apiKeyField]),
            row(L.t("Status", "Status"), accessory: [checkEngineButton, button(L.t("Salvar", "Save"), #selector(saveRemote))])
        ]))
        if let status = engineStatus() {
            page.add(note(status.text, symbol: status.symbol, color: status.color), spacingBefore: 12)
        }
    }

    private func engineStatus() -> (text: String, symbol: String, color: NSColor)? {
        switch engineCheckState {
        case "checking": return (L.t("Verificando…", "Checking…"), "hourglass", .secondaryLabelColor)
        case "ok": return (L.t("Conectado. \(engineCheckDetail) sugestões na frase de teste.", "Connected. \(engineCheckDetail) suggestions on the test sentence."), "checkmark.circle", ReviewStyle.success)
        case "http": return (L.t("HTTP \(engineCheckDetail). Verifique URL, modelo e chave.", "HTTP \(engineCheckDetail). Check the URL, model and key."), "exclamationmark.triangle", ReviewStyle.improvement)
        case "failed": return (L.t("Não foi possível conectar. Verifique URL, modelo e chave.", "Couldn't connect. Check the URL, model and key."), "exclamationmark.triangle", ReviewStyle.improvement)
        case "invalid": return (L.t("Use HTTPS ou HTTP apenas em localhost.", "Use HTTPS, or HTTP only on localhost."), "exclamationmark.triangle", ReviewStyle.improvement)
        case "emptyModel": return (L.t("Informe o modelo.", "Enter the model."), "exclamationmark.triangle", ReviewStyle.improvement)
        case "saved": return (L.t("Configuração salva.", "Settings saved."), "checkmark.circle", ReviewStyle.success)
        default: return nil
        }
    }

    @objc private func chooseEngine(_ sender: NSButton) {
        let kinds = EngineKind.allCases
        guard kinds.indices.contains(sender.tag) else { return }
        let kind = kinds[sender.tag]
        EngineSelection.store(kind)
        if kind == .openai {
            let url = baseURLField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            let name = remoteModelField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !url.isEmpty { UserDefaults.standard.set(url, forKey: "openai.baseURL") }
            if !name.isEmpty { UserDefaults.standard.set(name, forKey: "openai.model") }
        }
        engineCheckState = "idle"
        select("engine")
    }

    @objc private func changePreset() {
        guard let item = Self.presets.first(where: { $0.name == preset.titleOfSelectedItem }) else { return }
        // Never carry an unsaved key across provider selections.
        apiKeyField.stringValue = ""
        apiKeyField.placeholderString = "sk-…"
        if !item.url.isEmpty { baseURLField.stringValue = item.url }
        if !item.model.isEmpty { remoteModelField.stringValue = item.model }
    }

    private func remoteConfiguration() -> (URL, String, String)? {
        let value = baseURLField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = remoteModelField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: value), EngineChoice.isAllowedBaseURL(url) else {
            engineCheckState = "invalid"; select("engine"); return nil
        }
        guard !name.isEmpty else {
            engineCheckState = "emptyModel"; select("engine"); return nil
        }
        let key = apiKeyField.stringValue.isEmpty ? (Keychain.read(host: url.host ?? "") ?? "") : apiKeyField.stringValue
        return (url, name, key)
    }

    @objc private func saveRemote() {
        guard let (url, name, key) = remoteConfiguration() else { return }
        UserDefaults.standard.set(url.absoluteString, forKey: "openai.baseURL")
        UserDefaults.standard.set(name, forKey: "openai.model")
        if !apiKeyField.stringValue.isEmpty {
            Keychain.save(key, host: url.host ?? "")
            apiKeyField.stringValue = ""
            apiKeyField.placeholderString = "••••••••"
        }
        EngineSelection.store(.openai)
        engineCheckState = "saved"
        select("engine")
    }

    @objc private func checkRemote() {
        guard !busy, let (url, name, key) = remoteConfiguration() else { return }
        busy = true
        engineCheckState = "checking"
        select("engine")
        let language = L.language
        DispatchQueue.global(qos: .userInitiated).async {
            var state = "failed", detail = ""
            let engine = try? OpenAICompatibleReview(baseURL: url, model: name, apiKey: key)
            do {
                guard let engine else { throw ReviewFailure.isolation }
                let response = try engine.review("wrng word", language: language, part: .issues)
                state = "ok"; detail = "\(response.issues.count)"
            } catch {
                if let code = engine?.statusCode() { state = "http"; detail = "\(code)" }
            }
            DispatchQueue.main.async {
                self.busy = false
                self.engineCheckState = state
                self.engineCheckDetail = detail
                self.select("engine")
            }
        }
    }

    private func rulesPage(_ page: Page) {
        page.header(L.t("Regras", "Rules"), L.t("Verificações de ortografia e gramática locais.", "Manage instant spelling and grammar checks."))
        page.add(note(L.t("Neste Mac", "On device"), symbol: "lock", color: ReviewStyle.success), spacingBefore: 16)
        page.section(L.t("Verificações", "Writing checks"))
        let clarity = toggle(UserDefaults.standard.bool(forKey: "clarity.enabled"), label: L.t("Sugerir clareza", "Suggest clearer wording")) { on in
            UserDefaults.standard.set(on, forKey: "clarity.enabled")
        }
        page.add(group(Self.rules.map { rule in
            let control = toggle(!disabledRules.contains(rule.id), label: rule.title) { [weak self] on in
                guard let self else { return }
                if on { self.disabledRules.remove(rule.id) } else { self.disabledRules.insert(rule.id) }
            }
            return row(rule.title, rule.example, accessory: [value(rule.lang), control])
        } + [
            row(L.t("Sugerir clareza", "Suggest clearer wording"), L.t("A IA marca frases que podem ficar mais claras. Requer OpenCode ou API; a Apple Intelligence só corrige.",
                                                                       "The AI marks sentences that could be clearer. Needs OpenCode or an API; Apple Intelligence only fixes errors."),
                symbol: "sparkles", accessory: [clarity]),
            row(L.t("Ortografia", "Spelling"), L.t("Dicionário do macOS · PT-BR, EN", "macOS dictionary · PT-BR, EN"), accessory: [value(L.t("Sempre ligada", "Always on"))])
        ]))
        page.section(L.t("LanguageTool", "LanguageTool"))
        let languageTool = toggle(UserDefaults.standard.bool(forKey: "languagetool.enabled"), label: L.t("LanguageTool", "LanguageTool")) { on in
            UserDefaults.standard.set(on, forKey: "languagetool.enabled")
        }
        languageToolURL.widthAnchor.constraint(equalToConstant: 260).isActive = true
        configure(saveLanguageToolButton, L.t("Salvar", "Save"), #selector(saveLanguageTool))
        page.add(group([
            row(L.t("LanguageTool", "LanguageTool"), L.t("Regras extras, sem IA. Funciona com qualquer motor.", "Extra rules, no AI. Works with any engine."),
                symbol: "text.magnifyingglass", accessory: [languageTool]),
            row(L.t("Servidor", "Server"), L.t("Padrão: localhost:8081 (brew install languagetool).", "Default: localhost:8081 (brew install languagetool)."),
                accessory: [languageToolURL, saveLanguageToolButton])
        ]))
        page.add(note(L.t("Só HTTPS, ou HTTP neste Mac. Com um servidor remoto (como o público), o texto sai deste Mac.", "HTTPS only, or HTTP on this Mac. With a remote server (such as the public one), text leaves this Mac.")), spacingBefore: 10)
        page.add(note(L.t("Essas regras rodam localmente e valem na hora, antes da IA responder.",
                          "These checks run locally and apply right away, before the AI answers.")), spacingBefore: 12)
    }

    private func dictionaryPage(_ page: Page) {
        page.header(L.t("Dicionário", "Dictionary"), L.t("Palavras que o Lyno nunca deve marcar.", "Words you've chosen to keep."))
        page.section(L.t("Dicionário pessoal", "Personal dictionary"))
        wordField.placeholderString = L.t("Palavra para adicionar", "Word to add")
        wordField.bezelStyle = .roundedBezel
        wordField.target = self; wordField.action = #selector(addWord)
        wordField.setAccessibilityLabel(L.t("Palavra para adicionar", "Word to add"))
        wordField.widthAnchor.constraint(greaterThanOrEqualToConstant: 280).isActive = true
        let add = button(L.t("Adicionar", "Add"), #selector(addWord))
        let entry = NSStackView(views: [wordField, add])
        entry.orientation = .horizontal; entry.spacing = 8
        page.add(group([padded(entry)]))
        page.section(L.t("Palavras salvas", "Saved words"))
        let words = dictionary.storage
        page.add(group(words.isEmpty ? [row(L.t("Nenhuma palavra ainda", "No words yet"), L.t("Use “Adicionar ao dicionário” no cartão de sugestões.", "Use “Add to dictionary” in the suggestion card."))]
                        : words.map { word in
            let remove = link(L.t("Remover", "Remove"), #selector(removeWord(_:)))
            remove.identifier = NSUserInterfaceItemIdentifier(word)
            remove.setAccessibilityLabel(L.t("Remover \(word)", "Remove \(word)"))
            return row(word, accessory: [remove])
        }))
        page.section(L.t("Sugestões ignoradas", "Ignored suggestions"))
        let count = NativeReview.shared.ignoredCount
        let clear = button(L.t("Limpar", "Clear"), #selector(clearIgnored))
        clear.isEnabled = count > 0
        page.add(group([row(L.t("\(count) ignoradas", "\(count) ignored"), L.t("Guardadas como hash por frase, não como texto.", "Stored as hashes per sentence, not as text."), accessory: [clear])]))
        page.add(note(L.t("Palavras salvas também valem para a ortografia.", "Saved words are ignored by spelling checks too.")), spacingBefore: 12)
    }

    private func permissionsPage(_ page: Page) {
        page.header(L.t("Permissões", "Permissions"), L.t("Permita que o Lyno funcione nos outros apps.", "Allow Lyno to work in other apps."))
        let trusted = PermissionMonitor.shared.trusted
        page.section(L.t("Status", "Status"))
        page.add(group([row(L.t("Acessibilidade", "Accessibility"), L.t("Ler o campo focado, desenhar sublinhados e aplicar mudanças.", "Read the focused field, draw underlines and apply changes."),
                            symbol: "accessibility", symbolColor: trusted ? ReviewStyle.success : ReviewStyle.improvement,
                            accessory: [value(trusted ? L.t("Ligada", "On") : L.t("Desligada", "Off"), color: trusted ? ReviewStyle.success : ReviewStyle.improvement)])]))
        if trusted {
            page.add(note(L.t("O Lyno já pode revisar sua escrita.", "Lyno can check your writing."), symbol: "checkmark.circle", color: ReviewStyle.success), spacingBefore: 12)
            page.add(buttons([button(L.t("Abrir Ajustes do Sistema…", "Open System Settings…"), #selector(openPermissions)),
                              button(L.t("Verificar novamente", "Check again"), #selector(recheckPermission))]), spacingBefore: 16, fill: false)
        } else {
            page.section(L.t("Ativar a Acessibilidade", "Enable Accessibility"))
            let steps = [
                L.t("Clique em Permitir acesso. O macOS abre Privacidade e Segurança.", "Click Allow access. macOS opens Privacy & Security."),
                L.t("Ligue o Lyno na lista de Acessibilidade.", "Turn on Lyno in the Accessibility list."),
                L.t("Volte aqui. Esta janela atualiza sozinha.", "Come back here. This window updates by itself.")
            ]
            page.add(group(steps.enumerated().map { index, step in
                let line = NSStackView(views: [StepNumber(index + 1), Self.text(step, size: 13)])
                line.orientation = .horizontal; line.alignment = .centerY; line.spacing = 12
                return padded(line)
            }))
            page.add(buttons([button(L.t("Permitir acesso…", "Allow access…"), #selector(requestPermission), primary: true),
                              button(L.t("Verificar novamente", "Check again"), #selector(recheckPermission))]), spacingBefore: 16, fill: false)
        }
        page.add(note(L.t("Já estava ligado? Desligue e ligue de novo: um build com outra assinatura precisa da permissão outra vez.",
                          "Already on? Turn it off and on again: a build with a different signature needs the permission again.")), spacingBefore: 16)
        let path = NSTextField(labelWithString: Bundle.main.bundlePath)
        path.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
        path.textColor = .tertiaryLabelColor
        path.lineBreakMode = .byTruncatingMiddle
        page.add(path, spacingBefore: 8)
    }

    private func privacyPage(_ page: Page) {
        page.header(L.t("Privacidade", "Privacy"), L.t("Controle para onde seu texto vai.", "Control where your text is processed."))
        page.section(L.t("Processamento", "Data processing"))
        let engine = destination
        page.add(group([
            row(L.t("Verificações instantâneas ficam no Mac", "Instant checks stay on device"), L.t("Ortografia e regras rodam neste Mac.", "Spelling and grammar rules run on this Mac."),
                symbol: "lock", symbolColor: ReviewStyle.success),
            row(L.t("A IA usa o motor escolhido", "AI uses the selected engine"), engine.line,
                symbol: engine.onDevice ? "lock" : "globe", symbolColor: engine.onDevice ? ReviewStyle.success : .secondaryLabelColor),
            row(L.t("Campos de senha são ignorados", "Password fields are excluded"), L.t("Sempre ativo; não pode ser desligado.", "Always on; can't be turned off."),
                symbol: "lock.shield", symbolColor: ReviewStyle.success),
            row(L.t("Máximo por revisão", "Max text per review"), symbol: "text.alignleft", accessory: [value(L.t("4.000 caracteres", "4,000 characters"))]),
            row(L.t("Histórico de revisão", "Review history"), symbol: "clock", accessory: [value(L.t("Não armazenado", "Not stored"))]),
            row(L.t("Diagnóstico", "Diagnostics"), symbol: "chart.bar", accessory: [value(L.t("Só contagens", "Counts only"))])
        ]))
        page.section(L.t("Processamento remoto", "Remote processing"))
        page.add(Self.text(L.t("Um motor remoto só recebe texto depois que você o escolhe explicitamente. O Lyno nunca muda de motor sozinho.",
                               "A remote engine receives text only after you explicitly choose it. Lyno never switches engines on its own."),
                           size: 13, color: .secondaryLabelColor))
        page.add(button(L.t("Revisar ajustes do motor", "Review engine settings"), #selector(openEnginePage)), spacingBefore: 12, fill: false)
        page.section(L.t("Atualizações", "Updates"))
        let updates = toggle(UserDefaults.standard.bool(forKey: "updates.enabled"),
                             label: L.t("Verificar atualizações", "Check for updates")) { on in
            UserDefaults.standard.set(on, forKey: "updates.enabled")
            if on { UpdateChecker.shared.checkNow() }
        }
        page.add(group([
            row(L.t("Verificar atualizações", "Check for updates"),
                L.t("Uma vez por dia, só a versão. Nenhum texto é enviado.", "Once a day, only the version. No text is sent."),
                symbol: "arrow.triangle.2.circlepath", accessory: [updates])
        ]))
    }

    private func padded(_ view: NSView) -> NSView {
        let holder = Flipped()
        view.translatesAutoresizingMaskIntoConstraints = false
        holder.addSubview(view)
        NSLayoutConstraint.activate([
            view.leadingAnchor.constraint(equalTo: holder.leadingAnchor, constant: 16),
            view.trailingAnchor.constraint(lessThanOrEqualTo: holder.trailingAnchor, constant: -16),
            view.topAnchor.constraint(equalTo: holder.topAnchor, constant: 10),
            view.bottomAnchor.constraint(equalTo: holder.bottomAnchor, constant: -10)
        ])
        return holder
    }
    private func spacer() -> NSView {
        let view = NSView(); view.setContentHuggingPriority(.init(1), for: .horizontal)
        return view
    }

    // MARK: - Stored settings

    private var dictionary: PersonalDictionary {
        get { PersonalDictionary(words: UserDefaults.standard.stringArray(forKey: "dictionary.words") ?? []) }
        set { UserDefaults.standard.set(newValue.storage, forKey: "dictionary.words") }
    }
    private var disabledRules: Set<String> {
        get { Set(UserDefaults.standard.stringArray(forKey: "rules.disabled") ?? []) }
        set { UserDefaults.standard.set(newValue.sorted(), forKey: "rules.disabled") }
    }
    private var appearanceValue: String { UserDefaults.standard.string(forKey: "ui.appearance") ?? "system" }

    private func applyAppearance() {
        switch appearanceValue {
        case "light": NSApp.appearance = NSAppearance(named: .aqua)
        case "dark": NSApp.appearance = NSAppearance(named: .darkAqua)
        default: NSApp.appearance = nil
        }
    }

    // MARK: - Actions

    @objc private func openEnginePage() { select("engine") }
    @objc private func changeLanguage() {
        if let key = language.selectedItem?.representedObject as? String { L.set(key) }
    }
    @objc private func changeAppearance(_ sender: NSSegmentedControl) {
        UserDefaults.standard.set(["system", "light", "dark"][max(0, sender.selectedSegment)], forKey: "ui.appearance")
        applyAppearance()
    }
    @objc private func openPermissions() { PermissionMonitor.shared.openSettings() }
    @objc private func requestPermission() { PermissionMonitor.shared.request() }
    @objc private func recheckPermission() {
        PermissionMonitor.shared.refresh()
        select("permissions")
    }
    @objc private func loadModels() { run(arguments: ["models"], listing: true) }
    @objc private func useSuggestedModel() {
        guard let suggestion = suggestedModel else { return }
        model.stringValue = suggestion
        save()
    }
    @objc private func addApp() {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = true
        panel.prompt = L.t("Adicionar", "Add")
        panel.beginSheetModal(for: window) { [weak self] response in
            guard response == .OK, let self else { return }
            Self.addApps(at: panel.urls)
            self.select("apps")
        }
    }
    // Same path the "Add app…" picker uses; returns the bundle ids it added.
    @discardableResult
    static func addApps(at urls: [URL]) -> [String] {
        let own = Bundle.main.bundleIdentifier
        return urls.compactMap { url in
            guard let bundle = Bundle(url: url)?.bundleIdentifier, bundle != own,
                  !NativeReview.shared.appList.canRemove(bundle) else { return nil }
            NativeReview.shared.addApp(bundle)
            return NativeReview.shared.appList.canRemove(bundle) ? bundle : nil
        }
    }
    @objc private func removeApp(_ sender: NSButton) {
        guard let bundle = sender.identifier?.rawValue else { return }
        NativeReview.shared.removeApp(bundle)
        select("apps")
    }
    @objc private func addWord() {
        let word = wordField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !word.isEmpty, !word.contains(where: \.isWhitespace) else { return }
        var words = dictionary; words.add(word); dictionary = words
        wordField.stringValue = ""
        select("dictionary")
        window.makeFirstResponder(wordField)
    }
    @objc private func removeWord(_ sender: NSButton) {
        guard let word = sender.identifier?.rawValue else { return }
        var words = dictionary; words.remove(word); dictionary = words
        select("dictionary")
    }
    @objc private func clearIgnored() {
        NativeReview.shared.clearIgnored()
        select("dictionary")
    }
    @objc private func testConnection() { run(arguments: ["service", "status"], listing: false) }
    @objc private func save() {
        let path = executable.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let value = model.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard path.hasPrefix("/"), FileManager.default.isExecutableFile(atPath: path) else { setFeedback("path"); return }
        let parts = value.split(separator: "/", maxSplits: 1, omittingEmptySubsequences: false)
        guard parts.count == 2, parts.allSatisfy({ !$0.isEmpty }), !value.contains(where: { $0.isWhitespace }) else { setFeedback("model"); return }
        UserDefaults.standard.set(path, forKey: "opencode.executable")
        UserDefaults.standard.set(value, forKey: "opencode.model")
        setFeedback("saved")
        if NativeReview.shared.isEnabled { NativeReview.shared.setEnabled(true) }
    }

    // MARK: - Engine feedback

    private func updateReview() {
        reviewSwitch?.state = NativeReview.shared.isEnabled ? .on : .off
    }

    private func configure(_ button: NSButton, _ title: String, _ action: Selector) {
        button.bezelStyle = .push
        button.controlSize = .regular
        button.title = title
        button.target = self
        button.action = action
    }

    private func setFeedback(_ state: String) {
        feedbackState = state
        if state != "missing" { suggestedModel = nil }
        refreshFeedback()
    }

    private func refreshFeedback() {
        switch feedbackState {
        case "loading": feedback.stringValue = L.t("Carregando modelos…", "Loading models…")
        case "testing": feedback.stringValue = L.t("Consultando serviço…", "Checking service…")
        case "loaded": feedback.stringValue = L.t("Pronto · \(modelCount) modelos disponíveis.", "Ready · \(modelCount) models available.")
        case "saved": feedback.stringValue = L.t("Ajustes salvos.", "Settings saved.")
        case "path": feedback.stringValue = L.t("Executável não encontrado. Verifique o caminho.", "Executable not found. Check the path.")
        case "model": feedback.stringValue = L.t("Use o formato provedor/modelo.", "Use provider/model format.")
        case "missing": feedback.stringValue = L.t("Este modelo não está na lista do OpenCode. A revisão por IA vai falhar até você escolher outro.",
                                                   "This model isn't in OpenCode's list. AI review will fail until you pick another.")
        case "empty": feedback.stringValue = L.t("Nenhum modelo listado. Informe o identificador.", "No models listed. Enter a model ID.")
        case "changed": feedback.stringValue = L.t("O caminho mudou. Atualize os modelos.", "The path changed. Refresh models.")
        case "failed": feedback.stringValue = L.t("Consulta falhou ou excedeu 15 segundos. Tente novamente.", "Request failed or exceeded 15 seconds. Try again.")
        case "service": feedback.stringValue = L.t("Serviço reportado pelo OpenCode. Modelo e credencial não testados.", "Service reported by OpenCode. Model and credential not tested.")
        default: feedback.stringValue = L.t("Escolha seu modelo de revisão.", "Choose your review model.")
        }
        feedback.textColor = feedbackState == "missing" ? ReviewStyle.improvement : .secondaryLabelColor
        if let suggestion = suggestedModel {
            let name = suggestion.split(separator: "/").last.map(String.init) ?? suggestion
            suggestButton.title = L.t("Usar \(name)", "Use \(name)")
            suggestButton.toolTip = suggestion
        }
        suggestButton.isHidden = suggestedModel == nil
    }

    private func run(arguments: [String], listing: Bool) {
        guard !busy else { return }
        let path = executable.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard path.hasPrefix("/"), FileManager.default.isExecutableFile(atPath: path) else { setFeedback("path"); return }
        busy = true
        loadButton.isEnabled = false; testButton.isEnabled = false
        setFeedback(listing ? "loading" : "testing")
        DispatchQueue.global(qos: .userInitiated).async {
            let process = Process(), pipe = Pipe()
            process.executableURL = URL(fileURLWithPath: path)
            process.arguments = arguments
            process.standardOutput = pipe; process.standardError = pipe
            var output = "", success = false
            do {
                try process.run()
                let timeout = DispatchWorkItem { if process.isRunning { process.terminate() } }
                DispatchQueue.global().asyncAfter(deadline: .now() + 15, execute: timeout)
                let data = pipe.fileHandleForReading.readDataToEndOfFile(); process.waitUntilExit(); timeout.cancel()
                success = process.terminationStatus == 0
                output = String(data: data, encoding: .utf8) ?? ""
            } catch { success = false }
            let text = output, ok = success
            DispatchQueue.main.async {
                self.busy = false
                self.loadButton.isEnabled = true; self.testButton.isEnabled = true
                guard self.executable.stringValue.trimmingCharacters(in: .whitespacesAndNewlines) == path else { self.setFeedback("changed"); return }
                guard ok else { self.setFeedback("failed"); return }
                if listing {
                    let values = ModelCatalog.parse(text)
                    guard !values.isEmpty else { self.setFeedback("empty"); return }
                    let selected = self.model.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
                    self.model.removeAllItems(); self.model.addItems(withObjectValues: values); self.model.stringValue = selected
                    self.lastLoadedPath = path; self.modelCount = values.count
                    if ModelCatalog.isMissing(selected, in: values) {
                        self.suggestedModel = ModelCatalog.closest(to: selected, in: values)
                        self.setFeedback("missing")
                    } else {
                        self.suggestedModel = nil
                        self.setFeedback("loaded")
                    }
                } else {
                    let endpoint = text.trimmingCharacters(in: .whitespacesAndNewlines)
                    self.setFeedback(endpoint.hasPrefix("http://") || endpoint.hasPrefix("https://") ? "service" : "failed")
                }
            }
        }
    }

    // MARK: - Public

    func show(page key: String) {
        select(key)
        show()
    }

    func show() {
        applyAppearance()
        PermissionMonitor.shared.refresh()
        select(page)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
        if !busy && lastLoadedPath != executable.stringValue { loadModels() }
    }

    // Test hook: press the control with this accessibility label on a page, the way VoiceOver would.
    func press(label target: String, on pageKey: String) -> Bool {
        select(pageKey)
        window.contentView?.layoutSubtreeIfNeeded()
        func find(_ view: NSView) -> NSView? {
            if view.isAccessibilityElement() || view is NSControl, view.accessibilityLabel() == target { return view }
            for child in view.subviews { if let hit = find(child) { return hit } }
            return nil
        }
        guard let root = window.contentView, let control = find(root) else { return false }
        if let control = control as? NSControl { control.performClick(nil); return true }
        return control.accessibilityPerformPress()
    }

    func loadModelsAndWait(timeout: TimeInterval = 20) {
        loadModels()
        let deadline = Date().addingTimeInterval(timeout)
        while busy && Date() < deadline { RunLoop.main.run(until: Date().addingTimeInterval(0.1)) }
    }

    func render(to path: String, page target: String = "overview", appearance: String? = nil) {
        if let appearance {
            let named = NSAppearance(named: appearance == "dark" ? .darkAqua : .aqua)
            NSApp.appearance = named; window.appearance = named
        }
        if !target.isEmpty { select(target) }
        window.setContentSize(NSSize(width: 720, height: 650))
        guard let content = window.contentView else { return }
        content.layoutSubtreeIfNeeded()
        guard let rep = content.bitmapImageRepForCachingDisplay(in: content.bounds) else { return }
        content.cacheDisplay(in: content.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }

    @objc private func localize() { build() }
    @objc private func accessChanged() {
        if page == "overview" || page == "permissions" { select(page) }
    }
    @objc private func reviewChanged() { updateReview() }
}

private final class ClosureSwitch: NSSwitch {
    var handler: ((Bool) -> Void)?
    override init(frame: NSRect) {
        super.init(frame: frame)
        target = self; action = #selector(changed)
    }
    required init?(coder: NSCoder) { nil }
    @objc private func changed() { handler?(state == .on) }
}
