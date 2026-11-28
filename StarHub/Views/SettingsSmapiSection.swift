import SwiftUI

struct SettingsSmapiSection: View {
    var viewModel: StarHubTHViewModel
    @ObservedObject var localization: LocalizationStore
    @ObservedObject var smapiInstaller: SmapiInstaller
    let alerts: AlertStore
    @State private var confirmUninstall = false

    init(vm model: StarHubTHViewModel, localization: LocalizationStore, alerts: AlertStore) {
        self.viewModel = model
        self.localization = localization
        self.smapiInstaller = model.smapiInstaller
        self.alerts = alerts
    }

    var body: some View {
        Section(localization.L(L10n.Home.smapiManager)) {
            LabeledContent {
                if smapiInstaller.isInstalling {
                    ProgressView().controlSize(.small)
                } else if viewModel.smapiInstalledVersion == nil {
                    Button(localization.L(L10n.Home.installSmapi)) {
                        viewModel.installSmapi(alerts: alerts)
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button(localization.L(L10n.Home.uninstall), role: .destructive) {
                        confirmUninstall = true
                    }
                }
            } label: {
                Text(localization.L(L10n.Home.smapiStatus))
                if let version = viewModel.smapiInstalledVersion {
                    Text(String(format: localization.L(L10n.Home.smapiInstalled), version))
                } else {
                    Text(localization.L(L10n.Home.smapiNotInstalled))
                }
            }

            if smapiInstaller.isInstalling {
                VStack(alignment: .leading, spacing: 6) {
                    ProgressView(value: smapiInstaller.progress, total: 1.0)
                        .progressViewStyle(.linear)
                    Text(localization.L(smapiInstaller.statusMessage))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .confirmationDialog(localization.L(L10n.Home.uninstallConfirmTitle), isPresented: $confirmUninstall) {
            Button(localization.L(L10n.Home.uninstall), role: .destructive) {
                viewModel.uninstallSmapi(alerts: alerts)
            }
        } message: {
            Text(localization.L(L10n.Home.uninstallConfirmMessage))
        }
    }
}
