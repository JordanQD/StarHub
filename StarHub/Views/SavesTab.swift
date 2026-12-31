import SwiftUI

/// Game Saves tab: renders the unified `SavesView` table where each save
/// expands inline to reveal its branches and backup snapshots.
struct SavesTab: View {
    var viewModel: StarHubViewModel
    @ObservedObject var localization: LocalizationStore
    @Binding var currentTab: SidebarDestination

    var body: some View {
        SavesView(vm: viewModel, localization: localization, currentTab: $currentTab)
    }
}
