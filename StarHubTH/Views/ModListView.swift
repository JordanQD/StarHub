import SwiftUI

// Les enums de cadrage de la liste (`ModFilter`, `FrenchTranslationScope`,
// `CategoryScope`, `ModSortOrder`) vivent désormais dans
// `Models/ModListFilters.swift` : ils sont entrés dans `StarHubTHCore` pour
// se tester (F1 — voir l'en-tête de ce fichier).

struct ModListView: View {
    /// ⌘F amène ici (voir `SearchFieldShortcut`).
    @FocusState var searchFocused: Bool

    var vm: StarHubTHViewModel
    @ObservedObject var localization: LocalizationStore
    /// L'onglet affiché, pour les rares endroits d'où la liste **mène
    /// ailleurs** (le badge de profil actif). Même patron que
    /// `ModProfilesView`, `UpdatesView` et `SystemAlertsView`.
    @Binding var currentTab: SidebarDestination
    /// Le cadrage de la liste, observé **à part** du ViewModel pour que taper
    /// dans la recherche ne redessine pas toute la fenêtre — voir `ModListState`.
    /// internal : lu par l'extension du panneau (P8, geste A).
    @ObservedObject var listState: ModListState

    init(vm: StarHubTHViewModel, localization: LocalizationStore, currentTab: Binding<SidebarDestination>) {
        self.localization = localization
        self.vm = vm
        self.listState = vm.modList
        self._currentTab = currentTab
    }

    /// Lecture seule du cadrage courant (recherche, filtres, tri, page). Les
    /// écritures passent par `listState.filters` en clair, pour qu'on voie au
    /// premier coup d'œil ce qui modifie un état partagé.
    /// internal : lu par l'extension du panneau (`ModListView+Filters.swift`) —
    /// `private` est file-scopé pour les extensions (P8, geste A).
    var filters: ModListFilters { listState.filters }
    /// A1-T1 — récapitulatif des dépendances requises absentes du disque.
    @State var showMissingDependencies = false
    /// La grille optionnelle du lot Mods (H-T4). Liste par défaut : 966 mods
    /// se parcourent en rangées denses. `@AppStorage` suit le patron de
    /// `discoveryHideInstalled` (`DiscoverView.swift:15`) — c'est une
    /// habitude de parcours, pas un état de session.
    enum ModsListLayout: String { case list, grid }
    @AppStorage("modsListLayout") var listLayout: ModsListLayout = .list
    @AppStorage(UDKey.modListGrouping) var groupingRaw = ModGrouping.none.rawValue   // I-T21
    /// Drives the confirmation dialog when the user picks "Enable All" or
    /// "Disable All" from the bulk-actions menu. `true` = enabling, `false`
    /// = disabling — kept as a single optional so the dialog binds cleanly.
    @State var bulkToggleTarget: Bool? = nil
    /// Puce de type active sous le cadrage « Problèmes ».
    @State private var problemKind: ModProblemKind? = nil

    /// Scopes the list to the mod the user asked to jump to, clearing anything
    /// that could filter it out, then clears the request so it fires once.
    private func consumePendingModFocus() {
        guard let modName = vm.navigationStore.pendingModFocus else { return }
        // Prefer the resolved mod's own name: SMAPI logs a display name that can
        // differ from the manifest, and the search matches on name/uniqueId.
        // The request may also carry a folder name (the guided search works in
        // those) — `ModFocusResolver` accepts either.
        let resolved = ModFocusResolver.resolve(modName, in: vm.scanStore.mods)
        listState.filters.focus(on: resolved?.name ?? modName)
        if let resolved { revealInGroups(resolved) }   // I-T21 : jamais derrière un bandeau replié
        vm.navigationStore.pendingModFocus = nil
    }

