import SwiftUI

/// B6-C3 — l'icône du jeu d'un objet du sac ou d'un coffre : cadre fixe
/// 32×32 pt pour que les rangées restent alignées, pixelisée
/// (`interpolation(.none)`) et centrée dans son cadre (un gros objet 16×32
/// y tient entier). Purement décorative : cachée à l'accessibilité, aucun
/// texte. `nil` : l'espace de l'icône reste, rien ne s'affiche — le nom
/// seul, comme avant.
struct ItemIconView: View {
    let image: CGImage?

    var body: some View {
        Group {
            if let image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .interpolation(.none)
                    .scaledToFit()
            }
        }
        .frame(width: 32, height: 32)
        .accessibilityHidden(true)
    }
}
