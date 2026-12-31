import SwiftUI

/// Le catalogue que lisent le panorama et la fiche : mesuré par la sonde
/// quand sa carte le permet, décompilé sinon (A5-T7, marche 2).
private func effectivePerformanceCatalog() -> [PerformanceOverlap] {
    ProbeHarmonyMapCache.shared.performanceCatalog()
}

/// Panorama des mods de performance qui font en partie le même travail
/// (A5-T7, marche 1), dans la feuille « Conflits entre mods » des Alertes
/// système, sous `ModConflictSection`.
///
/// **Hors pastille, par construction** : cette vue lit le catalogue elle-même
/// et ne passe ni par `vm.healthIssues` ni par `ModConflictVerdicts`. Un
/// recouvrement n'est pas un conflit, il ne doit pas compter comme une alerte.
/// Les paires écartées vivent dans leur propre clé `UserDefaults`, pour ne pas
/// gonfler le compteur « N écarté(s) » des conflits juste au-dessus.
struct PerformanceOverlapSection: View {
    var viewModel: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    var searchQuery: String = ""
    @AppStorage(UDKey.dismissedPerformanceOverlaps) private var dismissedRaw = ""
    @State private var isExpanded = true

    private var isSearching: Bool { !searchQuery.isEmpty }

    static func activeMatches(in mods: [ModItem], dismissedRaw: String) -> [PerformanceOverlapMatch] {
        let matches = PerformanceOverlapResolver.matches(in: mods, catalog: effectivePerformanceCatalog())
            .filter(\.bothEnabled)
        let dismissed = PerformanceOverlapDismissals.decode(dismissedRaw)
        return matches.filter { !dismissed.contains($0.overlap.key) }
    }

