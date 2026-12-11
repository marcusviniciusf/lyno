import AppKit
import EntrelinhaCore

// First-run window: Accessibility, apps and engine in three steps.
final class OnboardingController: NSObject {
    static let shared = OnboardingController()
    private let window: NSWindow
    private var step = 0

    override init() {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 540, height: 500),
                          styleMask: [.titled, .closable], backing: .buffered, defer: false)
        super.init()
        window.isReleasedWhenClosed = false
        window.title = L.t("Bem-vindo ao Entrelinha", "Welcome to Entrelinha")
        window.center()
        window.contentView = FilledView(fill: SettingsStyle.canvas)
        NotificationCenter.default.addObserver(self, selector: #selector(accessChanged), name: .accessibilityChanged, object: nil)
    }

    func show() {
        step = 0
        render()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    private func render() {
        guard let content = window.contentView else { return }
        content.subviews.forEach { $0.removeFromSuperview() }
        let root = NSStackView()
        root.orientation = .vertical
        root.alignment = .leading
        root.spacing = 14
        root.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(root)
        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 28),
            root.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -28),
            root.topAnchor.constraint(equalTo: content.topAnchor, constant: 24),
            root.bottomAnchor.constraint(lessThanOrEqualTo: content.bottomAnchor, constant: -24)
        ])

        let progress = NSTextField(labelWithString: L.t("Passo \(step + 1) de 3", "Step \(step + 1) of 3"))
        progress.font = .systemFont(ofSize: 11, weight: .semibold)
        progress.textColor = .secondaryLabelColor
        let title = NSTextField(labelWithString: titles[step].0)
        title.font = .systemFont(ofSize: 26, weight: .semibold)
        let subtitle = NSTextField(wrappingLabelWithString: titles[step].1)
        subtitle.font = .systemFont(ofSize: 13)
        subtitle.textColor = .secondaryLabelColor
        subtitle.preferredMaxLayoutWidth = 484
        for view in [progress, title, subtitle] { root.addArrangedSubview(view); view.widthAnchor.constraint(lessThanOrEqualToConstant: 484).isActive = true }

        let body = stepBody()
        root.addArrangedSubview(body)
        body.widthAnchor.constraint(equalToConstant: 484).isActive = true

        let footer = NSStackView()
        footer.orientation = .horizontal; footer.alignment = .centerY; footer.spacing = 8
        if step > 0 {
            let back = NSButton(title: L.t("Voltar", "Back"), target: self, action: #selector(backStep))
            back.bezelStyle = .rounded
            footer.addArrangedSubview(back)
        }
        let spacer = NSView(); spacer.setContentHuggingPriority(.init(1), for: .horizontal)
        footer.addArrangedSubview(spacer)
        let primary = NSButton(title: step == 2 ? L.t("Concluir", "Finish") : L.t("Continuar", "Continue"),
                               target: self, action: #selector(nextStep))
        primary.bezelStyle = .rounded
        primary.keyEquivalent = "\r"
        primary.bezelColor = .controlAccentColor
        footer.addArrangedSubview(primary)
        root.addArrangedSubview(footer)
        footer.widthAnchor.constraint(equalToConstant: 484).isActive = true
    }

    private var titles: [(String, String)] {
        [
            (L.t("Permita o acesso", "Allow access"),
             L.t("O Entrelinha lê o campo onde você digita para revisar o texto. Campos de senha nunca são lidos.",
                "Entrelinha reads the field you are typing in to review the text. Password fields are never read.")),
            (L.t("Escolha seus apps", "Choose your apps"),
             L.t("Só estes apps são lidos. Você pode mudar isso depois em Ajustes.", "Only these apps are read. You can change this later in Settings.")),
            (L.t("Escolha o motor", "Choose the engine"),
             L.t("A ortografia e as regras sempre rodam neste Mac. A IA é opcional.",
                "Spelling and rules always run on this Mac. AI is optional."))
        ]
    }

    private func stepBody() -> NSView {
        switch step {
        case 0: return accessibilityStep()
        case 1: return appsStep()
        default: return engineStep()
        }
    }

    private func accessibilityStep() -> NSView {
        let trusted = PermissionMonitor.shared.trusted
        let status = NSTextField(labelWithString: trusted
            ? L.t("Acessibilidade ligada", "Accessibility on")
            : L.t("Acessibilidade desligada", "Accessibility off"))
        status.font = .systemFont(ofSize: 14, weight: .semibold)
        status.textColor = trusted ? ReviewStyle.success : ReviewStyle.improvement
        let open = NSButton(title: L.t("Abrir Ajustes do Sistema…", "Open System Settings…"),
                            target: self, action: #selector(openPermissions))
        open.bezelStyle = .rounded
        let stack = NSStackView(views: [status, open])
        stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 10
        return stack
    }

    private func appsStep() -> NSView {
        let list = NativeReview.shared.appList
        let installed = list.visible { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) != nil }
        let stack = NSStackView()
        stack.orientation = .vertical; stack.alignment = .width; stack.spacing = 0
        for id in installed.prefix(7) {
            let name = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)?.deletingPathExtension().lastPathComponent ?? id
            let checkbox = NSButton(checkboxWithTitle: name, target: self, action: #selector(toggleApp(_:)))
            checkbox.state = list.allows(id) ? .on : .off
            checkbox.identifier = NSUserInterfaceItemIdentifier(id)
            checkbox.font = .systemFont(ofSize: 13)
            let holder = Flipped()
            checkbox.translatesAutoresizingMaskIntoConstraints = false
            holder.addSubview(checkbox)
            NSLayoutConstraint.activate([
                checkbox.leadingAnchor.constraint(equalTo: holder.leadingAnchor, constant: 14),
                checkbox.trailingAnchor.constraint(equalTo: holder.trailingAnchor, constant: -14),
                checkbox.topAnchor.constraint(equalTo: holder.topAnchor, constant: 9),
                checkbox.bottomAnchor.constraint(equalTo: holder.bottomAnchor, constant: -9)
            ])
            stack.addArrangedSubview(holder)
        }
        let card = FilledView(fill: SettingsStyle.group, edge: SettingsStyle.edge, radius: 10)
        card.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor),
            stack.topAnchor.constraint(equalTo: card.topAnchor),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor)
        ])
        return card
    }

    private func engineStep() -> NSView {
        // Preselect only; nothing is saved until the user finishes (or picks an option).
        let current = EngineKind(rawValue: EngineSelection.saved ?? "") ?? (AppleIntelligenceReview.isAvailable ? .apple : NativeReview.resolvedEngine)
        let stack = NSStackView()
        stack.orientation = .vertical; stack.alignment = .width; stack.spacing = 0
        let options: [(EngineKind, String)] = [
            (.apple, "Apple Intelligence"),
            (.opencode, "OpenCode"),
            (.openai, L.t("API compatível com OpenAI", "OpenAI-compatible API")),
            (.none, L.t("Somente local", "Local only"))
        ]
        for (kind, title) in options {
            let enabled = kind != .apple || AppleIntelligenceReview.isAvailable
            let radio = NSButton(radioButtonWithTitle: title, target: self, action: #selector(chooseEngine(_:)))
            radio.tag = EngineKind.allCases.firstIndex(of: kind) ?? 0
            radio.state = current == kind ? .on : .off
            radio.isEnabled = enabled
            let row = Flipped()
            radio.translatesAutoresizingMaskIntoConstraints = false
            row.addSubview(radio)
            NSLayoutConstraint.activate([
                radio.leadingAnchor.constraint(equalTo: row.leadingAnchor, constant: 14),
                radio.trailingAnchor.constraint(lessThanOrEqualTo: row.trailingAnchor, constant: -14),
                radio.topAnchor.constraint(equalTo: row.topAnchor, constant: 8),
                radio.bottomAnchor.constraint(equalTo: row.bottomAnchor, constant: -8)
            ])
            stack.addArrangedSubview(row)
        }
        let launch = NSSwitch()
        launch.state = LaunchAtLogin.isEnabled ? .on : .off
        launch.target = self; launch.action = #selector(toggleLaunchAtLogin)
        let launchRow = NSStackView(views: [label(L.t("Abrir no login", "Launch at login")), spacer(), launch])
        launchRow.orientation = .horizontal; launchRow.alignment = .centerY; launchRow.spacing = 10
        let updates = NSSwitch()
        updates.state = UserDefaults.standard.bool(forKey: "updates.enabled") ? .on : .off
        updates.target = self; updates.action = #selector(toggleUpdates)
        let updateRow = NSStackView(views: [label(L.t("Verificar atualizações", "Check for updates")), spacer(), updates])
        updateRow.orientation = .horizontal; updateRow.alignment = .centerY; updateRow.spacing = 10
        for view in [launchRow, updateRow] {
            view.edgeInsets = NSEdgeInsets(top: 6, left: 14, bottom: 6, right: 14)
            stack.addArrangedSubview(view)
        }
        let card = FilledView(fill: SettingsStyle.group, edge: SettingsStyle.edge, radius: 10)
        card.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor),
            stack.topAnchor.constraint(equalTo: card.topAnchor),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor)
        ])
        return card
    }

    private func label(_ text: String) -> NSTextField {
        let field = NSTextField(labelWithString: text)
        field.font = .systemFont(ofSize: 13)
        return field
    }
    private func spacer() -> NSView {
        let view = NSView(); view.setContentHuggingPriority(.init(1), for: .horizontal)
        return view
    }

    @objc private func nextStep() {
        if step < 2 { step += 1; render(); return }
        if EngineSelection.saved == nil, AppleIntelligenceReview.isAvailable { EngineSelection.store(.apple) }
        UserDefaults.standard.set(true, forKey: "onboarding.completed")
        window.orderOut(nil)
        NotificationCenter.default.post(name: .openSettings, object: "overview")
    }
    @objc private func backStep() { step = max(0, step - 1); render() }
    @objc private func openPermissions() { PermissionMonitor.shared.request() }
    @objc private func toggleApp(_ sender: NSButton) {
        guard let id = sender.identifier?.rawValue else { return }
        NativeReview.shared.setAppEnabled(id, sender.state == .on)
    }
    @objc private func chooseEngine(_ sender: NSButton) {
        let kinds = EngineKind.allCases
        guard kinds.indices.contains(sender.tag) else { return }
        EngineSelection.store(kinds[sender.tag])
        render()
    }
    @objc private func toggleLaunchAtLogin(_ sender: NSSwitch) {
        if LaunchAtLogin.set(sender.state == .on) != nil { sender.state = sender.state == .on ? .off : .on }
    }
    @objc private func toggleUpdates(_ sender: NSSwitch) {
        UserDefaults.standard.set(sender.state == .on, forKey: "updates.enabled")
        if sender.state == .on { UpdateChecker.shared.checkNow() }
    }
    @objc private func accessChanged() { if step == 0 { render() } }
}