    // MARK: - Cadrage : amincissements de la règle du ViewModel
    //
    // La règle de cadrage (les cinq filtres, le tri, le scope) vit dans le
    // ViewModel — `mods(matching:)` et `scopedMods(from:scope:)` — pour que
    // la liste et la bascule en masse (« Tout activer », X57) la partagent
    // au lieu de la recopier. La vue n'en garde que des raccourcis de
    // lecture ; les facettes recomposent les prédicats **en laissant tomber
    // le leur** pour compter ce que la vue active contient.

    var filteredMods: [ModItem] { vm.mods(matching: filters) }

    /// The full ordered list of mods that should be displayed under the current
    /// scope (search + category + enabled/disabled filter). Pagination slices
    /// this list; the scope section headers (Enabled/Disabled) are derived from
    /// each page's slice.
    ///
    /// Takes `filtered` (rather than re-deriving it) so callers that already
    /// computed it once per render don't trigger the search/category/sort
    /// pass again.
    private func displayMods(from filtered: [ModItem]) -> [ModItem] {
        let scoped = vm.scopedMods(from: filtered, scope: filters.scope)
        guard filters.scope == .issues, let kind = problemKind else { return scoped }
        // La puce réduit la liste cadrée, sans recalculer le cadrage.
        return scoped.filter { problemKinds(of: $0).contains(kind) }
    }

    /// Les mods sur lesquels un menu compte ses options : ceux que la vue
    /// active contient — cadrage compris (« Tous », « Activés », « En pause »,
    /// « Problèmes ») — **moins le filtre du menu lui-même**. Sans cette
    /// exception, choisir une catégorie réduirait le menu à cette seule
    /// catégorie et on ne pourrait plus en changer.
    ///
    /// Les deux bases sortent d'un **seul** cadrage : `displayMods` fait, sous
    /// « Problèmes », un scan de dépendances par mod — c'est précisément ce que
    /// `scopeCounts` avait été écrit pour ne pas refaire à chaque évaluation.
    /// Les filtres commutant entre eux, retrancher le sien après le cadrage
    /// donne le même ensemble pour un parcours de moins.
    ///
    /// Le tri n'entre pas ici : il ne change pas quels mods sont là.
    private func facetBases() -> (category: [ModItem], translation: [ModItem]) {
        let scoped = vm.scopedMods(from: vm.scanStore.mods.filter { mod in
            vm.matchesSearch(mod, filters: filters)
                && vm.matchesConfig(mod, filters: filters)
                && vm.matchesFavorites(mod, filters: filters)
                && vm.matchesBlacklisted(mod, filters: filters)
        }, scope: filters.scope)
        return (category: scoped.filter { vm.matchesTranslation($0, filters.frenchTranslation) },
                translation: scoped.filter { vm.matchesCategory($0, filters: filters) })
    }

    /// Categories actually present among the currently installed mods, sorted
    /// alphabetically by localized name. Drives the category-picker menu so the
    /// user never sees an empty scope. Computed from the *effective* category
    /// of every mod (manual override wins over the API-fetched category), so
    /// user-categorized mods appear in the picker as soon as they're pinned.
    private func availableCategories(from base: [ModItem]) -> [(category: NexusCategory, count: Int)] {
        var counts: [Int: Int] = [:]
        // Counts must be derived the exact same way the `.category` filter
        // branch resolves a mod (`vm.category(for: mod)` on the top-level
        // mod, which already resolves a group to its dominant child
        // category) — counting each child's own category individually (as
        // this used to) could show a non-zero count for a category that,
        // once selected, filters nothing in because it's a group's minority
        // category rather than its dominant one.
        for mod in base {
            if let cid = vm.category(for: mod)?.id { counts[cid, default: 0] += 1 }
        }
        return NexusCategory.all
            .filter { counts[$0.id] != nil }
            .map { ($0, counts[$0.id] ?? 0) }
            .sorted { $0.category.localizedName(localization.L)
                .localizedCaseInsensitiveCompare($1.category.localizedName(localization.L)) == .orderedAscending }
    }

