import AppKit

final class SettingsController: NSObject {
    let window: NSWindow
    private let tabs = NSTabView()
    private let executable = NSTextField()
    private let model = NSComboBox()
    private let language = NSPopUpButton()
    private let reviewToggle = NSButton()
    private let reviewStatus = NSTextField(wrappingLabelWithString: "")
    private let loadButton = NSButton(), testButton = NSButton(), saveButton = NSButton()
    private let feedback = NSTextField(wrappingLabelWithString: "")
    private let permissionTitle = NSTextField(labelWithString: "")
    private let permissionHelp = NSTextField(wrappingLabelWithString: "")
    private var bindings: [(NSTextField, String, String)] = []
    private var buttonBindings: [(NSButton, String, String)] = []
    private var busy = false
    private var lastLoadedPath: String?
    private var feedbackState = "idle"
    private var modelCount = 0

    override init() {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 680, height: 540), styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
        super.init()
        window.isReleasedWhenClosed = false
        executable.stringValue = UserDefaults.standard.string(forKey: "opencode.executable") ?? NSHomeDirectory() + "/.opencode/bin/opencode"
        executable.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        model.isEditable = true; model.completes = true; model.numberOfVisibleItems = 9
        model.stringValue = UserDefaults.standard.string(forKey: "opencode.model") ?? "opencode-go/glm-5.3-flash"
        let outer = NSStackView(); outer.orientation = .vertical; outer.alignment = .leading; outer.spacing = 18
        outer.translatesAutoresizingMaskIntoConstraints = false
        outer.addArrangedSubview(label("Configurações", "Settings", size: 22, weight: .semibold))
        outer.addArrangedSubview(label("Idioma, modelo e acesso. Tudo no seu Mac.", "Language, model, and access. All on your Mac.", secondary: true))
        outer.addArrangedSubview(tabs)
        tabs.widthAnchor.constraint(equalTo: outer.widthAnchor).isActive = true
        tabs.heightAnchor.constraint(equalToConstant: 350).isActive = true
        addGeneralTab(); addConnectionTab(); addPermissionTab()
        let footer = NSStackView(); footer.spacing = 12
        feedback.font = .systemFont(ofSize: 12); feedback.textColor = .secondaryLabelColor
        feedback.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        configure(saveButton, "Salvar", "Save", #selector(save))
        saveButton.keyEquivalent = "s"; saveButton.keyEquivalentModifierMask = .command
        footer.addArrangedSubview(feedback); footer.addArrangedSubview(saveButton)
        outer.addArrangedSubview(footer)
        footer.widthAnchor.constraint(equalTo: outer.widthAnchor).isActive = true
        window.contentView!.addSubview(outer)
        NSLayoutConstraint.activate([
            outer.leadingAnchor.constraint(equalTo: window.contentView!.leadingAnchor, constant: 28),
            outer.trailingAnchor.constraint(equalTo: window.contentView!.trailingAnchor, constant: -28),
            outer.topAnchor.constraint(equalTo: window.contentView!.topAnchor, constant: 24)
        ])
        NotificationCenter.default.addObserver(self, selector: #selector(localize), name: .interfaceLanguageChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(updatePermission), name: .accessibilityChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(updateReview), name: .reviewStateChanged, object: nil)
        localize(); window.center()
    }

    private func label(_ pt: String, _ en: String, size: CGFloat = 13, weight: NSFont.Weight = .regular, secondary: Bool = false) -> NSTextField {
        let field = NSTextField(wrappingLabelWithString: L.t(pt, en))
        field.font = .systemFont(ofSize: size, weight: weight)
        if secondary { field.textColor = .secondaryLabelColor }
        bindings.append((field, pt, en)); return field
    }
    private func configure(_ button: NSButton, _ pt: String, _ en: String, _ action: Selector) {
        button.bezelStyle = .rounded; button.title = L.t(pt, en); button.target = self; button.action = action
        buttonBindings.append((button, pt, en))
    }
    private func page(_ id: String) -> NSStackView {
        let item = NSTabViewItem(identifier: id), container = NSView(), stack = NSStackView()
        stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false; container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -20),
            stack.topAnchor.constraint(equalTo: container.topAnchor, constant: 22)
        ])
        item.view = container; tabs.addTabViewItem(item); return stack
    }
    private func addGeneralTab() {
        let stack = page("general")
        stack.addArrangedSubview(label("Idioma da interface", "Interface language", weight: .semibold))
        language.target = self; language.action = #selector(changeLanguage)
        language.widthAnchor.constraint(equalToConstant: 260).isActive = true
        stack.addArrangedSubview(language)
        stack.addArrangedSubview(label("Aplica-se às janelas e menus. A revisão continua disponível em inglês e português.", "Applies to windows and menus. Writing review remains available in English and Portuguese.", secondary: true))
        let line = NSBox(); line.boxType = .separator; stack.addArrangedSubview(line)
        line.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        configure(reviewToggle, "Ativar revisão automática", "Enable automatic review", #selector(toggleReview))
        reviewToggle.setButtonType(.switch)
        stack.addArrangedSubview(reviewToggle)
        stack.addArrangedSubview(label("O texto do campo ativo é enviado ao modelo escolhido no OpenCode. Campos de senha são ignorados. Ative apenas se concordar com esse envio.", "The active field is sent to your selected OpenCode model. Password fields are skipped. Enable only if you agree to this transfer.", secondary: true))
        reviewStatus.font = .systemFont(ofSize: 12, weight: .medium)
        stack.addArrangedSubview(reviewStatus)
        stack.addArrangedSubview(label("Aside, WhatsApp e ZapFast: suporte em validação. Melhorias e reescritas só são aplicadas com sua escolha.", "Aside, WhatsApp, and ZapFast: support under validation. Improvements and rewrites are applied only when you choose.", secondary: true))
    }
    private func addConnectionTab() {
        let stack = page("connection")
        stack.addArrangedSubview(label("Modelo de revisão", "Review model", weight: .semibold))
        stack.addArrangedSubview(model); model.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        let actions = NSStackView(); actions.spacing = 8
        configure(loadButton, "Atualizar modelos", "Refresh models", #selector(loadModels))
        configure(testButton, "Verificar serviço", "Check service", #selector(testConnection))
        actions.addArrangedSubview(loadButton); actions.addArrangedSubview(testButton); stack.addArrangedSubview(actions)
        stack.addArrangedSubview(label("Modelos carregados automaticamente. Você também pode informar provedor/modelo.", "Models load automatically. You can also enter provider/model manually.", secondary: true))
        stack.addArrangedSubview(label("Executável OpenCode", "OpenCode executable", weight: .semibold))
        stack.addArrangedSubview(executable); executable.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        stack.addArrangedSubview(label("API key e provedores são configurados no OpenCode. Offline exige um modelo local; ainda não validado.", "Manage API keys and providers in OpenCode. Offline requires a local model; not yet validated.", secondary: true))
    }
    private func addPermissionTab() {
        let stack = page("access")
        permissionTitle.font = .systemFont(ofSize: 15, weight: .semibold); stack.addArrangedSubview(permissionTitle)
        permissionHelp.textColor = .secondaryLabelColor; stack.addArrangedSubview(permissionHelp)
        permissionHelp.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        let actions = NSStackView(); actions.spacing = 8
        let open = NSButton(), recheck = NSButton()
        configure(open, "Abrir Ajustes do Sistema…", "Open System Settings…", #selector(openPermissions))
        configure(recheck, "Verificar novamente", "Check again", #selector(recheckPermission))
        actions.addArrangedSubview(open); actions.addArrangedSubview(recheck); stack.addArrangedSubview(actions)
        stack.addArrangedSubview(label("Atualizado automaticamente ao voltar dos Ajustes. Somente o macOS pode conceder esse acesso.", "Updates automatically when you return from Settings. Only macOS can grant this access.", secondary: true))
        let path = NSTextField(wrappingLabelWithString: Bundle.main.bundlePath)
        path.font = .monospacedSystemFont(ofSize: 11, weight: .regular); path.textColor = .secondaryLabelColor; path.isSelectable = true
        stack.addArrangedSubview(path)
    }
    @objc private func localize() {
        window.title = "Entrelinha — " + L.t("Configurações", "Settings")
        bindings.forEach { $0.0.stringValue = L.t($0.1, $0.2) }; buttonBindings.forEach { $0.0.title = L.t($0.1, $0.2) }
        for (item, names) in zip(tabs.tabViewItems, [("Geral", "General"), ("OpenCode", "OpenCode"), ("Acessibilidade", "Accessibility")]) { item.label = L.t(names.0, names.1) }
        language.removeAllItems()
        for (value, title) in [("system", L.t("Seguir o sistema", "Follow system")), ("pt", "Português"), ("en", "English")] {
            language.addItem(withTitle: title); language.lastItem?.representedObject = value
            if value == L.selection { language.select(language.lastItem) }
        }
        language.setAccessibilityLabel(L.t("Idioma da interface", "Interface language"))
        model.setAccessibilityLabel(L.t("Modelo de revisão", "Review model"))
        executable.setAccessibilityLabel(L.t("Executável OpenCode", "OpenCode executable"))
        refreshFeedback(); updatePermission(); updateReview()
    }
    @objc private func toggleReview() { NativeReview.shared.setEnabled(reviewToggle.state == .on) }
    @objc private func updateReview() {
        reviewToggle.state = NativeReview.shared.isEnabled ? .on : .off
        switch NativeReview.shared.state {
        case "paused": reviewStatus.stringValue = L.t("Revisão pausada.", "Review paused.")
        case "permission": reviewStatus.stringValue = L.t("Conceda Acessibilidade para começar.", "Grant Accessibility to begin.")
        case "reviewing": reviewStatus.stringValue = L.t("Analisando com OpenCode…", "Reviewing with OpenCode…")
        case "ready": reviewStatus.stringValue = L.t("Sugestões disponíveis no campo ativo.", "Suggestions available in the active field.")
        case "unsupported": reviewStatus.stringValue = L.t("Este campo não oferece acesso compatível.", "This field does not expose compatible access.")
        case "long": reviewStatus.stringValue = L.t("Use um campo de até 4.000 caracteres.", "Use a field with up to 4,000 characters.")
        case "error": reviewStatus.stringValue = L.t("Falha na revisão. Verifique conexão e modelo.", "Review failed. Check the connection and model.")
        default: reviewStatus.stringValue = L.t("Clique em um campo de texto no app de destino.", "Click a text field in the target app.")
        }
    }
    @objc private func changeLanguage() { if let value = language.selectedItem?.representedObject as? String { L.set(value) } }
    func show() {
        PermissionMonitor.shared.refresh(); updatePermission()
        window.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
        if !busy && lastLoadedPath != executable.stringValue { loadModels() }
    }
    @objc private func updatePermission() {
        let trusted = PermissionMonitor.shared.trusted
        permissionTitle.stringValue = trusted ? L.t("Acesso autorizado", "Access granted") : L.t("Acesso ainda não reconhecido", "Access not yet recognized")
        permissionTitle.textColor = trusted ? .systemGreen : .labelColor
        permissionHelp.stringValue = trusted
            ? L.t("O macOS reconhece esta versão do Entrelinha. Ative a revisão automática em Geral para começar.", "macOS recognizes this version of Entrelinha. Enable automatic review in General to start.")
            : L.t("Ative o Entrelinha nos Ajustes. Se já estiver ativo, pode ser uma autorização de uma compilação anterior: remova a entrada antiga, adicione o app deste caminho e reinicie o Entrelinha.", "Enable Entrelinha in Settings. If already enabled, authorization may belong to an earlier build: remove the old entry, add the app at the path below, and restart Entrelinha.")
    }
    @objc private func recheckPermission() { PermissionMonitor.shared.refresh(); updatePermission() }
    @objc private func openPermissions() { PermissionMonitor.shared.openSettings() }
    @objc private func save() {
        let path = executable.stringValue.trimmingCharacters(in: .whitespacesAndNewlines), value = model.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard path.hasPrefix("/"), FileManager.default.isExecutableFile(atPath: path) else { setFeedback("path"); return }
        let parts = value.split(separator: "/", maxSplits: 1, omittingEmptySubsequences: false)
        guard parts.count == 2, parts.allSatisfy({ !$0.isEmpty }), !value.contains(where: { $0.isWhitespace }) else { setFeedback("model"); return }
        UserDefaults.standard.set(path, forKey: "opencode.executable"); UserDefaults.standard.set(value, forKey: "opencode.model")
        setFeedback("saved")
        if NativeReview.shared.isEnabled { NativeReview.shared.setEnabled(true) }
    }
    private func setFeedback(_ state: String) { feedbackState = state; refreshFeedback() }
    private func refreshFeedback() {
        switch feedbackState {
        case "loading": feedback.stringValue = L.t("Carregando modelos…", "Loading models…")
        case "testing": feedback.stringValue = L.t("Consultando serviço…", "Checking service…")
        case "loaded": feedback.stringValue = L.t("\(modelCount) modelos disponíveis.", "\(modelCount) models available.")
        case "saved": feedback.stringValue = L.t("Configurações salvas.", "Settings saved.")
        case "path": feedback.stringValue = L.t("Executável não encontrado. Verifique o caminho.", "Executable not found. Check the path.")
        case "model": feedback.stringValue = L.t("Use o formato provedor/modelo.", "Use provider/model format.")
        case "empty": feedback.stringValue = L.t("Nenhum modelo listado. Informe o identificador.", "No models listed. Enter a model ID.")
        case "changed": feedback.stringValue = L.t("O caminho mudou. Atualize os modelos.", "The path changed. Refresh models.")
        case "failed": feedback.stringValue = L.t("Consulta falhou ou excedeu 15 segundos. Tente novamente.", "Request failed or exceeded 15 seconds. Try again.")
        case "service": feedback.stringValue = L.t("Serviço reportado pelo OpenCode. Modelo e credencial não testados.", "Service reported by OpenCode. Model and credential not tested.")
        default: feedback.stringValue = L.t("Escolha seu modelo de revisão.", "Choose your review model.")
        }
    }
    @objc private func loadModels() { run(arguments: ["models"], listing: true) }
    @objc private func testConnection() { run(arguments: ["service", "status"], listing: false) }
    private func run(arguments: [String], listing: Bool) {
        guard !busy else { return }
        let path = executable.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard path.hasPrefix("/"), FileManager.default.isExecutableFile(atPath: path) else { setFeedback("path"); return }
        busy = true; loadButton.isEnabled = false; testButton.isEnabled = false
        setFeedback(listing ? "loading" : "testing")
        DispatchQueue.global(qos: .userInitiated).async {
            let process = Process(), pipe = Pipe()
            process.executableURL = URL(fileURLWithPath: path); process.arguments = arguments
            process.standardOutput = pipe; process.standardError = pipe
            var output = "", success = false
            do {
                try process.run()
                let timeout = DispatchWorkItem { if process.isRunning { process.terminate() } }
                DispatchQueue.global().asyncAfter(deadline: .now() + 15, execute: timeout)
                let data = pipe.fileHandleForReading.readDataToEndOfFile(); process.waitUntilExit(); timeout.cancel()
                success = process.terminationStatus == 0; output = String(data: data, encoding: .utf8) ?? ""
            } catch { success = false }
            let text = output, ok = success
            DispatchQueue.main.async {
                self.busy = false; self.loadButton.isEnabled = true; self.testButton.isEnabled = true
                guard self.executable.stringValue.trimmingCharacters(in: .whitespacesAndNewlines) == path else { self.setFeedback("changed"); return }
                guard ok else { self.setFeedback("failed"); return }
                if listing {
                    let values = text.split(whereSeparator: \.isNewline).map(String.init).filter { $0.contains("/") && !$0.contains(where: { $0.isWhitespace }) }
                    guard !values.isEmpty else { self.setFeedback("empty"); return }
                    let selected = self.model.stringValue
                    self.model.removeAllItems(); self.model.addItems(withObjectValues: values); self.model.stringValue = selected
                    self.lastLoadedPath = path; self.modelCount = values.count; self.setFeedback("loaded")
                } else {
                    let endpoint = text.trimmingCharacters(in: .whitespacesAndNewlines)
                    self.setFeedback(endpoint.hasPrefix("http://") || endpoint.hasPrefix("https://") ? "service" : "failed")
                }
            }
        }
    }
}
