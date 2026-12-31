import SwiftUI

struct DuplicateSaveSheet: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let save: SaveGameInfo
    @Environment(\.dismiss) var dismiss

    @State private var newFarm: String
    @State private var newName: String

    init(vm: StarHubViewModel, localization: LocalizationStore, save: SaveGameInfo) {
        self.localization = localization
        self.vm = vm
        self.save = save
        _newFarm = State(initialValue: "\(save.farmName) \(localization.L(L10n.Saves.duplicateDefaultSuffix))")
        _newName = State(initialValue: save.playerName)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(localization.L(L10n.Saves.duplicateTitle))
                    .font(.headline)
                Spacer()
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
            Divider()

            Form {
                TextField(localization.L(L10n.Saves.newFarmName), text: $newFarm)
                TextField(localization.L(L10n.Saves.newCharacterName), text: $newName)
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

                Button(localization.L(L10n.Saves.duplicate)) {
                    Task {
                        if await vm.duplicateSave(info: save, newName: newName, newFarm: newFarm) {
                            dismiss()
                        }
                    }
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
                .disabled(vm.isSaveOperationRunning)
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
        }
        .frame(width: 420, height: 220)
    }
}

struct BranchBackupSheet: View {
    var vm: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    let backup: SaveBackup
    @Environment(\.dismiss) var dismiss

    @State private var newFarm: String
    @State private var newName: String

    init(vm: StarHubViewModel, localization: LocalizationStore, backup: SaveBackup) {
        self.localization = localization
        self.vm = vm
        self.backup = backup

        let saveGameInfoURL = backup.folderPath.appendingPathComponent("SaveGameInfo")
        let xmlContent = try? String(contentsOf: saveGameInfoURL, encoding: .utf8)

        let parsedFarm = Self.extractXMLTag("farmName", from: xmlContent)
            ?? localization.L(L10n.Saves.branchDefaultFarm)
        let fallbackPlayer = backup.saveFolder.split(separator: "_").first.map(String.init)
            ?? backup.saveFolder
        let parsedPlayer = Self.extractXMLTag("name", from: xmlContent) ?? fallbackPlayer

        _newFarm = State(initialValue: "\(parsedFarm) \(localization.L(L10n.Saves.branchDefaultSuffix))")
        _newName = State(initialValue: parsedPlayer)
    }

    private static func extractXMLTag(_ tag: String, from content: String?) -> String? {
        guard let content else { return nil }
        let pattern = "<\(tag)>([^<]+)</\(tag)>"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []),
              let match = regex.firstMatch(in: content, options: [],
                                           range: NSRange(content.startIndex..<content.endIndex, in: content)),
              let range = Range(match.range(at: 1), in: content) else { return nil }
        let value = String(content[range]).trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(localization.L(L10n.Saves.branchTitle))
                    .font(.headline)
                Spacer()
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
            Divider()

            Form {
                TextField(localization.L(L10n.Saves.newFarmName), text: $newFarm)
                TextField(localization.L(L10n.Saves.newCharacterName), text: $newName)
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

                Button(localization.L(L10n.Saves.branch)) {
                    Task {
                        if await vm.branchFromBackup(backup: backup, newName: newName, newFarm: newFarm) {
                            dismiss()
                        }
                    }
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
                .disabled(vm.isSaveOperationRunning)
            }
            .padding(.horizontal, AppDesign.Spacing.xl)
            .padding(.vertical, AppDesign.Spacing.md)
            .background(.bar)
        }
        .frame(width: 420, height: 220)
    }
}
