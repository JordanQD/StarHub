import SwiftUI

struct SettingsAppInfoSection: View {
    var vm: StarHubTHViewModel
    @ObservedObject var localization: LocalizationStore
    @State private var showsChangelog = false

    var body: some View {
        Section(localization.L(L10n.Home.appInfo)) {
            LabeledContent(localization.L(L10n.Main.appChangelog)) {
                HStack(spacing: 10) {
                    Text(String(format: localization.L(L10n.Settings.appVersion), currentAppVersion))
                        .foregroundStyle(.secondary)
                    Button(localization.L(L10n.Main.appChangelog)) {
                        showsChangelog = true
                    }
                    .controlSize(.small)
                }
            }

            LabeledContent(localization.L(L10n.Home.developer)) {
                Text("AppleBoiy · mrbabilo")
                    .foregroundStyle(.secondary)
            }

            LabeledContent {
                HStack(spacing: 8) {
                    if vm.releaseCheckInFlight {
                        ProgressView().controlSize(.small)
                    }
                    Button(localization.L(L10n.Settings.appCheckUpdates)) {
                        vm.checkForAppRelease(bypassThrottle: true)
                    }
                    .disabled(vm.releaseCheckInFlight)
                }
            } label: {
                if vm.releaseCheckInFlight {
                    Text(localization.L(L10n.Settings.appChecking))
                } else if let known = vm.lastKnownRelease,
                          NexusUpdateChecker.compare(known.tagName, currentAppVersion) == .orderedDescending {
                    Text(String(format: localization.L(L10n.Settings.appUpdateAvailableState), known.tagName))
                        .foregroundStyle(.orange)
                } else {
                    Text(localization.L(L10n.Settings.appUpToDate))
                }
                if let failure = vm.releaseCheckFailedMessage {
                    Text(failure)
                        .foregroundStyle(.red)
                }
            }
        }
        .sheet(isPresented: $showsChangelog) {
            AppChangelogView(localization: localization)
        }
    }

    private var currentAppVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }
}

struct SettingsSupportSection: View {
    @ObservedObject var localization: LocalizationStore
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openURL) private var openURL
    @State private var showsShortcuts = false

    var body: some View {
        Section(localization.L(L10n.Settings.support)) {
            LabeledContent(localization.L(L10n.Shortcuts.title)) {
                Button(localization.L(L10n.Mods.openDetails)) {
                    showsShortcuts = true
                }
                .controlSize(.small)
            }

            LabeledContent(localization.L(L10n.Onboarding.settingsCard)) {
                Button(localization.L(L10n.Mods.openDetails)) {
                    UserDefaults.standard.set(false, forKey: UDKey.onboardingCompleted)
                    openWindow(id: AppWindowID.main)
                }
                .controlSize(.small)
            }

            LabeledContent(localization.L(L10n.Help.reportBug)) {
                Link(destination: BugReportLink.current) {
                    Label(localization.L(L10n.Help.reportBug), systemImage: "arrow.up.right")
                }
                .font(.callout)
            }
        }
        .sheet(isPresented: $showsShortcuts) {
            ShortcutsHelpView(localization: localization)
        }
    }
}
