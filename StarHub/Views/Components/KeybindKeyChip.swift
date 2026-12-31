import SwiftUI

/// Une combinaison de touches dessinée comme un capuchon de clavier : ce
/// qui doit sauter aux yeux dans une collision, c'est la touche. Fond de
/// contrôle, liseré, ombre de carte (jetons existants, I-T18).
struct KeybindKeyChip: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption.monospaced().weight(.semibold))
            .lineLimit(1)
            .truncationMode(.middle)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.18), lineWidth: 0.75)
            )
    }
}