    var body: some View {
        let allMatches = PerformanceOverlapResolver.matches(in: viewModel.scanStore.mods.flattenedMods,
                                                            catalog: effectivePerformanceCatalog())
            .filter(\.bothEnabled)
        let dismissed = PerformanceOverlapDismissals.decode(dismissedRaw)
        let visible = allMatches.filter { !dismissed.contains($0.overlap.key) }
        let shown = isSearching ? visible.filter { match in
            match.firstMod.name.localizedCaseInsensitiveContains(searchQuery)
                || match.secondMod.name.localizedCaseInsensitiveContains(searchQuery)
                || match.firstMod.folderName.localizedCaseInsensitiveContains(searchQuery)
                || match.secondMod.folderName.localizedCaseInsensitiveContains(searchQuery)
        } : visible
        let hidden = allMatches.count - visible.count

        if !shown.isEmpty || (!isSearching && hidden > 0) {
            let title = shown.isEmpty
                ? localization.L(L10n.PerformanceOverlaps.title)
                : "\(localization.L(L10n.PerformanceOverlaps.title)) (\(shown.count))"
            let expanded = isSearching ? true : isExpanded
            Section {
                if expanded {
                    if shown.isEmpty {
                        Label(localization.L(L10n.PerformanceOverlaps.none), systemImage: AppDesign.Status.ok.symbol)
                            .foregroundStyle(AppDesign.Status.ok.tint)
                    } else {
                        ForEach(shown, id: \.overlap.key) { match in
                            row(match)
                                .padding(.vertical, 2)
                        }
                    }
                    if !isSearching && hidden > 0 {
                        HStack(spacing: AppDesign.Spacing.sm) {
                            Text(String(format: localization.L(L10n.Conflicts.dismissedCount), hidden))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button(localization.L(L10n.PerformanceOverlaps.restore)) { dismissedRaw = "" }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                        }
                    }
                }
            } header: {
                Button {
                    withMotion(.snappy) { isExpanded.toggle() }
                } label: {
                    HStack(spacing: AppDesign.Spacing.xs) {
                        Image(systemName: expanded ? "chevron.down" : "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 12)
                        Image(systemName: "speedometer")
                            .foregroundStyle(AppDesign.Color.info)
                        Text(title)
                        Spacer()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } footer: {
                if expanded {
                    Text(localization.L(L10n.PerformanceOverlaps.intro))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func row(_ match: PerformanceOverlapMatch) -> some View {
        let dismiss: () -> Void = {
            dismissedRaw = PerformanceOverlapDismissals.dismissing(match.overlap.key, in: dismissedRaw)
        }
        return VStack(alignment: .leading, spacing: AppDesign.Spacing.xs) {
            HStack(spacing: AppDesign.Spacing.sm) {
                Text("\(match.firstMod.name) × \(match.secondMod.name)")
                    .font(AppDesign.Font.body(.medium))
                    .lineLimit(1).truncationMode(.middle)
                Spacer(minLength: AppDesign.Spacing.sm)
                ModPairDetailMenu(folders: [match.firstMod.folderName, match.secondMod.folderName],
                                  name: { $0 == match.firstMod.folderName ? match.firstMod.name : match.secondMod.name },
                                  navigation: viewModel.navigationStore, localization: localization)
                Button(localization.L(L10n.Conflicts.dismissButton), action: dismiss)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .lineLimit(1)
                    .fixedSize()
            }
            PerformanceOverlapDetails(match: match, localization: localization)
        }
        .contextMenu {
            Button(match.firstMod.name) {
                viewModel.navigationStore.openModDetail(folderName: match.firstMod.folderName, door: .alert(dependency: false))
            }
            Button(match.secondMod.name) {
                viewModel.navigationStore.openModDetail(folderName: match.secondMod.folderName, door: .alert(dependency: false))
            }
            Divider()
            Button(localization.L(L10n.Conflicts.dismissButton), action: dismiss)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(localization.L(L10n.Conflicts.dismissButton), action: dismiss)
                .tint(.secondary)
        }
    }
}

/// Le détail commun au panorama et à la fiche : les méthodes, l'option qui en
/// ajoute, et les versions décompilées.
struct PerformanceOverlapDetails: View {
    let match: PerformanceOverlapMatch
    @ObservedObject var localization: LocalizationStore

    var body: some View {
        let overlap = match.overlap
        VStack(alignment: .leading, spacing: 2) {
            // Une paire mesurée peut n'avoir que des patches de code : pas de
            // « 0 méthodes patchées par les deux ».
            if !overlap.sharedMethods.isEmpty {
                Text(String(format: localization.L(L10n.PerformanceOverlaps.methods),
                            overlap.sharedMethods.count, overlap.sharedMethods.joined(separator: ", ")))
                    .lineLimit(3)
            }
            ForEach(overlap.codePatches, id: \.patcher) { patch in
                Text(String(format: localization.L(L10n.PerformanceOverlaps.patchesCodeOf),
                            name(of: patch.patcher), name(of: patch.patched),
                            patch.methods.joined(separator: ", ")))
                    .lineLimit(3)
            }
            if let option = overlap.conditionalOption {
                Text(String(format: localization.L(L10n.PerformanceOverlaps.conditional),
                            overlap.conditionalMethods.count, option))
                    .lineLimit(2)
            }
            Text(measuredLine(overlap))
                .lineLimit(2)
        }
        .font(AppDesign.Font.footnote)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }

    /// « Mesuré sur … » (décompilé) ou « Mesuré en jeu le … sur … » (carte).
    private func measuredLine(_ overlap: PerformanceOverlap) -> String {
        guard let at = overlap.measuredAt else {
            return String(format: localization.L(L10n.PerformanceOverlaps.measured), measuredVersions)
        }
        let date = ProbeDate.parse(at)?.formatted(date: .abbreviated, time: .shortened) ?? at
        return String(format: localization.L(L10n.PerformanceOverlaps.measuredInGame), date, measuredVersions)
    }

    /// Le nom affiché d'un membre de la paire.
    private func name(of uniqueId: String) -> String {
        [match.firstMod, match.secondMod]
            .first { $0.uniqueId.caseInsensitiveCompare(uniqueId) == .orderedSame }?.name ?? uniqueId
    }

    /// « UltraSmooth 2.3.7 · Radiance 2.2.1 », suivi d'un avertissement pour
    /// chaque mod dont la version installée n'est pas celle décompilée.
    private var measuredVersions: String {
        [match.firstMod, match.secondMod].compactMap { mod -> String? in
            guard let member = match.overlap.member(mod.uniqueId) else { return nil }
            let base = "\(mod.name) \(member.measuredVersion)"
            guard match.isRemeasureNeeded(for: mod) else { return base }
            return base + " " + String(format: localization.L(L10n.PerformanceOverlaps.installedDiffers), mod.version)
        }
        .joined(separator: " · ")
    }
}

/// Dans la fiche d'un mod (onglet État) : une ligne par partenaire **actif**
/// du catalogue. Montrée aussi quand le mod lui-même est en pause — c'est
/// avant de l'activer qu'on veut savoir qu'il refera le travail d'un autre.
struct PerformanceOverlapDetailRows: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let mod: ModItem
    @AppStorage(UDKey.dismissedPerformanceOverlaps) private var dismissedRaw = ""

    /// Les recouvrements montrés pour `mod` : partenaire actif, non écarté. Le
    /// relevé de l'onglet Santé compte avec la même fonction.
    static func matches(for mod: ModItem, in mods: [ModItem], dismissedRaw: String) -> [PerformanceOverlapMatch] {
        let dismissed = PerformanceOverlapDismissals.decode(dismissedRaw)
        return PerformanceOverlapResolver.matches(in: mods, catalog: effectivePerformanceCatalog())
            .filter { match in
                guard let partner = match.partner(of: mod.folderName) else { return false }
                return partner.isEnabled && !dismissed.contains(match.overlap.key)
            }
    }

    var body: some View {
        let matches = Self.matches(for: mod, in: vm.scanStore.mods.flattenedMods, dismissedRaw: dismissedRaw)
        if !matches.isEmpty {
            VStack(alignment: .leading, spacing: AppDesign.Spacing.sm) {
                Text(localization.L(L10n.PerformanceOverlaps.title))
                    .font(AppDesign.Font.body(.semibold))
                ForEach(matches, id: \.overlap.key) { match in
                    VStack(alignment: .leading, spacing: AppDesign.Spacing.xs) {
                        HStack(spacing: AppDesign.Spacing.xs) {
                            Text(String(format: localization.L(L10n.PerformanceOverlaps.sameWorkAs),
                                        match.partner(of: mod.folderName)?.name ?? ""))
                                .font(AppDesign.Font.body(.medium))
                                .lineLimit(1).truncationMode(.middle)
                            Spacer()
                            Button(localization.L(L10n.Conflicts.dismissButton)) {
                                dismissedRaw = PerformanceOverlapDismissals.dismissing(match.overlap.key, in: dismissedRaw)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            .lineLimit(1)
                            .fixedSize()
                        }
                        PerformanceOverlapDetails(match: match, localization: localization)
                    }
                }
                Text(localization.L(L10n.PerformanceOverlaps.notAConflict))
                    .font(AppDesign.Font.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
