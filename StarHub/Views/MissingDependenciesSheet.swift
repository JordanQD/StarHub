import SwiftUI

/// A1-T1 — le récapitulatif des dépendances requises absentes du disque,
/// avec l'action de chacune : téléchargement dans l'app (compte premium),
/// page Nexus à ouvrir (« Mod Manager Download », repris par `nxm://`),
/// recherche en dernier recours. SMAPI n'y entre pas : il a son installateur.
///
/// La feuille **est** la confirmation : chaque ligne se lance seule, ou tout
/// d'un geste — aucun effet avant l'ouverture.
struct MissingDependenciesSheet: View {
    let vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    @Binding var isPresented: Bool

    private var plan: [MissingDependency] { vm.missingDependenciesPlan }

    private var hasDirectDownload: Bool { !vm.nexusDirectDownloadUnavailable }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text(localization.L(L10n.Mods.depsSheetTitle))
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text(String(format: localization.L(L10n.Mods.depsSheetIntro), Int64(plan.count)))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
            Divider()

            if plan.isEmpty {
                ContentUnavailableView {
                    Label(localization.L(L10n.Mods.depsSheetTitle), systemImage: "checkmark.circle")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Form {
                    Section {
                        ForEach(plan) { dep in
                            row(dep)
                        }
                    }
                }
                .formStyle(.grouped)
            }

            Divider()
            footer
        }
        .frame(minWidth: 520, idealWidth: 640, minHeight: 380, idealHeight: 520)
    }

    private func row(_ dep: MissingDependency) -> some View {
        HStack(alignment: .center, spacing: AppDesign.Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(dep.name)
                    .font(.body.weight(.medium))
                    .lineLimit(1)
                    .help(dep.uniqueIds.joined(separator: ", "))
                Text(String(format: localization.L(L10n.Mods.depsSheetRequiredBy),
                            dep.requiredBy.joined(separator: ", ")))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                if dep.isSmapi {
                    Text(localization.L(L10n.Mods.depsSheetSmapi))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: AppDesign.Spacing.sm)
            actionButton(dep)
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder
    private func actionButton(_ dep: MissingDependency) -> some View {
        if dep.isSmapi {
            EmptyView()
        } else if dep.nexusId != nil, hasDirectDownload {
            Button {
                vm.downloadMissingDependency(dep)
                isPresented = false
            } label: {
                Label(localization.L(L10n.Mods.depsSheetInstall), systemImage: "arrow.down.circle")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        } else if let nexusId = dep.nexusId {
            Button {
                vm.expectNexusMod(nexusId: nexusId, uniqueIds: dep.uniqueIds)
                NSWorkspace.shared.open(MissingDependencies.filesPage(nexusId: nexusId))
            } label: {
                Label(localization.L(L10n.Mods.depsSheetOpenPage), systemImage: "safari")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        } else if let url = MissingDependencies.searchPage(for: dep.name) {
            Button {
                NSWorkspace.shared.open(url)
            } label: {
                Label(localization.L(L10n.Mods.depsSheetSearch), systemImage: "magnifyingglass")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }

    private var hasOpenablePages: Bool {
        plan.contains { !$0.isSmapi && $0.nexusId != nil }
    }

    private var footer: some View {
        HStack {
            if !hasDirectDownload && hasOpenablePages {
                Text(localization.L(L10n.Mods.depsSheetFreeHint))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: 360, alignment: .leading)
            }
            Spacer()
            if plan.contains(where: { !$0.isSmapi && $0.nexusId != nil && hasDirectDownload }) {
                Button {
                    vm.installAllMissingDependencies()
                    isPresented = false
                } label: {
                    Label(localization.L(L10n.Mods.depsSheetInstallAll), systemImage: "arrow.down.circle")
                }
                .buttonStyle(.borderedProminent)
            }
            Button(localization.L(L10n.Mods.depsSheetClose)) {
                isPresented = false
            }
            .keyboardShortcut(.cancelAction)
        }
        .padding(.horizontal, AppDesign.Spacing.xl)
        .padding(.vertical, AppDesign.Spacing.md)
        .background(.bar)
    }
}
