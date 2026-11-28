import SwiftUI

struct AppExtensionsSettingsSection: View {
    var viewModel: StarHubTHViewModel
    @ObservedObject var localization: LocalizationStore
    @Environment(\.openWindow) private var openWindow
    @State private var probeFailure: String?

    var body: some View {
        Section(localization.L(L10n.AppExtensions.groupRequired)) {
            ForEach(AppExtension.catalog.filter { $0.group == .requiredByApp }, id: \.uniqueId) { ext in
                extensionRow(ext)
            }
        }

        Section(localization.L(L10n.AppExtensions.groupCommon)) {
            ForEach(AppExtension.catalog.filter { $0.group == .common }, id: \.uniqueId) { ext in
                extensionRow(ext)
            }
            toolRow(
                title: localization.L(L10n.Home.toolUnar),
                installed: viewModel.unarInstalled,
                tooltip: localization.L(L10n.Home.toolUnarTooltip),
                installCommand: "brew install unar"
            )
            toolRow(
                title: localization.L(L10n.Home.toolSevenZip),
                installed: viewModel.sevenZipInstalled,
                tooltip: localization.L(L10n.Home.toolSevenZipTooltip),
                installCommand: "brew install sevenzip"
            )
        }
    }

    private func extensionRow(_ ext: AppExtension) -> some View {
        let presence = ext.presence(in: viewModel.mods)
        return LabeledContent {
            HStack(spacing: 8) {
                if let folder = presence.folderName {
                    Button(localization.L(L10n.Mods.openDetails)) {
                        viewModel.navigationStore.openReportDetail(for: folder, door: .extensionSettings)
                        openWindow(id: AppWindowID.main)
                    }
                    .controlSize(.small)
                }
                action(ext, presence: presence)
            }
        } label: {
            HStack(spacing: 6) {
                Text(ext.name)
                statusBadge(presence)
            }
            Text(localization.L(ext.purposeKey))
            if ext.source == .app, let probeFailure {
                Text(probeFailure)
                    .foregroundStyle(AppDesign.Color.error)
            }
        }
    }

    private func statusBadge(_ presence: ModPresence) -> some View {
        let (key, glyph, tint): (String, String, Color) = switch presence {
        case .enabled: (L10n.AppExtensions.statusEnabled, "checkmark.circle.fill", AppDesign.Color.installed)
        case .paused:  (L10n.AppExtensions.statusPaused, "minus.circle.fill", AppDesign.Color.warning)
        case .absent:  (L10n.AppExtensions.statusAbsent, AppDesign.Status.error.symbol, AppDesign.Color.error)
        }
        let version = switch presence {
        case .enabled(_, let v), .paused(_, let v): v.isEmpty ? "" : " v\(v)"
        case .absent: ""
        }
        return Label(localization.L(key) + version, systemImage: glyph)
            .font(.caption)
            .foregroundStyle(tint)
    }

    private func toolRow(title: String, installed: Bool, tooltip: String, installCommand: String) -> some View {
        LabeledContent {
            if installed {
                Label(localization.L(L10n.AppExtensions.statusEnabled), systemImage: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(AppDesign.Color.installed)
            } else {
                Text(installCommand)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
        } label: {
            Text(title)
            Text(tooltip)
        }
    }

    @ViewBuilder
    private func action(_ ext: AppExtension, presence: ModPresence) -> some View {
        switch ext.source {
        case .nexus:
            if let url = ext.installURL {
                Button(localization.L(presence == .absent ? L10n.AppExtensions.install
                                                           : L10n.AppExtensions.nexusPage)) {
                    NSWorkspace.shared.open(url)
                }
                .controlSize(.small)
                .help(url.absoluteString)
            }
        case .smapi:
            if presence == .absent {
                Button(localization.L(L10n.AppExtensions.reinstallSmapi)) {
                    viewModel.navigationStore.pendingSettingsSection = .smapi
                }
                .controlSize(.small)
            }
        case .app:
            let bundled = ProbeBundle.bundledFolder(resourcesURL: Bundle.main.resourceURL)
                .flatMap(ProbeBundle.version(ofFolder:))
            switch ProbeBundle.action(bundled: bundled, presence: presence) {
            case .install:
                Button(localization.L(L10n.AppExtensions.install)) { installProbe() }
                    .controlSize(.small)
            case .update:
                Button(localization.L(L10n.AppExtensions.update)) { installProbe() }
                    .controlSize(.small)
            case .unavailable, .upToDate, .newerInstalled:
                EmptyView()
            }
        }
    }

    private func installProbe() {
        guard !viewModel.isGameRunning() else {
            probeFailure = localization.L(L10n.Performance.gameRunning)
            return
        }
        do {
            try ProbeBundle.installBundled(
                resourcesURL: Bundle.main.resourceURL,
                gameDir: viewModel.gameDir,
                mods: viewModel.mods
            )
            probeFailure = nil
            Task { await viewModel.rescanInBackground(includeRepair: false) }
        } catch ProbeBundle.InstallError.noGameFolder {
            probeFailure = localization.L(L10n.Settings.gameDirNotSet)
        } catch {
            probeFailure = String(
                format: localization.L(L10n.Performance.probeInstallFailed),
                error is ProbeBundle.InstallError ? ProbeBundle.folderName : error.localizedDescription
            )
        }
    }
}