    /// (tag key, localized label, count) for top-level mods with no Nexus
    /// category and a non-"Other" inferred tag — the offline fallback buckets.
    private func inferredTagBuckets(from base: [ModItem]) -> [(tag: String, label: String, count: Int)] {
        var counts: [String: Int] = [:]
        for mod in base where vm.category(for: mod) == nil {
            let tag = vm.inferredTagKey(for: mod)
            if tag != "Other" { counts[tag, default: 0] += 1 }
        }
        return counts.map { (tag: $0.key, label: localization.L(L10n.ModTag.key(for: $0.key)), count: $0.value) }
            .sorted { $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending }
    }

    /// Count of top-level mods (standalone mods + whole packs) with no
    /// category assigned AND an inferred tag of "Other" — matching the
    /// `.uncategorized` filter case above (mods with a more specific inferred
    /// tag are counted in `inferredTagBuckets` instead). Drives the
    /// "No Category (N)" menu entry and its visibility.
    private func uncategorizedCount(from base: [ModItem]) -> Int {
        base.filter { vm.category(for: $0) == nil && vm.inferredTagKey(for: $0) == "Other" }.count
    }

    /// Counts for every scope filter, in one pass over `filtered` — the
    /// `.issues` dependency scan is not redone per Picker label.
    /// `issues` et `updates` appliquent les verdicts de `ModListScoping.scoped`
    /// — voir son commentaire pour ce que « en pause » y change.
    private func scopeCounts(for filtered: [ModItem])
    -> (all: Int, enabled: Int, disabled: Int, issues: Int, updates: Int) {
        var enabled = 0, disabled = 0, issues = 0, updates = 0
        let pending = PendingModUpdates.current(vm) // même index que le filtre
        for mod in filtered {
            if mod.isEnabled { enabled += 1 } else { disabled += 1 }
            if vm.matchesSelfOrAnyChild(mod, { vm.hasIssues($0) }) { issues += 1 }
            if pending.pending(for: mod) != nil { updates += 1 }
        }
        return (filtered.count, enabled, disabled, issues, updates)
    }

    /// Le titre de la section courante, partagé par la liste et la grille :
    /// le scope actif se lit de la même façon dans les deux (P2).
    private var scopeSectionTitle: String {
        switch filters.scope {
        case .all: return localization.L(L10n.Mods.filterAll)
        case .enabled: return localization.L(L10n.Mods.enabled)
        case .disabled: return localization.L(L10n.Mods.disabled)
        case .issues: return localization.L(L10n.Mods.filterIssues)
        case .updates: return localization.L(L10n.Mods.filterUpdates)
        }
    }

    /// Les attributs que la carte porte — les mêmes que la rangée de la
    /// liste, dans le même ordre : anomalie, note, config gardée par le
    /// profil. Sur la carte ils ne s'ouvrent pas au clic (celui-ci mène à la
    /// fiche, qui les détaille) ; leur infobulle porte le texte entier.
    func gridAttributes(for mod: ModItem) -> [CardAttribute] {
        var attributes: [CardAttribute] = []
        // La marque de la sonde d'abord : même famille visuelle que la
        // capsule de la rangée, sur la carte.
        if mod.isStarHubProbe {
            attributes.append(CardAttribute(id: "probe",
                                            systemImage: "gauge.with.dots.needle.67percent",
                                            tint: AppDesign.Color.accent,
                                            help: localization.L(L10n.Mods.probeBadgeHelp)))
        }
        if let anomaly = vm.anomaly(for: mod) {
            attributes.append(CardAttribute(id: "anomaly",
                                            systemImage: "exclamationmark.triangle.fill",
                                            tint: anomaly.severity == .error ? AppDesign.Color.error : AppDesign.Color.warning,
                                            help: anomalyReasons(anomaly, vm: vm)))
        }
        if let pending = PendingModUpdates.current(vm).pending(for: mod) { attributes.append(CardAttribute( // I-T13
            id: "update", systemImage: "arrow.up.circle.fill", tint: AppDesign.Color.info,
            help: String(format: localization.L(L10n.Updates.availableVersion), pending.availableVersion))) }
        if let note = vm.modNote(for: mod) {
            attributes.append(CardAttribute(id: "note", systemImage: "note.text", help: note))
        }
        if vm.isProfileConfigManaged(mod) {
            // Même glyphe que la rangée (voir `profileConfigSlot`) : des
            // curseurs à 10 pt s'y lisaient comme une note.
            attributes.append(CardAttribute(id: "profileConfig",
                                            systemImage: "gearshape",
                                            help: localization.L(L10n.Mods.profileConfigBadge)))
        }
        return attributes
    }

