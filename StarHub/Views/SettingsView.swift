import SwiftUI

struct SettingsView: View {
    var vm: StarHubTHViewModel
    @ObservedObject var localization: LocalizationStore

    @AppStorage(UDKey.settingsGroup) private var group = SettingsGroup.game

    @AppStorage("launchProfile") private var launchProfile: String = "SMAPI"
    @AppStorage("closeAfterLaunch") private var closeAfterLaunch: Bool = false
    @AppStorage("showDeveloperLogs") private var showDeveloperLogs: Bool = false
    @AppStorage(UDKey.autoCheckNexusUpdates) private var autoCheckNexusUpdates: Bool = true
    @AppStorage(UDKey.keepNexusArchives) private var keepNexusArchives: Bool = false
    @AppStorage(UDKey.restoreModDataOnUpdate) private var restoreModData: Bool = true

    @State private var nexusApiKeyInput: String = ""
    @State private var nexusKeySavedFlash: Bool = false
    @State private var alerts = AlertStore()

    var body: some View {
        settingsTabs
            .navigationTitle(tabTitle(group))
            .frame(minWidth: 560, idealWidth: 640, minHeight: 460, idealHeight: 540)
            .alert(localization.L(L10n.Main.alert), isPresented: Bindable(alerts).shown) {
                Button(localization.L(L10n.Main.ok), role: .cancel) {}
            } message: { Text(alerts.message) }
            .onChange(of: vm.navigationStore.pendingSettingsSection, initial: true) { _, section in
                if let section { group = SettingsSectionOrder.group(of: section) }
            }
    }

