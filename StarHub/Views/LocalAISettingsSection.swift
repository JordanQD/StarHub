import SwiftUI

struct LocalAISettingsSection: View {
    var vm: StarHubTHViewModel
    @ObservedObject var localization: LocalizationStore

    @AppStorage(UDKey.localAIBaseURL) private var baseURL: String = ""
    @AppStorage(UDKey.localAIModel) private var model: String = ""

    @State private var probes: [LocalLLMClient.ProbeResult] = []
    @State private var isProbing = true
    @State private var models: [String] = []
    @State private var testVerdictOK: Bool?
    @State private var isRebuildingGlossary = false
    @State private var glossaryCount: Int?
    @State private var glossaryDate: Date?
    @State private var ramGB = LocalModelAdvisor.machineRAMGB()
    @State private var didCopyPullCommand = false
    @State private var modelThinks = false

    @AppStorage(UDKey.deepLFallbackEnabled) private var fallbackEnabled = false
    @State private var fallbackKeyDraft = ""
    @State private var fallbackUsage: DeepLClient.Usage?
    @State private var fallbackTestError: String?
    @State private var isTestingFallback = false
    @State private var isDeepLAppInstalled = DeepLDesktop.isInstalled()

    var body: some View {
        localAISection
            .task {
                let session = LocalLLMEndpoint.makeSession(timeout: 2)
                probes = await LocalLLMClient.probeBricks(session: session)
                session.finishTasksAndInvalidate()
                isProbing = false
                if baseURL.isEmpty, let first = probes.first {
                    baseURL = first.baseURL.absoluteString
                }
                if let current = probeMatching(baseURL) {
                    models = current.models
                    if model.isEmpty { model = current.models.first ?? "" }
                }
                await refreshModelSuitability()
                glossaryCount = vm.currentGlossary(language: "fr")?.entries.count
                glossaryDate = vm.glossaryBuiltDate(language: "fr")
            }

        fallbackSection

        glossarySection
    }

    // MARK: - Local AI

    private var localAISection: some View {
        Section {
            if isProbing {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text(localization.L(L10n.Settings.localAITitle))
                        .foregroundStyle(.secondary)
                }
            } else if !probes.isEmpty {
                ForEach(probes, id: \.baseURL.absoluteString) { probe in
                    LabeledContent {
                        Button(localization.L(L10n.Settings.localAITest)) {
                            baseURL = probe.baseURL.absoluteString
                            models = probe.models
                            if model.isEmpty || !probe.models.contains(model) {
                                model = probe.models.first ?? ""
                            }
                            testVerdictOK = nil
                        }
                        .controlSize(.small)
                    } label: {
                        Label(
                            String(format: localization.L(L10n.Settings.localAIDetected),
                                   probe.baseURL.absoluteString, Int64(probe.models.count)),
                            systemImage: "circle.fill"
                        )
                        .font(.callout)
                        .foregroundStyle(Color.accentColor)
                    }
                }
            }

            LabeledContent(localization.L(L10n.Settings.localAIURL)) {
                TextField("", text: $baseURL, prompt: Text("http://localhost:11434"))
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 240)
            }

            LabeledContent(localization.L(L10n.Settings.localAIModel)) {
                HStack(spacing: 6) {
                    TextField("", text: $model, prompt: Text("qwen2.5"))
                        .textFieldStyle(.roundedBorder)
                        .frame(width: models.isEmpty ? 240 : 214)
                    if !models.isEmpty {
                        Menu {
                            ForEach(models, id: \.self) { name in
                                Button(name) { model = name }
                            }
                        } label: {
                            Image(systemName: "chevron.up.chevron.down")
                        }
                        .menuStyle(.borderlessButton)
                        .fixedSize()
                    }
                }
            }

            if modelThinks {
                Label(localization.L(L10n.Settings.localAIModelThinks),
                      systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }

            if model.isEmpty {
                modelAdviceRow
            }

            LabeledContent {
                HStack(spacing: 8) {
                    if testVerdictOK == true {
                        Text(localization.L(L10n.Settings.localAIOK))
                            .font(.caption)
                            .foregroundStyle(.green)
                    } else if testVerdictOK == false {
                        Text(localization.L(L10n.Settings.localAITestFailed))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Button(localization.L(L10n.Settings.localAITest)) {
                        testConnection()
                    }
                    .disabled(baseURL.isEmpty)
                }
            } label: {
                if !isProbing && probes.isEmpty {
                    Text(localization.L(L10n.Settings.localAINoneDetected))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    EmptyView()
                }
            }
        } header: {
            Text(localization.L(L10n.Settings.localAITitle))
        } footer: {
            if !isFallbackActive {
                Text(localization.L(L10n.Settings.localAIPrivacy))
            }
        }
    }