    /// L'adresse de la capture Nexus déjà en cache pour ce mod — celle que la
    /// fiche affiche (`nexusCachedExtras`, persisté : 769 de ses 791 entrées
    /// en portent une). Aucun réseau de plus n'est demandé ici : seules les
    /// cartes visibles chargent leur image, et `CachedAsyncImage` la garde
    /// (`NSCache` borné à 400 images / 128 Mo).
    ///
    /// L'identifiant passe par `sharedNexusId` : un pack **à plat** n'hérite
    /// pas de la capture de son premier composant.
    func gridPictureURL(for mod: ModItem) -> String? {
        // La sonde porte la couverture de l'app (celle du splash) : elle
        // n'a pas de page Nexus à illustrer sa carte.
        if mod.isStarHubProbe,
           let local = Bundle.main.url(forResource: "nexus_cover_final", withExtension: "png") {
            return local.absoluteString
        }
        guard let id = ModGridCardValues.sharedNexusId(of: mod, effectiveId: {
            vm.effectiveNexusModId(for: $0)
        }) else { return nil }
        return vm.nexusModExtras[id]?.pictureUrl
    }

    var body: some View {
        // Compute the expensive derived data once per render instead of
        // re-evaluating the search/category/sort pass (and everything
        // downstream of it) on every Picker label and list access.
        let filtered = filteredMods
        let counts = scopeCounts(for: filtered)
        // Un seul cadrage par rendu pour les quatre facettes : chacune le
        // refaisait, et le rendu suit la frappe dans la recherche.
        let facets = facetBases()
        let categories = availableCategories(from: facets.category)
        let uncatCount = uncategorizedCount(from: facets.category)
        let tagBuckets = inferredTagBuckets(from: facets.category)
        let translationCounts = frenchTranslationCounts(from: facets.translation)
        let impactCounts = impactFilterCounts()
        let scoped = vm.scopedMods(from: filtered, scope: filters.scope)
        let display = displayMods(from: filtered)
        let layout = groupedLayout(display)   // I-T21 : sections vides hors « Regrouper par »
        // L'instantané que le pager de la fiche lira (H-T4b) : le cadrage
        // ordonné **complet**, sections repliées exclues.
        let displayIds = layout.navigable.map(\.folderName)
        VStack(spacing: 0) {

            // ── Sticky header ────────────────────────────────────────────
            // Toolbar fixed above the scrolling list, as in LogsView.
            listHeader(counts: counts, display: display, categories: categories,
                       uncatCount: uncatCount, tagBuckets: tagBuckets,
                       translationCounts: translationCounts,
                       impactCounts: impactCounts)
            if filters.scope == .issues, !scoped.isEmpty {
                ProblemKindChips(counts: problemKindCounts(in: scoped),
                                 selection: $problemKind, L: localization.L)
                    .padding(.horizontal, AppDesign.Spacing.xl)
                    .padding(.vertical, AppDesign.Spacing.xs)
                    .background(Color(nsColor: .controlBackgroundColor))
            }

            Divider()

            // ── Scrollable list — ↑ ↓ Début Fin Entrée (ModListView+Keyboard) ──
            ScrollViewReader { proxy in BackToTopScrollView(localization, animated: false) {
                VStack(alignment: .leading, spacing: AppDesign.Spacing.xxl) {
                    if filtered.isEmpty {
                        if vm.scanStore.mods.isEmpty {
                            // Première utilisation : zone de drop XXL
                            EmptyStateDropZone(vm: vm, localization: localization, onInstall: { navigation.showsInstallSheet = true })
                                .padding(.top, 40)
                        } else {
                            ModListFilteredEmptyState(cause: filters.emptyCause,
                                                      filters: filters,
                                                      localization: localization) {
                                listState.filters.clearFiltering()
                                problemKind = nil
                            }
                        }
                    } else if display.isEmpty {
                        ModListFilteredEmptyState(cause: problemKind == nil ? filters.emptyCause : .combined,
                                                  filters: filters,
                                                  localization: localization) {
                            listState.filters.clearFiltering()
                            problemKind = nil
                        }
                    } else {
                        // Liste continue paresseuse : les lignes ne se créent qu'à
                        // l'écran (voir `ModContinuousList`). Une seule section sous
                        // « Tous » : la couper en Activés / En pause imposait un
                        // ordre que le tri choisi n'avait pas demandé.
                        ModContinuousList(display: display, sections: layout.sections, plainTitle: scopeSectionTitle,
                                          layout: listLayout, viewModel: vm, localization: localization,
                                          listState: listState, onToggleCollapse: toggleCollapse) { modGridCard($0) }
                    }
                }
                .padding(.horizontal, AppDesign.Spacing.xl)
                .padding(.top, AppDesign.Spacing.lg)
            }
            .focusable().focusEffectDisabled()
            .onKeyPress(keys: Self.navigationKeys) { handleListKey($0, display: layout.navigable, proxy: proxy) } }
            if listLayout == .list { ModListSelectionBar(viewModel: vm, localization: localization, listState: listState, order: displayIds) }
            // ── Pied fixe : le compte, sans pages ────────────────────────
            if !filtered.isEmpty && !display.isEmpty {
                Divider()
                listStatusBar(total: layout.navigable.count, paused: layout.navigable.filter { !$0.isEnabled }.count)
            }
        }
        .background(Color(nsColor: .controlBackgroundColor))
        .onChange(of: filters.scope) { _, _ in problemKind = nil }
        .sheet(item: $listState.groupNameRequest) { ModGroupNameSheet(request: $0, viewModel: viewModel, localization: localization) }
        // Clicking a mod name in the logs must land on that mod, not on the full
        // list. `selectedModID` alone only tints the row — with filters and
        // pagination the mod may not even be on the visible page — so scope the
        // list to it and clear anything that could filter it out.
        // A jump request can arrive before this view exists (from the Logs tab),
        // so it's read on appear as well as while already on screen.
        .onAppear { consumePendingModFocus() }
        .onChange(of: vm.navigationStore.pendingModFocus) { _, _ in consumePendingModFocus() }
        // Publier l'instantané du cadrage au patrimoine commun : la fiche
        // (qui s'exclut de la liste dans MainView) y lira l'ordre de son
        // pager. Non publié sur ModListState — voir là-bas le pourquoi.
        .onAppear { vm.modList.displayOrder = displayIds }
        .task { await loadNexusStats() }
        .onChange(of: displayIds) { _, order in vm.modList.displayOrder = order }
        // D5-C — l'historique de la sonde ne se relit sinon qu'à la fermeture
        // du jeu : première lecture à l'apparition de la liste, en fond.
        .task { await vm.modImpactStore.reloadIfIdle(mods: vm.mods, gameRunning: vm.isGameRunning(), gameDir: vm.gameDir) }
        .sheet(isPresented: $showMissingDependencies) {
            MissingDependenciesSheet(vm: vm, localization: localization,
                                     isPresented: $showMissingDependencies)
        }
        .confirmationDialog(
            bulkToggleTarget == true
                ? localization.L(L10n.Mods.enableAllConfirm)
                : localization.L(L10n.Mods.disableAllConfirm),
            isPresented: Binding(
                get: { bulkToggleTarget != nil },
                set: { if !$0 { bulkToggleTarget = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button(bulkToggleTarget == true
                   ? localization.L(L10n.Mods.enableAll)
                   : localization.L(L10n.Mods.disableAll),
                   role: .destructive) {
                if let target = bulkToggleTarget {
                    vm.toggleAllMods(enable: target)
                }
                bulkToggleTarget = nil
            }
            Button(localization.L(L10n.Saves.cancel), role: .cancel) {
                bulkToggleTarget = nil
            }
        } message: {
            // Le compte dit la portée réelle — celle du cadrage courant, pas
            // du parc entier (X57). C'est lui qui rend « Tout » lisible :
            // filtrer sur une catégorie puis « Tout désactiver » annonce les
            // mods de cette catégorie, tous confondus sinon.
            let enable = bulkToggleTarget ?? true, kept = display.bulkToggleKept(enable: enable)
            let base = String(format: localization.L(enable ? L10n.Mods.enableAllMessage : L10n.Mods.disableAllMessage),
                              display.bulkToggleTargets(enable: enable).count)
            Text(kept.isEmpty ? base : base + "\n\n" + String(format: localization.L(L10n.Mods.disableAllKeptSmapi),
                                                               kept.map(\.name).joined(separator: ", ")))
        }
    }

    /// Le pied de la liste continue : le compte du cadrage, dont les mods en
    /// pause — la liste n'a plus de pages pour le dire.
    private func listStatusBar(total: Int, paused: Int) -> some View {
        Text(String(format: localization.L(L10n.Mods.listStatus), Int64(total), Int64(paused)))
            .font(AppDesign.Font.footnote).foregroundStyle(.secondary).monospacedDigit()
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.sm)
            .background(Color(nsColor: .controlBackgroundColor))
    }

    /// Dropdown choosing how the mods list is ordered. `.name` mirrors the
    /// list's default (already-alphabetical) order; `.activationOrder`
    /// sorts by `vm.modActivationTimestamps`; `.installDate` sorts by
    /// `installedFileDate` (folder mod date), most recent first.
    /// `sortItem` shows a checkmark on the currently active option so the
    /// user can see which sort is applied without scanning the chip label.
    /// Ce que pèse le cadrage courant — « 12,7 Go dans ce cadrage ».
    ///
    /// C'est ce qui rend le tri par poids utilisable comme un outil : cadrer
    /// sur les mods en pause et lire le total répond à « combien y a-t-il à
    /// récupérer », sans additionner les lignes soi-même. Sur le parc réel,
    /// ce cadrage-là annonce 12,71 Go.
    ///
    /// Placé dans la barre d'outils et non dans le pied de pagination : ce
    /// dernier ne s'affiche qu'à partir de deux pages, et disparaîtrait donc
    /// juste au moment où un filtre resserré rend le total le plus parlant.
    ///
    /// Somme le cadrage **entier**, pas la page affichée. `vm.scanStore.mods` ne porte
    /// que des mods de premier niveau et des en-têtes de pack, jamais de
    /// composant : chaque ligne comptée a bien un poids à elle.
    ///
    /// Sans aucun filtre, ce total peut rester **légèrement sous** celui du
    /// pied de barre latérale, et c'est correct : le pied pèse tout ce que
    /// contient `Mods/`, la liste ne montre que les dossiers portant un
    /// `manifest.json`. Sur le parc réel l'écart vaut 60 Mo sur 16,84 Go —
    /// cinq dossiers d'outils déposés là, qui occupent bien la place sans
    /// être des mods. Les deux chiffres répondent à deux questions : ce que
    /// pèse le dossier, et ce que pèse ce qu'on regarde.
    ///
    /// Sous-titre de l'en-tête de page ; `nil` tant qu'aucun poids n'est mesuré.
    func scopeWeightText(for display: [ModItem]) -> String? {
        let total = display.compactMap { vm.sizeOnDisk(of: $0) }.reduce(Int64(0), +)
        guard total > 0 else { return nil }
        return String(format: localization.L(L10n.Mods.pageWeight),
                      ByteCountFormatter.string(fromByteCount: total, countStyle: .file))
    }
}
