import SwiftUI
import AppKit

extension KeybindReportSection {
    /// C4-T13 — le rapport en Markdown daté, là où l'utilisateur le veut :
    /// panneau d'enregistrement, écriture atomique, échec au journal.
    static func exportReport(_ report: KeybindScanner.KeybindReport, vm: StarHubViewModel) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.plainText]
        panel.nameFieldStringValue = "starhub-keybinds-\(DateFormatter.posixStamp()).md"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let text = KeybindReportExport.markdown(report: report, generatedAt: Date())
        do {
            try text.write(to: url, atomically: true, encoding: .utf8)
            vm.log("Keybind report exported: \(url.lastPathComponent)", level: .info)
            vm.showToast(message: url.lastPathComponent, symbol: "square.and.arrow.up", tint: AppDesign.Color.success)
        } catch {
            vm.log("Failed to export keybind report: \(error.localizedDescription)", level: .warning)
            vm.showToast(message: error.localizedDescription, symbol: "exclamationmark.triangle.fill", tint: AppDesign.Color.error)
        }
    }

    func exportReport(_ report: KeybindScanner.KeybindReport) {
        Self.exportReport(report, vm: vm)
    }
}
