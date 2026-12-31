import SwiftUI

/// Native macOS grouped `Form` sheet for editing an installed mod's category,
/// Nexus Mod ID, profile note, and per-profile config settings.
/// Follows Apple HIG: single Cancel / Save footer bar, `.labelsHidden()` inputs,
/// and compact `ⓘ` popovers instead of verbose footers.
struct ModDetailManagementSheet: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let mod: ModItem
    let live: ModItem
    @Environment(\.dismiss) private var dismiss

    @State private var categoryDraft: Int?
    @State private var nexusIdDraft: String = ""
    @State private var noteDraft: String = ""
    @State private var profileConfigDraft: Bool = false
    @State private var configHolders: [(profileName: String, capturedAt: Date,
                                        bytes: Int, matchesDisk: Bool)] = []
    @State private var compareProfile: ModProfile?

    @State private var showNexusHelp = false
    @State private var showNoteHelp = false
    @State private var showProfileConfigHelp = false

    private var trimmedNexusId: String {
        nexusIdDraft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isValidNexusId: Bool {
        trimmedNexusId.isEmpty || (Int(trimmedNexusId).map { $0 > 0 } ?? false)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(localization.L(L10n.Mods.tabManagement))
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    Text(mod.name)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
            Divider()

            Form {
                basicInfoSection
                if !mod.isGroup {
                    noteSection
                }
                profileConfigSection
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)

            Divider()
            HStack {
                Spacer()
                Button(localization.L(L10n.Saves.cancel)) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button(localization.L(L10n.Profiles.save)) {
                    saveAndDismiss()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(!isValidNexusId)
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
        }
        .frame(minWidth: 480, idealWidth: 520, minHeight: 420, idealHeight: 500)
        .onAppear {
            categoryDraft = vm.customCategoryId(for: mod)
            nexusIdDraft = vm.resolvedNexusModId(for: mod)
            noteDraft = vm.modNote(for: mod) ?? ""
            profileConfigDraft = vm.isProfileConfigManaged(live)
            refreshConfigHolders()
        }
        .sheet(item: $compareProfile) { profile in
            ProfileConfigCompareView(vm: vm, localization: localization, mod: live, other: profile,
                                     isPresented: Binding(
                                        get: { compareProfile != nil },
                                        set: { if !$0 { compareProfile = nil } }))
        }
    }

    // MARK: - Basic Info (Category + Nexus ID)

    private var basicInfoSection: some View {
        Section {
            Picker(localization.L(L10n.Mods.categoryLabel), selection: $categoryDraft) {
                Text(localization.L(L10n.Mods.categoryAutomatic)).tag(Int?.none)
                ForEach(NexusCategory.all) { cat in
                    Text(cat.localizedName(localization.L)).tag(Int?.some(cat.id))
                }
            }
            .pickerStyle(.menu)

            LabeledContent {
                HStack(spacing: AppDesign.Spacing.xs) {
                    TextField("", text: $nexusIdDraft, prompt: Text("191"))
                        .labelsHidden()
                        .font(AppDesign.Font.monoCaption)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 110)

                    if vm.nexusCustomModIds[mod.folderName] != nil {
                        Button {
                            vm.setCustomNexusModId(for: mod, modId: nil)
                            nexusIdDraft = vm.resolvedNexusModId(for: mod)
                        } label: {
                            Image(systemName: "arrow.uturn.backward")
                        }
                        .buttonStyle(.borderless)
                        .help(localization.L(L10n.Mods.nexusReset))
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(localization.L(L10n.Mods.nexusModId))
                    infoPopoverButton(isPresented: $showNexusHelp,
                                      text: localization.L(L10n.Mods.nexusModIdHint))
                }
            }

            if vm.resolvedNexusModId(for: mod).isEmpty {
                NexusIdentitySection(vm: vm, localization: localization, mod: mod)
            }
        }
    }

    // MARK: - Notes

    private var noteSection: some View {
        Section {
            if vm.activeProfile != nil {
                TextField("", text: $noteDraft,
                          prompt: Text(localization.L(L10n.Mods.notePlaceholder)),
                          axis: .vertical)
                    .labelsHidden()
                    .lineLimit(3...5)
            } else {
                Text(localization.L(L10n.Mods.noteNeedsProfile))
                    .foregroundStyle(.secondary)
            }
        } header: {
            HStack(spacing: 4) {
                Text(localization.L(L10n.Mods.noteTitle))
                if let profile = vm.activeProfile {
                    infoPopoverButton(
                        isPresented: $showNoteHelp,
                        text: String(format: localization.L(L10n.Mods.noteHint), profile.name)
                    )
                }
            }
        }
    }

    // MARK: - Profile Config

    private var profileConfigSection: some View {
        Section {
            if !vm.canManageProfileConfig(live) {
                Text(localization.L(L10n.Mods.profileConfigGroup))
                    .foregroundStyle(.secondary)
            } else {
                Toggle(isOn: $profileConfigDraft) {
                    HStack(spacing: 4) {
                        Text(localization.L(L10n.Mods.profileConfigEnable))
                        infoPopoverButton(isPresented: $showProfileConfigHelp,
                                          text: localization.L(L10n.Mods.profileConfigHint))
                    }
                }
                .toggleStyle(.switch)

                if profileConfigDraft {
                    if configHolders.isEmpty {
                        Text(localization.L(L10n.Mods.profileConfigNone))
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(Array(configHolders.enumerated()), id: \.offset) { _, holder in
                            LabeledContent {
                                Text(localization.L(holder.matchesDisk ? L10n.Mods.profileConfigSame
                                                                       : L10n.Mods.profileConfigDiffers))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(holder.profileName)
                                    Text("\(ByteCountFormatter.string(fromByteCount: Int64(holder.bytes), countStyle: .file)) · \(holder.capturedAt.formatted(date: .abbreviated, time: .shortened))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }

                    let otherProfiles = vm.modProfiles.filter { $0.id != vm.activeProfileId }
                    if !otherProfiles.isEmpty {
                        LabeledContent(localization.L(L10n.Mods.profileConfigCompare)) {
                            Menu(localization.L(L10n.Mods.profileConfigCompare)) {
                                ForEach(otherProfiles) { profile in
                                    Button(profile.name) { compareProfile = profile }
                                }
                            }
                            .controlSize(.small)
                        }
                    }
                }

                Button(localization.L(L10n.Mods.profileConfigReset)) {
                    vm.resetModConfigToDefaults(live)
                    refreshConfigHolders()
                }
            }
        } header: {
            Text(localization.L(L10n.Mods.profileConfigTitle))
        }
    }

    // MARK: - Helpers

    private func infoPopoverButton(isPresented: Binding<Bool>, text: String) -> some View {
        Button {
            isPresented.wrappedValue.toggle()
        } label: {
            Image(systemName: "info.circle")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .buttonStyle(.plain)
        .popover(isPresented: isPresented, arrowEdge: .trailing) {
            Text(text)
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 260, alignment: .leading)
                .padding(12)
        }
    }

    private func saveAndDismiss() {
        if categoryDraft != vm.customCategoryId(for: mod) {
            vm.setCustomCategory(for: mod, categoryId: categoryDraft)
        }

        let currentResolved = vm.resolvedNexusModId(for: mod)
        if trimmedNexusId != currentResolved && isValidNexusId {
            vm.setCustomNexusModId(for: mod, modId: trimmedNexusId.isEmpty ? nil : trimmedNexusId)
            vm.loadModDetail(for: mod)
            let effectiveId = vm.resolvedNexusModId(for: mod)
            if !effectiveId.isEmpty {
                vm.fetchMetadata(forNexusModId: effectiveId) { _ in }
            }
        }

        if !mod.isGroup {
            vm.setModNote(noteDraft, for: mod)
        }

        if vm.canManageProfileConfig(live), profileConfigDraft != vm.isProfileConfigManaged(live) {
            vm.setProfileConfigManaged(live, profileConfigDraft)
        }

        dismiss()
    }

    private func refreshConfigHolders() {
        configHolders = vm.profileConfigHolders(for: live)
    }
}
