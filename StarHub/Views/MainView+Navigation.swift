import SwiftUI

extension Notification.Name {
    static let jumpToMod = Notification.Name("jumpToMod")
}

extension MainView {
    /// Le magasin de navigation, sans repasser par `vm` à chaque lecture
    /// (le cliquet compte chaque `vm`).
    var navigation: NavigationStore { vm.navigationStore }
}
