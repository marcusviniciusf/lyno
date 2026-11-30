import AppKit
import EntrelinhaCore

final class SettingsController: NSObject {
    let window: NSWindow
    private var content: NSView?
    private var drawerHost: NSView?
    private var nodes: [String: NodeButton] = [:]
    private var footerChips: [String: NSButton] = [:]
    private var accessChip: NSButton?
    private var privacyChip: NSButton?
    private var reviewSwitch: Toggle?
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
    private var page = "apps"

    private static let apps: [(id: String, name: String, note: String, color: NSColor)] = [
        ("at.studio.AsideBrowser", "Aside", "Under validation", Brand.indigo),
        ("net.whatsapp.WhatsApp", "WhatsApp", "Under validation", Brand.green),
        ("me.paolino.fastsapp", "ZapFast", "Under validation", Brand.orange)
    ]

    override init() {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 720, height: 650),
                          styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                          backing: .buffered, defer: false)
        super.init()
        window.isReleasedWhenClosed = false
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isMovableByWindowBackground = true
        window.center()

        executable.stringValue = UserDefaults.standard.string(forKey: "opencode.executable") ?? OpenCodeLocator.defaultPath()
        executable.font = .monospacedSystemFont(ofSize: 11.5, weight: .regular)
        executable.isEditable = true
        executable.isSelectable = true
        executable.isBezeled = true
        executable.bezelStyle = .roundedBezel
        executable.drawsBackground = true
        executable.backgroundColor = .textBackgroundColor
        executable.textColor = .labelColor
        model.isEditable = true; model.completes = true; model.numberOfVisibleItems = 9
        model.stringValue = UserDefaults.standard.string(forKey: "opencode.model") ?? "opencode-go/glm-5.3-flash"
        model.font = .monospacedSystemFont(ofSize: 11.5, weight: .regular)
        feedback.font = .systemFont(ofSize: 11.5)
        feedback.textColor = .secondaryLabelColor

        NotificationCenter.default.addObserver(self, selector: #selector(localize), name: .interfaceLanguageChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(accessChanged), name: .accessibilityChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(reviewChanged), name: .reviewStateChanged, object: nil)
        build()
    }

    // MARK: - Construction

    private func build() {
        page = nodes.isEmpty ? "apps" : page
        window.title = L.t("Entrelinha — Configurações", "Entrelinha — Settings")
        let root = FlippedBackground()
        root.wantsLayer = true
        content = root
        window.contentView = root
        nodes.removeAll(); footerChips.removeAll()

        let header = buildHeader()
        let live = buildLivePreview()
        let pipeline = buildPipeline()
        let drawer = Card()
        drawer.radius = 14
        drawer.fill = .textBackgroundColor
        let host = Flipped()
        drawer.addSubview(host)
        host.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            host.leadingAnchor.constraint(equalTo: drawer.leadingAnchor, constant: 18),
            host.trailingAnchor.constraint(equalTo: drawer.trailingAnchor, constant: -18),
            host.topAnchor.constraint(equalTo: drawer.topAnchor, constant: 14),
            host.bottomAnchor.constraint(equalTo: drawer.bottomAnchor, constant: -14)
        ])
        drawerHost = host
        let footer = buildFooter()

        for view in [header, live, pipeline, drawer, footer] as [NSView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            root.addSubview(view)
        }
        NSLayoutConstraint.activate([
            header.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 86),
            header.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -18),
            header.topAnchor.constraint(equalTo: root.topAnchor, constant: 12),
            header.heightAnchor.constraint(equalToConstant: 30),

            live.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 18),
            live.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -18),
            live.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 10),
            live.heightAnchor.constraint(equalToConstant: 64),

            pipeline.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 18),
            pipeline.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -18),
            pipeline.topAnchor.constraint(equalTo: live.bottomAnchor, constant: 8),
            pipeline.heightAnchor.constraint(equalToConstant: 108),

            drawer.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 18),
            drawer.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -18),
            drawer.topAnchor.constraint(equalTo: pipeline.bottomAnchor, constant: 2),
            drawer.bottomAnchor.constraint(equalTo: footer.topAnchor, constant: -10),

            footer.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 18),
            footer.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -18),
            footer.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -12),
            footer.heightAnchor.constraint(equalToConstant: 26)
        ])
        updateChips()
        updateNodes()
        updateReview()
        select(page)
    }

    private func buildHeader() -> NSView {
        let row = NSStackView()
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 8

        let logo = LogoView()
        logo.translatesAutoresizingMaskIntoConstraints = false
        logo.widthAnchor.constraint(equalToConstant: 24).isActive = true
        logo.heightAnchor.constraint(equalToConstant: 24).isActive = true
        let name = NSTextField(labelWithString: "Entrelinha")
        name.font = .systemFont(ofSize: 13, weight: .semibold)
        row.addArrangedSubview(logo)
        row.addArrangedSubview(name)

        let access = chip("", icon: .a11y, tone: .neutral)
        access.target = self; access.action = #selector(openPermissionsPage)
        accessChip = access
        let privacy = chip("", icon: .lock, tone: .neutral)
        privacy.target = self; privacy.action = #selector(openPrivacyPage)
        privacyChip = privacy
        row.addArrangedSubview(access)
        row.addArrangedSubview(privacy)
        row.setCustomSpacing(14, after: name)

        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        row.addArrangedSubview(spacer)

        let label = NSTextField(labelWithString: L.t("Revisar ao digitar", "Check while typing"))
        label.font = .systemFont(ofSize: 11.5)
        label.textColor = .secondaryLabelColor
        row.addArrangedSubview(label)

        let toggle = Toggle(on: NativeReview.shared.isEnabled)
        toggle.onToggle = { [weak self] value in
            NativeReview.shared.setEnabled(value)
            self?.updateReview()
        }
        toggle.setAccessibilityLabel(L.t("Revisar ao digitar", "Check while typing"))
        reviewSwitch = toggle
        row.addArrangedSubview(toggle)
        return row
    }

    private func buildLivePreview() -> NSView {
        let card = Card()
        card.radius = 14
        card.fill = .windowBackgroundColor
        let caption = NSTextField(labelWithString: L.t("PRÉVIA", "PREVIEW"))
        caption.font = .systemFont(ofSize: 9.5, weight: .semibold)
        caption.textColor = .tertiaryLabelColor
        let text = NSTextField(wrappingLabelWithString: "")
        text.attributedStringValue = sample()
        text.isEditable = false
        text.isSelectable = false
        text.translatesAutoresizingMaskIntoConstraints = false
        caption.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(caption)
        card.addSubview(text)
        NSLayoutConstraint.activate([
            caption.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            caption.topAnchor.constraint(equalTo: card.topAnchor, constant: 10),
            text.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            text.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            text.topAnchor.constraint(equalTo: caption.bottomAnchor, constant: 3)
        ])
        return card
    }

    private func sample() -> NSAttributedString {
        let value = NSMutableAttributedString()
        let base: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 14),
            .foregroundColor: NSColor.labelColor
        ]
        func plain(_ text: String) { value.append(NSAttributedString(string: text, attributes: base)) }
        func marked(_ text: String, _ color: NSColor) {
            var attributes = base
            attributes[.underlineStyle] = NSUnderlineStyle.single.rawValue | NSUnderlineStyle.thick.rawValue
            attributes[.underlineColor] = color
            value.append(NSAttributedString(string: text, attributes: attributes))
        }
        plain("I "); marked("has", Brand.orange); plain(" finished "); marked("teh", Brand.red)
        plain(" first version and we can "); marked("discuss about", Brand.blue)
        plain(" it. A gente "); marked("terminamos", Brand.orange); plain(" amanhã.")
        return value
    }

    private func buildPipeline() -> NSView {
        let definitions: [(String, String, String, Icon, [NSColor])] = [
            ("apps", L.t("ONDE", "WHERE"), L.t("Apps e sites", "Apps & sites"), .apps, [Brand.blue, Brand.sky]),
            ("engine", "AI", L.t("Motor", "Engine"), .ai, [Brand.indigo, Brand.purple]),
            ("privacy", L.t("PRIVACIDADE", "PRIVACY"), L.t("Destino do texto", "Where text goes"), .shield, [Brand.green, NSColor(srgbRed: 0.2, green: 0.72, blue: 0.6, alpha: 1)]),
            ("appearance", L.t("VISUAL", "LOOK"), L.t("Aparência", "Appearance"), .look, [Brand.pink, Brand.purple])
        ]
        let list = definitions.map { definition -> NodeButton in
            let node = NodeButton(page: definition.0, em: definition.1, title: definition.2, detail: "", icon: definition.3, colors: definition.4)
            node.onClick = { [weak self] in self?.select(definition.0) }
            nodes[definition.0] = node
            return node
        }
        return Pipeline(nodes: list)
    }

    private func buildFooter() -> NSView {
        let row = NSStackView()
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 8
        for (key, title, icon) in [("general", L.t("Geral", "General"), Icon.sliders),
                                   ("permissions", L.t("Permissões", "Permissions"), Icon.a11y)] {
            let button = chip(title, icon: icon, tone: .neutral)
            button.target = self; button.action = #selector(footerClicked(_:))
            button.identifier = NSUserInterfaceItemIdentifier(key)
            footerChips[key] = button
            row.addArrangedSubview(button)
        }
        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        row.addArrangedSubview(spacer)
        let version = NSTextField(labelWithString: "v0.1.0 · MIT")
        version.font = .systemFont(ofSize: 11)
        version.textColor = .tertiaryLabelColor
        row.addArrangedSubview(version)
        return row
    }

    // MARK: - Components

    private enum Tone { case neutral, ok, warn, dark }

    private func chip(_ title: String, icon: Icon, tone: Tone) -> NSButton {
        let button = NSButton(title: title, target: nil, action: nil)
        button.isBordered = false
        button.bezelStyle = .inline
        button.font = .systemFont(ofSize: 11.5, weight: .medium)
        button.image = icon.image(size: 13, color: .labelColor)
        button.imagePosition = .imageLeading
        button.imageHugsTitle = true
        button.wantsLayer = true
        button.layer?.cornerRadius = 11
        button.heightAnchor.constraint(equalToConstant: 22).isActive = true
        apply(tone, to: button)
        return button
    }

    private func apply(_ tone: Tone, to button: NSButton) {
        switch tone {
        case .neutral:
            button.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.06).cgColor
            button.contentTintColor = .labelColor
        case .ok:
            button.layer?.backgroundColor = Brand.green.withAlphaComponent(0.15).cgColor
            button.contentTintColor = Brand.green.blended(withFraction: 0.35, of: .labelColor) ?? Brand.green
        case .warn:
            button.layer?.backgroundColor = Brand.orange.withAlphaComponent(0.16).cgColor
            button.contentTintColor = Brand.orange.blended(withFraction: 0.4, of: .labelColor) ?? Brand.orange
        case .dark:
            button.layer?.backgroundColor = NSColor.labelColor.cgColor
            button.contentTintColor = .windowBackgroundColor
        }
    }

    private func tag(_ text: String, _ color: NSColor) -> NSView {
        let label = NSTextField(labelWithString: text)
        label.font = .systemFont(ofSize: 10.5, weight: .semibold)
        label.textColor = color
        let box = Card()
        box.radius = 8
        box.fill = color.withAlphaComponent(0.15)
        box.ring = nil
        box.addSubview(label)
        label.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 8),
            label.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -8),
            label.topAnchor.constraint(equalTo: box.topAnchor, constant: 2),
            label.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -2)
        ])
        box.setContentHuggingPriority(.required, for: .horizontal)
        return box
    }

    private func label(_ text: String, size: CGFloat = 13, weight: NSFont.Weight = .regular, color: NSColor = .labelColor) -> NSTextField {
        let field = NSTextField(wrappingLabelWithString: text)
        field.font = .systemFont(ofSize: size, weight: weight)
        field.textColor = color
        field.isSelectable = false
        return field
    }

    private func padded(_ view: NSView, inset: CGFloat = 14, vertical: CGFloat = 10) -> NSView {
        let holder = Flipped()
        view.translatesAutoresizingMaskIntoConstraints = false
        holder.addSubview(view)
        NSLayoutConstraint.activate([
            view.leadingAnchor.constraint(equalTo: holder.leadingAnchor, constant: inset),
            view.trailingAnchor.constraint(equalTo: holder.trailingAnchor, constant: -inset),
            view.topAnchor.constraint(equalTo: holder.topAnchor, constant: vertical),
            view.bottomAnchor.constraint(equalTo: holder.bottomAnchor, constant: -vertical)
        ])
        return holder
    }

    private func group(_ rows: [NSView]) -> NSView {
        let card = Card()
        card.radius = 12
        card.fill = .windowBackgroundColor
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .width
        stack.spacing = 0
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor),
            stack.topAnchor.constraint(equalTo: card.topAnchor),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor)
        ])
        for (index, row) in rows.enumerated() {
            if index > 0 {
                let separator = NSBox()
                separator.boxType = .separator
                separator.translatesAutoresizingMaskIntoConstraints = false
                let holder = Flipped()
                holder.addSubview(separator)
                NSLayoutConstraint.activate([
                    separator.leadingAnchor.constraint(equalTo: holder.leadingAnchor, constant: 14),
                    separator.trailingAnchor.constraint(equalTo: holder.trailingAnchor, constant: -14),
                    separator.centerYAnchor.constraint(equalTo: holder.centerYAnchor),
                    holder.heightAnchor.constraint(equalToConstant: 1)
                ])
                stack.addArrangedSubview(holder)
            }
            stack.addArrangedSubview(row)
        }
        return card
    }

    private func row(_ title: String, _ subtitle: String? = nil, accessory: NSView? = nil) -> NSView {
        let container = Flipped()
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 1
        let primary = label(title, size: 12.5, weight: .medium)
        stack.addArrangedSubview(primary)
        if let subtitle {
            stack.addArrangedSubview(label(subtitle, size: 11, color: .secondaryLabelColor))
        }
        for view in stack.arrangedSubviews { view.translatesAutoresizingMaskIntoConstraints = false }
        let line = NSStackView()
        line.orientation = .horizontal
        line.alignment = .centerY
        line.spacing = 10
        line.distribution = .fill
        line.translatesAutoresizingMaskIntoConstraints = false
        line.addArrangedSubview(stack)
        if let accessory {
            let spacer = NSView()
            spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
            line.addArrangedSubview(spacer)
            line.addArrangedSubview(accessory)
        }
        container.addSubview(line)
        NSLayoutConstraint.activate([
            line.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 14),
            line.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -14),
            line.topAnchor.constraint(equalTo: container.topAnchor, constant: 9),
            line.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -9)
        ])
        return container
    }

    @discardableResult
    private func switchControl(_ on: Bool, changed: @escaping (Bool) -> Void) -> Toggle {
        let toggle = Toggle(on: on)
        toggle.onToggle = changed
        return toggle
    }

    // MARK: - Pages

    private func select(_ key: String, animated: Bool = true) {
        page = key
        for (name, node) in nodes { node.selected = name == key }
        for (name, chip) in footerChips { apply(name == key ? .dark : .neutral, to: chip) }
        guard let host = drawerHost else { return }
        guard animated else { swapPage(in: host); return }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.12
            host.animator().alphaValue = 0
        } completionHandler: { [weak self] in
            guard let self else { return }
            self.swapPage(in: host)
            host.alphaValue = 1
        }
    }

    private func swapPage(in host: NSView) {
        host.subviews.forEach { $0.removeFromSuperview() }
        let view: NSView
        switch page {
        case "engine": view = enginePage()
        case "privacy": view = privacyPage()
        case "appearance": view = appearancePage()
        case "general": view = generalPage()
        case "permissions": view = permissionsPage()
        default: view = appsPage()
        }
        view.translatesAutoresizingMaskIntoConstraints = false
        host.addSubview(view)
        NSLayoutConstraint.activate([
            view.leadingAnchor.constraint(equalTo: host.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: host.trailingAnchor),
            view.topAnchor.constraint(equalTo: host.topAnchor)
        ])
    }

    private func pageStack() -> (NSStackView, NSView) {
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        return (stack, stack)
    }

    private func add(_ view: NSView, to stack: NSStackView) {
        stack.addArrangedSubview(view)
        view.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
    }

    private func heading(_ title: String, _ subtitle: String) -> [NSView] {
        [label(title, size: 17, weight: .semibold), label(subtitle, size: 12, color: .secondaryLabelColor)]
    }

    private func appsPage() -> NSView {
        let (stack, view) = pageStack()
        for item in heading(L.t("Apps e sites", "Apps & sites"), L.t("O Entrelinha só lê campos destes apps.", "Entrelinha only reads fields in these apps.")) {
            stack.addArrangedSubview(item)
        }
        let rows = Self.apps.map { app -> NSView in
            let avatar = Avatar(String(app.name.prefix(1)), app.color)
            avatar.translatesAutoresizingMaskIntoConstraints = false
            avatar.widthAnchor.constraint(equalToConstant: 26).isActive = true
            avatar.heightAnchor.constraint(equalToConstant: 26).isActive = true
            let toggle = switchControl(NativeReview.shared.isAppEnabled(app.id)) { [weak self] value in
                NativeReview.shared.setAppEnabled(app.id, value)
                self?.updateNodes()
            }
            let name = label(app.name, size: 12.5, weight: .medium)
            let status = label(app.note, size: 10.5, color: .tertiaryLabelColor)
            let text = NSStackView(views: [name, status])
            text.orientation = .vertical
            text.alignment = .leading
            text.spacing = 0
            let line = NSStackView(views: [avatar, text])
            line.orientation = .horizontal
            line.alignment = .centerY
            line.spacing = 10
            line.distribution = .fill
            let spacer = NSView()
            spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
            line.addArrangedSubview(spacer)
            line.addArrangedSubview(toggle)
            let container = Flipped()
            container.addSubview(line)
            line.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                line.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 14),
                line.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -14),
                line.topAnchor.constraint(equalTo: container.topAnchor, constant: 8),
                line.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -8)
            ])
            return container
        }
        add(group(rows), to: stack)
        let note = label(L.t("Só estes apps são lidos. Campos de senha e conteúdo protegido são sempre ignorados.",
                             "Only these apps are read. Password fields and protected content are always skipped."),
                         size: 11, color: .secondaryLabelColor)
        add(note, to: stack)
        return view
    }

    private func enginePage() -> NSView {
        let (stack, view) = pageStack()
        for item in heading(L.t("Motor", "Engine"), L.t("Ortografia e regras rodam neste Mac. A revisão por IA usa o motor abaixo.",
                                                    "Spelling and rules run on this Mac. AI review uses the engine below.")) {
            stack.addArrangedSubview(item)
        }
        let tile = IconTile(.term, colors: [NSColor(srgbRed: 0.23, green: 0.23, blue: 0.24, alpha: 1), NSColor(srgbRed: 0.36, green: 0.36, blue: 0.38, alpha: 1)])
        tile.translatesAutoresizingMaskIntoConstraints = false
        tile.widthAnchor.constraint(equalToConstant: 32).isActive = true
        tile.heightAnchor.constraint(equalToConstant: 32).isActive = true
        let name = label("OpenCode", size: 12.5, weight: .medium)
        let detail = label(L.t("Usa o modelo selecionado no OpenCode.", "Uses the model selected in OpenCode."), size: 11, color: .secondaryLabelColor)
        let text = NSStackView(views: [name, detail]); text.orientation = .vertical; text.alignment = .leading; text.spacing = 1
        let radio = Radio(); radio.on = true
        radio.translatesAutoresizingMaskIntoConstraints = false
        radio.widthAnchor.constraint(equalToConstant: 16).isActive = true
        radio.heightAnchor.constraint(equalToConstant: 16).isActive = true
        let engineRow = NSStackView(views: [tile, text, tag(L.t("Padrão", "Default"), Brand.indigo), radio])
        engineRow.orientation = .horizontal; engineRow.alignment = .centerY; engineRow.spacing = 10
        engineRow.distribution = .fill
        let engineSpacer = NSView(); engineSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        engineRow.insertArrangedSubview(engineSpacer, at: 2)
        let planned = NSStackView(views: [
            label(L.t("Apple Intelligence · Ollama · Provedor na nuvem", "Apple Intelligence · Ollama · Cloud provider"), size: 12),
            tag(L.t("Planejado", "Planned"), .tertiaryLabelColor)
        ])
        planned.orientation = .horizontal; planned.alignment = .centerY; planned.spacing = 10
        planned.distribution = .fill
        let plannedSpacer = NSView(); plannedSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        planned.insertArrangedSubview(plannedSpacer, at: 1)
        add(group([padded(engineRow), padded(planned)]), to: stack)

        let form = Card()
        form.radius = 12
        form.fill = .windowBackgroundColor
        let formStack = NSStackView()
        formStack.orientation = .vertical
        formStack.alignment = .leading
        formStack.spacing = 8
        formStack.translatesAutoresizingMaskIntoConstraints = false
        form.addSubview(formStack)
        NSLayoutConstraint.activate([
            formStack.leadingAnchor.constraint(equalTo: form.leadingAnchor, constant: 14),
            formStack.trailingAnchor.constraint(equalTo: form.trailingAnchor, constant: -14),
            formStack.topAnchor.constraint(equalTo: form.topAnchor, constant: 10),
            formStack.bottomAnchor.constraint(equalTo: form.bottomAnchor, constant: -10)
        ])
        let caption = label(L.t("Executável OpenCode", "OpenCode executable"), size: 11, weight: .medium, color: .secondaryLabelColor)
        executable.widthAnchor.constraint(equalToConstant: 420).isActive = true
        configure(loadButton, L.t("Modelos", "Refresh models"), #selector(loadModels))
        configure(testButton, L.t("Verificar serviço", "Check service"), #selector(testConnection))
        let actions = NSStackView(views: [loadButton, testButton]); actions.orientation = .horizontal; actions.spacing = 8
        let modelLabel = label(L.t("Modelo de revisão", "Review model"), size: 11, weight: .medium, color: .secondaryLabelColor)
        model.widthAnchor.constraint(equalToConstant: 420).isActive = true
        formStack.addArrangedSubview(caption)
        formStack.addArrangedSubview(executable)
        formStack.addArrangedSubview(modelLabel)
        formStack.addArrangedSubview(model)
        formStack.addArrangedSubview(actions)
        configure(suggestButton, "", #selector(useSuggestedModel))
        suggestButton.isHidden = suggestedModel == nil
        formStack.addArrangedSubview(feedback)
        formStack.addArrangedSubview(suggestButton)
        add(form, to: stack)

        let footer = NSStackView()
        footer.orientation = .horizontal
        footer.alignment = .centerY
        footer.spacing = 10
        footer.distribution = .fill
        let note = label(L.t("Credenciais ficam no OpenCode. O Entrelinha nunca troca de motor sozinho.",
                             "Credentials stay in OpenCode. Entrelinha never switches engines on its own."),
                         size: 11, color: .secondaryLabelColor)
        configure(saveButton, L.t("Salvar", "Save"), #selector(save))
        saveButton.keyEquivalent = "s"; saveButton.keyEquivalentModifierMask = .command
        footer.addArrangedSubview(note)
        let spacer = NSView(); spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        footer.addArrangedSubview(spacer)
        footer.addArrangedSubview(saveButton)
        add(footer, to: stack)
        refreshFeedback()
        return view
    }

    private func privacyPage() -> NSView {
        let (stack, view) = pageStack()
        for item in heading(L.t("Privacidade", "Privacy"), L.t("Para onde o texto vai agora.", "Where your text goes right now.")) {
            stack.addArrangedSubview(item)
        }
        let flow = NSStackView(views: [
            tag(L.t("Campo focado", "Focused field"), Brand.blue),
            label("→", size: 12, color: .tertiaryLabelColor),
            tag("Entrelinha", Brand.indigo),
            label("→", size: 12, color: .tertiaryLabelColor),
            tag("OpenCode", Brand.orange)
        ])
        flow.orientation = .horizontal; flow.alignment = .centerY; flow.spacing = 8
        flow.distribution = .fill
        let flowSpacer = NSView(); flowSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        flow.addArrangedSubview(flowSpacer)
        add(flow, to: stack)
        add(group([row(L.t("Revisão por IA", "AI review"), L.t("O modelo escolhido no OpenCode recebe o texto. Pode ser remoto.",
                                                               "The model chosen in OpenCode receives the text. It may be remote."),
                       accessory: tag(L.t("Depende do modelo", "Depends on model"), Brand.orange))]), to: stack)
        add(group([
            row(L.t("Ignorar senhas e campos protegidos", "Skip password and protected fields"),
                L.t("Sempre ativo; não pode ser desligado.", "Always on; can't be disabled."),
                accessory: tag(L.t("Ativo", "On"), Brand.green)),
            row(L.t("Máximo por revisão", "Max text per review"), nil, accessory: tag(L.t("4.000 caracteres", "4,000 characters"), .secondaryLabelColor)),
            row(L.t("Histórico de revisão", "Review history"), nil, accessory: tag(L.t("Não armazenado", "Not stored"), Brand.green)),
            row(L.t("Diagnóstico", "Diagnostics"), nil, accessory: tag(L.t("Só contagens", "Counts only"), Brand.green))
        ]), to: stack)
        let note = label(L.t("O Entrelinha nunca envia texto para um motor remoto sem você escolher.",
                             "Entrelinha never sends text to a remote engine unless you choose it."),
                         size: 11, color: .secondaryLabelColor)
        add(note, to: stack)
        return view
    }

    private func appearancePage() -> NSView {
        let (stack, view) = pageStack()
        for item in heading(L.t("Aparência", "Appearance"), L.t("Vale para esta janela e para o cartão de sugestões.",
                                                                "Applies to this window and to the suggestion card.")) {
            stack.addArrangedSubview(item)
        }
        let segmented = Segments(titles: [L.t("Sistema", "System"), L.t("Claro", "Light"), L.t("Escuro", "Dark")],
                                 selected: ["system", "light", "dark"].firstIndex(of: appearanceValue) ?? 0)
        segmented.onChange = { [weak self] index in
            guard let self else { return }
            UserDefaults.standard.set(["system", "light", "dark"][index], forKey: "ui.appearance")
            self.applyAppearance()
            self.updateNodes()
        }
        add(group([row(L.t("Tema", "Theme"), nil, accessory: segmented)]), to: stack)
        add(label(L.t("As cores dos sublinhados são semânticas: vermelho para correção, laranja para melhoria.",
                      "Underline colors are semantic: red for corrections, orange for improvements."), size: 11, color: .secondaryLabelColor),
            to: stack)
        return view
    }

    private func generalPage() -> NSView {
        let (stack, view) = pageStack()
        for item in heading(L.t("Geral", "General"), L.t("Como o Entrelinha se comporta.", "How Entrelinha behaves.")) {
            stack.addArrangedSubview(item)
        }
        language.target = self; language.action = #selector(changeLanguage)
        language.removeAllItems()
        for (value, title) in [("system", L.t("Seguir o sistema", "Follow system")), ("pt", "Português"), ("en", "English")] {
            language.addItem(withTitle: title); language.lastItem?.representedObject = value
            if value == L.selection { language.select(language.lastItem) }
        }
        language.controlSize = .small
        let languageRow = row(L.t("Idioma da interface", "Interface language"), nil, accessory: language)
        let review = switchControl(NativeReview.shared.isEnabled) { [weak self] value in
            NativeReview.shared.setEnabled(value)
            self?.updateReview()
        }
        let reviewRow = row(L.t("Revisar ao digitar", "Check while typing"),
                            L.t("Analisa após uma pausa. Nada muda sem seu clique.", "Reviews after a pause. Nothing changes without your click."),
                            accessory: review)
        add(group([languageRow, reviewRow]), to: stack)
        add(label(L.t("O idioma da revisão acompanha o idioma da interface. A detecção por parágrafo chega com o RuleEngine.",
                      "Review language follows the interface language. Per-paragraph detection arrives with the RuleEngine."),
                  size: 11, color: .secondaryLabelColor), to: stack)
        return view
    }

    private func permissionsPage() -> NSView {
        let (stack, view) = pageStack()
        for item in heading(L.t("Permissões", "Permissions"), L.t("O macOS controla. O Entrelinha não pode mudar por você.",
                                                                    "macOS controls these. Entrelinha can't change them for you.")) {
            stack.addArrangedSubview(item)
        }
        let trusted = PermissionMonitor.shared.trusted
        let check = NSButton()
        configure(check, L.t("Verificar novamente", "Check again"), #selector(recheckPermission))
        let open = NSButton()
        configure(open, L.t("Abrir Ajustes do Sistema…", "Open System Settings…"), #selector(openPermissions))
        let actions = NSStackView(views: [check, open]); actions.orientation = .horizontal; actions.spacing = 8
        add(group([
            row("Accessibility",
                L.t("Ler o campo focado, desenhar sublinhados e aplicar mudanças.", "Read the focused field, draw underlines, and apply changes."),
                accessory: tag(trusted ? L.t("Concedida", "Granted") : L.t("Pendente", "Pending"), trusted ? Brand.green : Brand.orange))
        ]), to: stack)
        add(actions, to: stack)
        let path = NSTextField(labelWithString: Bundle.main.bundlePath)
        path.font = .monospacedSystemFont(ofSize: 10.5, weight: .regular)
        path.textColor = .secondaryLabelColor
        path.lineBreakMode = .byTruncatingMiddle
        add(path, to: stack)
        return view
    }

    // MARK: - Actions

    @objc private func openPermissionsPage() { select("permissions") }
    @objc private func openPrivacyPage() { select("privacy") }
    @objc private func footerClicked(_ sender: NSButton) {
        if let id = sender.identifier?.rawValue { select(id) }
    }
    @objc private func changeLanguage() {
        if let value = language.selectedItem?.representedObject as? String { L.set(value) }
    }
    @objc private func openPermissions() { PermissionMonitor.shared.openSettings() }
    @objc private func recheckPermission() {
        PermissionMonitor.shared.refresh()
        updateChips()
        select("permissions")
    }
    @objc private func loadModels() { run(arguments: ["models"], listing: true) }
    @objc private func useSuggestedModel() {
        guard let suggestion = suggestedModel else { return }
        model.stringValue = suggestion
        save()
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
        updateNodes()
    }

    // MARK: - State

    private var appearanceValue: String { UserDefaults.standard.string(forKey: "ui.appearance") ?? "system" }

    private func applyAppearance() {
        switch appearanceValue {
        case "light": NSApp.appearance = NSAppearance(named: .aqua)
        case "dark": NSApp.appearance = NSAppearance(named: .darkAqua)
        default: NSApp.appearance = nil
        }
    }

    private func updateChips() {
        let trusted = PermissionMonitor.shared.trusted
        if let chip = accessChip {
            chip.title = trusted ? L.t("Acessibilidade ativa", "Accessibility on") : L.t("Acessibilidade pendente", "Accessibility pending")
            chip.image = Icon.a11y.image(size: 13, color: trusted ? Brand.green : Brand.orange)
            apply(trusted ? .ok : .warn, to: chip)
        }
        if let chip = privacyChip {
            chip.title = L.t("Via OpenCode", "Via OpenCode")
            chip.image = Icon.lock.image(size: 13, color: Brand.orange)
            apply(.warn, to: chip)
        }
    }

    private func updateNodes() {
        nodes["apps"]?.detail.stringValue = L.t("\(Self.apps.filter { NativeReview.shared.isAppEnabled($0.id) }.count) de \(Self.apps.count) ativos",
                                                "\(Self.apps.filter { NativeReview.shared.isAppEnabled($0.id) }.count) of \(Self.apps.count) on")
        let selectedModel = UserDefaults.standard.string(forKey: "opencode.model") ?? model.stringValue
        nodes["engine"]?.detail.stringValue = selectedModel.split(separator: "/").last.map(String.init) ?? "OpenCode"
        nodes["privacy"]?.detail.stringValue = L.t("Depende do modelo", "Depends on model")
        nodes["appearance"]?.detail.stringValue = appearanceValue == "light" ? L.t("Claro", "Light")
            : appearanceValue == "dark" ? L.t("Escuro", "Dark") : L.t("Sistema", "System")
    }

    private func updateReview() {
        reviewSwitch?.setOn(NativeReview.shared.isEnabled, notify: false)
        updateNodes()
    }

    private func configure(_ button: NSButton, _ title: String, _ action: Selector) {
        button.bezelStyle = .rounded
        button.controlSize = .small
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
        case "loaded": feedback.stringValue = L.t("\(modelCount) modelos disponíveis.", "\(modelCount) models available.")
        case "saved": feedback.stringValue = L.t("Configurações salvas.", "Settings saved.")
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
        feedback.textColor = feedbackState == "missing" ? Brand.orange : .secondaryLabelColor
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

    func show() {
        applyAppearance()
        PermissionMonitor.shared.refresh()
        updateChips()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
        if !busy && lastLoadedPath != executable.stringValue { loadModels() }
    }

    func loadModelsAndWait(timeout: TimeInterval = 20) {
        loadModels()
        let deadline = Date().addingTimeInterval(timeout)
        while busy && Date() < deadline { RunLoop.main.run(until: Date().addingTimeInterval(0.1)) }
    }

    func render(to path: String, page target: String = "apps", appearance: String? = nil) {
        if let appearance { window.appearance = NSAppearance(named: appearance == "dark" ? .darkAqua : .aqua) }
        if !target.isEmpty { select(target, animated: false) }
        drawerHost?.alphaValue = 1
        window.setContentSize(NSSize(width: 720, height: 650))
        guard let content = window.contentView else { return }
        content.layoutSubtreeIfNeeded()
        guard let rep = content.bitmapImageRepForCachingDisplay(in: content.bounds) else { return }
        content.cacheDisplay(in: content.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }

    @objc private func localize() { build() }
    @objc private func accessChanged() {
        updateChips()
        if page == "permissions" { select("permissions") }
    }
    @objc private func reviewChanged() { updateReview() }
}
