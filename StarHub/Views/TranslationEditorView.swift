import SwiftUI

/// Native right-inspector editor for a single translation key: read-only English
/// source (with selectable-text fragment translation), editable target text,
/// clickable token & glossary chips, AI pre-translation, and token validation.
struct TranslationEditorView: View {
    var viewModel: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let mod: ModItem
    let locale: String
    let row: TranslationCoverage.DiffRow
    let previous: TranslationCoverage.DiffRow?
    let next: TranslationCoverage.DiffRow?
    let onNavigate: (TranslationCoverage.DiffRow) -> Void
    let onSaved: () -> Void

    @State private var draft: String = ""
    @State private var blocked: [TranslationTokenCheck.Mismatch] = []
    @State private var isPreTranslating = false
    @State private var glossaryMatches: [GlossaryEntry] = []
    @State private var failureMessage: TranslationEditorNotice?
    @State private var pendingNavigation: TranslationCoverage.DiffRow?
    @State private var sourceSelection = ""
    @State private var fragmentProposal: String?
    @State private var isTranslatingFragment = false

    private var hasUnsavedChanges: Bool { draft != row.french }

    private var sourceTokens: [String] {
        Array(Set(TranslationTokenCheck.extract(row.english))).sorted()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppDesign.Spacing.md) {
                // Key header + prev/next navigation
                HStack(alignment: .firstTextBaseline, spacing: AppDesign.Spacing.xs) {
                    Image(systemName: DiffStateStyle.glyph(row.state))
                        .font(.caption)
                        .foregroundStyle(DiffStateStyle.tint(row.state))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(row.key)
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                            .foregroundStyle(.primary)
                            .textSelection(.enabled)
                        if let component = row.component {
                            Text(component)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer(minLength: 4)
                    HStack(spacing: 4) {
                        Button { navigate(to: previous) } label: {
                            Image(systemName: "chevron.up")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .disabled(previous == nil)
                        .help(localization.L(L10n.Mods.translationEditorPrevious))

                        Button { navigate(to: next) } label: {
                            Image(systemName: "chevron.down")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .disabled(next == nil)
                        .help(localization.L(L10n.Mods.translationEditorNext))
                    }
                }

                Divider()

                // English Source
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(localization.L(L10n.Mods.translationEditorSource))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Spacer()
                        if !sourceSelection.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isTranslatingFragment {
                            Button {
                                Task { await translateSelection() }
                            } label: {
                                if isTranslatingFragment {
                                    ProgressView().controlSize(.small)
                                } else {
                                    Text(localization.L(L10n.Mods.translationEditorTranslateSelection))
                                }
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            .disabled(isTranslatingFragment)
                        }
                    }

                    SelectableTextView(
                        text: row.english,
                        selection: $sourceSelection,
                        actionTitle: localization.L(L10n.Mods.translationEditorTranslateSelectionMenu),
                        action: { Task { await translateSelection() } })
                        .frame(maxWidth: .infinity)
                        .frame(height: 84)
                        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 6, style: .continuous))

                    if let previous = row.previousEnglish {
                        Text(String(format: localization.L(L10n.Mods.diffPreviousEnglish), previous))
                            .font(.caption)
                            .strikethrough()
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }

                    if let proposal = fragmentProposal, !isTranslatingFragment {
                        Button { draft += proposal } label: {
                            Label(proposal, systemImage: "plus.circle")
                                .font(.caption)
                                .lineLimit(2)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.accentColor.opacity(0.14),
                                            in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .help(proposal)
                    }
                }

                // Target Translation Editor
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(localization.L(L10n.Mods.translationEditorTarget))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        if hasUnsavedChanges {
                            Circle()
                                .fill(Color.accentColor)
                                .frame(width: 6, height: 6)
                        }
                        Spacer()
                        Button {
                            Task { await preTranslate() }
                        } label: {
                            if isPreTranslating {
                                ProgressView().controlSize(.small)
                            } else {
                                Image(systemName: "wand.and.stars")
                            }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .disabled(isPreTranslating)
                        .help(isPreTranslating
                              ? localization.L(L10n.Mods.translationEditorPretranslating)
                              : localization.L(L10n.Mods.translationEditorPretranslate))

                        Button(localization.L(L10n.Mods.translationEditorKeepEnglish)) {
                            draft = row.english
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }

                    TextEditor(text: $draft)
                        .font(.body)
                        .scrollContentBackground(.hidden)
                        .padding(6)
                        .frame(minHeight: 110)
                        .background(Color(nsColor: .textBackgroundColor),
                                    in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .stroke(Color.primary.opacity(0.15), lineWidth: 1)
                        )
                }

                tokenChips
                glossaryChips
                statusNotice
            }
            .padding(AppDesign.Spacing.md)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 0) {
                Divider()
                HStack(spacing: AppDesign.Spacing.sm) {
                    Spacer()
                    if hasUnsavedChanges {
                        Button(localization.L(L10n.Saves.cancel)) {
                            draft = row.french
                            blocked = []
                            failureMessage = nil
                        }
                    }
                    if !blocked.isEmpty {
                        Button(localization.L(L10n.Mods.translationEditorSaveAnyway)) {
                            save(acceptingMismatch: true)
                        }
                    }
                    Button(localization.L(L10n.Mods.translationEditorSave)) {
                        save()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!hasUnsavedChanges)
                    .keyboardShortcut("s", modifiers: .command)
                }
                .padding(.horizontal, AppDesign.Spacing.md)
                .padding(.vertical, AppDesign.Spacing.sm)
            }
            .background(.bar)
        }
        .onAppear {
            draft = row.french
            glossaryMatches = viewModel.glossaryMatches(for: row.english, language: locale)
        }
        .onChange(of: row.id) { _, _ in
            draft = row.french
            blocked = []
            failureMessage = nil
            pendingNavigation = nil
            fragmentProposal = nil
            sourceSelection = ""
            glossaryMatches = viewModel.glossaryMatches(for: row.english, language: locale)
        }
        .onChange(of: draft) { _, _ in blocked = [] }
    }

    // MARK: - Chips & Notices

    @ViewBuilder private var tokenChips: some View {
        if !sourceTokens.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text(localization.L(L10n.Mods.translationEditorTokens))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                WrapHStack(spacing: 6, lineSpacing: 6) {
                    ForEach(sourceTokens, id: \.self) { token in
                        Button { draft += token } label: {
                            Label {
                                Text(token)
                                    .font(.system(size: 11, design: .monospaced))
                            } icon: {
                                Image(systemName: "plus")
                                    .font(.caption2.weight(.semibold))
                            }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
            }
        }
    }

    @ViewBuilder private var glossaryChips: some View {
        if !glossaryMatches.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text(localization.L(L10n.Mods.translationEditorGlossary))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                WrapHStack(spacing: 6, lineSpacing: 6) {
                    ForEach(glossaryMatches, id: \.en) { entry in
                        Button { draft += entry.fr } label: {
                            Label {
                                Text("\(entry.en) → \(entry.fr)")
                                    .font(.system(size: 11, design: .monospaced))
                            } icon: {
                                Image(systemName: "plus")
                                    .font(.caption2.weight(.semibold))
                            }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .help("\(entry.en) → \(entry.fr)")
                    }
                }
            }
        }
    }

    @ViewBuilder private var statusNotice: some View {
        if let failureMessage {
            VStack(alignment: .leading, spacing: 4) {
                Text(localization.L(L10n.Mods.translationEditorFailed))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.red)
                Text(failureMessage.text)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                if let section = failureMessage.settings {
                    SettingsLinkButton(section: section, title: localization.L(L10n.TranslationAssist.openSettings),
                                       navigation: viewModel.navigationStore)
                }
            }
            .padding(8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        } else if !blocked.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text(TranslationMismatchText.blocked(blocked, english: row.english, draft: draft, localization))
                    .font(.caption)
                    .foregroundStyle(.red)
                Text(localization.L(L10n.Mods.translationEditorMismatchHint))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        } else {
            TranslationWarningNote(english: row.english, draft: draft, localization: localization)
        }
    }

    // MARK: - Actions

    private func translateSelection() async {
        isTranslatingFragment = true
        defer { isTranslatingFragment = false }
        fragmentProposal = nil
        switch await viewModel.translateFragment(sourceSelection, inside: row.english) {
        case .proposal(let text):
            fragmentProposal = text
        case .refusedMarkers(let markers):
            failureMessage = .init(text: String(format: localization.L(L10n.Mods.translationEditorSelectionMarkers),
                                                markers.joined(separator: ", ")))
        case .noFallback:
            failureMessage = localization.notice(.noFallback)
        case .nothingSelected:
            break
        case .fallbackStopped(let stop):
            failureMessage = localization.notice(.stopped(stop))
        case .failed:
            failureMessage = .init(text: localization.L(L10n.Mods.translationEditorPretranslateFailed))
        }
    }

    private func preTranslate() async {
        guard viewModel.isTranslationAssistAvailable else {
            failureMessage = localization.notice(.noEngine)
            return
        }
        isPreTranslating = true
        defer { isPreTranslating = false }
        switch await viewModel.preTranslate(mod: mod, locale: locale, row: row) {
        case .proposal(let proposal):
            draft = proposal
        case .fallbackStopped(let stop):
            failureMessage = localization.notice(.stopped(stop))
        case .failed:
            failureMessage = .init(text: localization.L(L10n.Mods.translationEditorPretranslateFailed))
        }
    }

    private func navigate(to target: TranslationCoverage.DiffRow?) {
        guard let target else { return }
        if draft != row.french {
            failureMessage = nil
            switch viewModel.saveTranslation(mod: mod, locale: locale, row: row, value: draft) {
            case .saved:
                blocked = []
                onSaved()
            case .blocked(let mismatches):
                blocked = mismatches
                pendingNavigation = target
                return
            case .failed(let message):
                blocked = []
                failureMessage = .init(text: message)
                pendingNavigation = target
                return
            }
        }
        pendingNavigation = nil
        onNavigate(target)
    }

    private func save(acceptingMismatch: Bool = false) {
        guard draft != row.french else { return }
        failureMessage = nil
        switch viewModel.saveTranslation(mod: mod, locale: locale, row: row, value: draft,
                                         acceptingTokenMismatch: acceptingMismatch) {
        case .saved:
            blocked = []
            onSaved()
            if let target = pendingNavigation {
                pendingNavigation = nil
                onNavigate(target)
            }
        case .blocked(let mismatches):
            blocked = mismatches
        case .failed(let message):
            blocked = []
            failureMessage = .init(text: message)
        }
    }
}