    @ViewBuilder
    private var modelAdviceRow: some View {
        switch LocalModelAdvisor.advise(ramGB: ramGB, installed: models) {
        case .useInstalled(let tag):
            LabeledContent {
                Button(String(format: localization.L(L10n.Settings.localAIAdviceUse), tag)) {
                    model = tag
                }
                .controlSize(.small)
            } label: {
                Text(String(format: localization.L(L10n.Settings.localAIAdviceInstalled), tag, Int64(ramGB)))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        case .pull(let candidate):
            VStack(alignment: .leading, spacing: 6) {
                Text(String(format: localization.L(L10n.Settings.localAIAdvicePull),
                            Int64(ramGB), candidate.tag,
                            candidate.downloadGB.formatted(.number.precision(.fractionLength(0...1)))))
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack(spacing: 8) {
                    Text("ollama pull \(candidate.tag)")
                        .font(.caption.monospaced())
                        .textSelection(.enabled)

                    Spacer()

                    Button(localization.L(didCopyPullCommand ? L10n.Settings.localAICopied
                                                             : L10n.Settings.localAICopy)) {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString("ollama pull \(candidate.tag)", forType: .string)
                        withMotion { didCopyPullCommand = true }
                        Task {
                            try? await Task.sleep(nanoseconds: 2_000_000_000)
                            withMotion { didCopyPullCommand = false }
                        }
                    }
                    .controlSize(.small)

                    if probes.isEmpty, let url = URL(string: "https://ollama.com/download") {
                        Button(localization.L(L10n.Settings.localAIInstallOllama)) {
                            NSWorkspace.shared.open(url)
                        }
                        .controlSize(.small)
                    }
                }
            }
        }
    }

    // MARK: - Online Fallback (DeepL)

    private var isFallbackActive: Bool { fallbackEnabled && vm.hasDeepLKey }

    private var fallbackPrivacy: String {
        guard isFallbackActive else { return localization.L(L10n.Settings.fallbackPrivacyOff) }
        return vm.isLocalAIConfigured
            ? localization.L(L10n.Settings.fallbackPrivacyOn)
            : localization.L(L10n.Settings.fallbackPrivacyOnNoLocal)
    }

    private var fallbackSection: some View {
        Section {
            if vm.hasDeepLKey {
                LabeledContent {
                    HStack(spacing: 8) {
                        Button(localization.L(L10n.Settings.fallbackGetKey)) {
                            NSWorkspace.shared.open(DeepLDesktop.apiKeyPageURL)
                        }
                        Button(localization.L(L10n.Settings.fallbackClear), role: .destructive) {
                            vm.clearDeepLKey()
                            fallbackKeyDraft = ""
                            fallbackEnabled = false
                            fallbackUsage = nil
                            fallbackTestError = nil
                        }
                    }
                } label: {
                    Text(localization.L(L10n.Settings.fallbackKey))
                    Text(localization.L(L10n.Settings.fallbackSaved))
                        .foregroundStyle(.secondary)
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    LabeledContent(localization.L(L10n.Settings.fallbackKey)) {
                        SecureField("", text: $fallbackKeyDraft)
                            .textFieldStyle(.roundedBorder)
                            .frame(maxWidth: 280)
                            .autocorrectionDisabled(true)
                            .textContentType(.password)
                    }

                    HStack(spacing: 8) {
                        Text(localization.L(isDeepLAppInstalled ? L10n.Settings.fallbackDesktopApp
                                                                : L10n.Settings.fallbackNeedsKey))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button(localization.L(L10n.Settings.fallbackGetKey)) {
                            NSWorkspace.shared.open(DeepLDesktop.apiKeyPageURL)
                        }
                        Button(localization.L(L10n.Settings.fallbackSave)) {
                            saveFallbackKey()
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(fallbackKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }

            if vm.hasDeepLKey {
                LabeledContent {
                    HStack(spacing: 8) {
                        if isTestingFallback {
                            ProgressView().controlSize(.small)
                        } else if let usage = fallbackUsage {
                            Text(String(format: localization.L(L10n.Settings.fallbackQuota),
                                        Int64(usage.used), Int64(usage.limit)))
                                .font(.caption)
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        } else if let error = fallbackTestError {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                        Button(localization.L(L10n.Settings.fallbackTest)) {
                            testFallback()
                        }
                        .disabled(isTestingFallback)
                    }
                } label: {
                    Text(localization.L(L10n.Settings.fallbackSaved))
                        .foregroundStyle(.green)
                }
            }

            Toggle(
                localization.L(vm.isLocalAIConfigured ? L10n.Settings.fallbackEnable
                                                      : L10n.Settings.fallbackEnableNoLocal),
                isOn: $fallbackEnabled
            )
            .disabled(!vm.hasDeepLKey)
        } header: {
            Text(localization.L(L10n.Settings.fallbackTitle))
        } footer: {
            Text(fallbackPrivacy)
        }
    }

    // MARK: - Glossary

    private var glossarySection: some View {
        Section(localization.L(L10n.Settings.glossaryTitle)) {
            LabeledContent {
                Button {
                    rebuildGlossary()
                } label: {
                    if isRebuildingGlossary {
                        ProgressView().controlSize(.small)
                    } else {
                        Text(localization.L(L10n.Settings.glossaryRebuild))
                    }
                }
                .disabled(isRebuildingGlossary)
            } label: {
                if let count = glossaryCount, let date = glossaryDate {
                    Text(String(format: localization.L(L10n.Settings.glossaryInfo),
                                Int64(count),
                                date.formatted(date: .abbreviated, time: .shortened)))
                } else {
                    Text(localization.L(L10n.Settings.glossaryNone))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: - Actions

    private func saveFallbackKey() {
        let key = fallbackKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return }
        fallbackUsage = nil
        fallbackTestError = vm.setDeepLKey(key) ? nil : localization.L(L10n.Settings.fallbackFailed)
        fallbackKeyDraft = ""
    }

    private func testFallback() {
        guard let credentials = DeepLClient.Credentials.fromKeychain() else {
            fallbackTestError = localization.L(L10n.Settings.fallbackFailed)
            return
        }
        isTestingFallback = true
        fallbackUsage = nil
        fallbackTestError = nil
        Task { @MainActor in
            defer { isTestingFallback = false }
            let session = LocalLLMEndpoint.makeSession(timeout: 20)
            defer { session.finishTasksAndInvalidate() }
            do {
                fallbackUsage = try await DeepLClient.usage(credentials: credentials, session: session)
            } catch DeepLClient.UsageError.unauthorized {
                fallbackTestError = localization.L(L10n.Settings.fallbackFailed)
            } catch {
                fallbackTestError = localization.L(L10n.Settings.fallbackUnreachable)
            }
        }
    }

    private func probeMatching(_ text: String) -> LocalLLMClient.ProbeResult? {
        guard let url = LocalLLMEndpoint.validate(text) else { return nil }
        return probes.first { $0.baseURL.port == url.port }
    }

    private func refreshModelSuitability() async {
        guard let url = LocalLLMEndpoint.validate(baseURL), !model.isEmpty else {
            modelThinks = false
            return
        }
        let session = LocalLLMEndpoint.makeSession(timeout: 5)
        defer { session.finishTasksAndInvalidate() }
        let report = await OllamaCapabilities.fetch(model: model, baseURL: url, session: session)
        modelThinks = report?.thinks ?? false
    }

    private func testConnection() {
        Task {
            guard let url = LocalLLMEndpoint.validate(baseURL) else {
                testVerdictOK = false
                return
            }
            let session = LocalLLMEndpoint.makeSession(timeout: 5)
            defer { session.finishTasksAndInvalidate() }
            do {
                models = try await LocalLLMClient.listModels(baseURL: url, session: session)
                testVerdictOK = true
                await refreshModelSuitability()
            } catch {
                testVerdictOK = false
            }
        }
    }

    private func rebuildGlossary() {
        Task {
            isRebuildingGlossary = true
            defer { isRebuildingGlossary = false }
            glossaryCount = await vm.rebuildGlossary(language: "fr")
            glossaryDate = vm.glossaryBuiltDate(language: "fr")
        }
    }
}