    @ViewBuilder
    private var settingsTabs: some View {
        if #available(macOS 15.0, *) {
            TabView(selection: $group) {
                Tab(tabTitle(.game), systemImage: "gamecontroller", value: SettingsGroup.game) {
                    settingsPane(.game)
                }
                Tab(tabTitle(.content), systemImage: "puzzlepiece.extension", value: SettingsGroup.content) {
                    settingsPane(.content)
                }
                Tab(tabTitle(.about), systemImage: "info.circle", value: SettingsGroup.about) {
                    settingsPane(.about)
                }
            }
        } else {
            TabView(selection: $group) {
                settingsPane(.game)
                    .tabItem { Label(tabTitle(.game), systemImage: "gamecontroller") }
                    .tag(SettingsGroup.game)
                settingsPane(.content)
                    .tabItem { Label(tabTitle(.content), systemImage: "puzzlepiece.extension") }
                    .tag(SettingsGroup.content)
                settingsPane(.about)
                    .tabItem { Label(tabTitle(.about), systemImage: "info.circle") }
                    .tag(SettingsGroup.about)
            }
        }
    }

    private func settingsPane(_ pane: SettingsGroup) -> some View {
        let pendingSection = group == pane ? vm.navigationStore.pendingSettingsSection : nil
        return ScrollViewReader { proxy in
            Form {
                ForEach(SettingsSectionOrder.sections(in: pane), id: \.self) { section in
                    sectionView(section).id(section)
                }
            }
            .formStyle(.grouped)
            .environment(\.usesGroupedSettingsForm, true)
            .task(id: pendingSection) {
                guard let pendingSection, SettingsSectionOrder.group(of: pendingSection) == pane else { return }
                await Task.yield()
                guard !Task.isCancelled, group == pane,
                      vm.navigationStore.pendingSettingsSection == pendingSection else { return }
                withMotion { proxy.scrollTo(pendingSection, anchor: .top) }
                vm.navigationStore.pendingSettingsSection = nil
            }
        }
    }

    // MARK: - Groups

    private func tabTitle(_ group: SettingsGroup) -> String {
        switch group {
        case .game:    return localization.L(L10n.Settings.groupGame)
        case .content: return localization.L(L10n.Settings.groupContent)
        case .about:   return localization.L(L10n.Settings.groupAbout)
        }
    }

    @ViewBuilder
    private func sectionView(_ section: SettingsSection) -> some View {
        switch section {
        case .gameFolder:          gameFolderSection
        case .smapi:               SettingsSmapiSection(vm: vm, localization: localization, alerts: alerts)
        case .launch:              launchSection
        case .coreExtensions:      AppExtensionsSettingsSection(viewModel: vm, localization: localization)
        case .nexus:               nexusSection
        case .translationLanguage: translationLanguageSection
        case .translationAI:       LocalAISettingsSection(vm: vm, localization: localization)
        case .modBehavior:         modBehaviorSection
        case .developer:           developerSection
        case .appInfo:             SettingsAppInfoSection(vm: vm, localization: localization)
        case .support:             SettingsSupportSection(localization: localization)
        }
    }

    // MARK: - Sections

    private var gameFolderSection: some View {
        Section(localization.L(L10n.Home.gameFolder)) {
            LabeledContent {
                Button(localization.L(L10n.Home.selectFolder)) {
                    vm.selectGameDir(alerts: alerts)
                }
            } label: {
                Text(localization.L(L10n.Home.gamePath))
                let gameDirectory = vm.gameDir
                if gameDirectory.isEmpty {
                    Text(localization.L(L10n.Home.notSet))
                } else {
                    Text(gameDirectory)
                        .truncatedHelp(gameDirectory, mode: .middle)
                }
            }
        }
    }

    private var launchSection: some View {
        Section {
            Picker(selection: $launchProfile) {
                Text(localization.L(L10n.Settings.playSMAPI)).tag("SMAPI")
                Text(localization.L(L10n.Settings.vanillaGame)).tag("Vanilla")
            } label: {
                Text(localization.L(L10n.Settings.defaultLaunchMode))
                Text(localization.L(L10n.Settings.hintNextLaunchMode))
            }
            .pickerStyle(.menu)

            Toggle(isOn: $closeAfterLaunch) {
                Text(localization.L(L10n.Settings.closeLauncher))
                Text(localization.L(L10n.Settings.hintSaveResources))
            }
        } header: {
            Text(localization.L(L10n.Settings.launchOptions))
        } footer: {
            Text(localization.L(L10n.Settings.footerLaunch))
        }
    }

    private var nexusSection: some View {
        Section {
            if vm.hasNexusApiKey {
                LabeledContent {
                    HStack(spacing: 8) {
                        Button(localization.L(L10n.Settings.nexusGetKey)) {
                            NSWorkspace.shared.open(NexusRequestBuilder.apiKeyPageURL)
                        }
                        Button(localization.L(L10n.Settings.nexusClearKey), role: .destructive) {
                            vm.clearNexusApiKey()
                        }
                    }
                } label: {
                    Text(localization.L(L10n.Settings.nexusApiKey))
                    Text(localization.L(L10n.Settings.nexusKeySaved))
                        .foregroundStyle(.secondary)
                }

                NexusQuotaRow(vm: vm, localization: localization)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    LabeledContent(localization.L(L10n.Settings.nexusApiKey)) {
                        SecureField(
                            "",
                            text: $nexusApiKeyInput,
                            prompt: Text(localization.L(L10n.Settings.nexusKeyPlaceholder))
                        )
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 280)
                        .autocorrectionDisabled(true)
                        .textContentType(.password)
                    }

                    HStack(spacing: 8) {
                        Spacer()
                        if nexusKeySavedFlash {
                            Text(localization.L(L10n.Settings.nexusKeySaved))
                                .font(.caption)
                                .foregroundStyle(.green)
                        }
                        Button(localization.L(L10n.Settings.nexusGetKey)) {
                            NSWorkspace.shared.open(NexusRequestBuilder.apiKeyPageURL)
                        }
                        Button(localization.L(L10n.Settings.nexusSaveKey)) {
                            let trimmed = nexusApiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !trimmed.isEmpty else { return }
                            vm.setNexusApiKey(trimmed)
                            nexusApiKeyInput = ""
                            withMotion { nexusKeySavedFlash = true }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                withMotion { nexusKeySavedFlash = false }
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(nexusApiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }

            Toggle(isOn: $autoCheckNexusUpdates) {
                Text(localization.L(L10n.Settings.nexusAutoCheck))
                Text(localization.L(L10n.Settings.nexusAutoCheckHint))
            }

            Toggle(isOn: $keepNexusArchives) {
                Text(localization.L(L10n.Settings.keepNexusArchives))
                Text(localization.L(L10n.Settings.keepNexusArchivesHint))
            }
        } header: {
            Text(localization.L(L10n.Settings.nexusMods))
        } footer: {
            Text(localization.L(L10n.Settings.nexusApiKeyHint))
        }
    }

    private var translationLanguageSection: some View {
        let resolved = vm.activeTranslationLanguage
        return Section {
            Picker(selection: Binding(
                get: { vm.translationTargetPreference },
                set: { vm.setTranslationTargetPreference($0) }
            )) {
                Text(localization.L(L10n.Settings.translationAuto))
                    .tag(TranslationTargetLanguage.auto)
                Divider()
                ForEach(TranslationTargetLanguage.selectableLanguages) { lang in
                    Text("\(lang.nativeName) (\(lang.smapiCode))")
                        .tag(TranslationTargetLanguage(rawValue: lang.rawValue) ?? .zh)
                }
            } label: {
                Text(localization.L(L10n.Settings.translationTargetLanguage))
                Text(localization.L(L10n.Settings.translationTargetLanguageHint))
            }
            .pickerStyle(.menu)
        } header: {
            Text(localization.L(L10n.Settings.translationSection))
        } footer: {
            if vm.needsManualTranslationLanguage {
                Text(localization.L(L10n.Settings.translationEnglishAutoHint))
            } else {
                Text(String(format: localization.L(L10n.Settings.translationActiveFileHint),
                            vm.activeTranslationLanguageDisplayName, resolved.primaryFileName))
            }
        }
    }

    private var modBehaviorSection: some View {
        Section(localization.L(L10n.Settings.modBehavior)) {
            Toggle(isOn: Binding(
                get: { vm.chainToggleDependencies },
                set: { vm.chainToggleDependencies = $0 }
            )) {
                Text(localization.L(L10n.Settings.chainToggle))
                Text(localization.L(L10n.Settings.chainToggleHint))
            }

            Toggle(isOn: $restoreModData) {
                Text(localization.L(L10n.Settings.restoreModData))
                Text(localization.L(L10n.Settings.restoreModDataHint))
            }
        }
    }

    private var developerSection: some View {
        Section {
            Toggle(isOn: $showDeveloperLogs) {
                Text(localization.L(L10n.Settings.showDevLogs))
                Text(localization.L(L10n.Settings.hintDevLogs))
            }
        } header: {
            Text(localization.L(L10n.Settings.developer))
        } footer: {
            Text(localization.L(L10n.Settings.footerAppearance))
        }
    }
}

private struct NexusQuotaRow: View {
    var vm: StarHubTHViewModel
    @ObservedObject var localization: LocalizationStore

    var body: some View {
        let quota = vm.nexusQuota
        let daily = quota.flatMap { $0.isStale() ? nil : $0.dailyIfCurrent() }
        let hourly = quota.flatMap { $0.isStale() ? nil : $0.hourlyIfCurrent() }

        LabeledContent {
            if let quota {
                if quota.isStale() {
                    Text(localization.L(L10n.Settings.nexusQuotaRenewed))
                        .foregroundStyle(.secondary)
                } else {
                    HStack(spacing: 12) {
                        if let daily {
                            Text(String(format: localization.L(L10n.Settings.nexusQuotaDaily), counts(daily)))
                                .monospacedDigit()
                                .foregroundStyle(daily.remaining == 0 ? .orange : .secondary)
                        }
                        if daily != nil, hourly != nil {
                            Text("·")
                                .foregroundStyle(.tertiary)
                        }
                        if let hourly {
                            Text(String(format: localization.L(L10n.Settings.nexusQuotaHourly), counts(hourly)))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }
                    .font(.callout)
                }
            } else {
                Text(localization.L(L10n.Settings.nexusQuotaNever))
                    .foregroundStyle(.secondary)
            }
        } label: {
            Text(localization.L(L10n.Settings.nexusQuota))
            if let reset = daily?.reset {
                Text(String(format: localization.L(L10n.Settings.nexusQuotaReset), Self.time(reset)))
            } else if quota == nil {
                Text(localization.L(L10n.Settings.nexusQuotaNeverHint))
            }
        }
        .onAppear { vm.refreshNexusQuota() }
        .onReceive(NotificationCenter.default.publisher(for: NexusUpdateChecker.quotaDidChange)) { _ in
            vm.refreshNexusQuota()
        }
    }

    private func counts(_ window: NexusQuota.Window) -> String {
        let remaining = Self.number(window.remaining)
        guard let limit = window.limit else { return remaining }
        return String(format: localization.L(L10n.Settings.nexusQuotaOf), remaining, Self.number(limit))
    }

    private static func number(_ value: Int) -> String {
        NumberFormatter.localizedString(from: NSNumber(value: value), number: .decimal)
    }

    private static func time(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}
