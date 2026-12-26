import CoreGraphics
import Foundation
import ImageIO

/// Le PNG d'une planche de mod (B6-D3) : décodé par ImageIO, puis dessiné
/// dans le même format RGBA 8 bits prémultiplié que `XnbTexture` — la
/// découpe par case et `ItemIcon.cgImage()` servent tel quel. Type pur :
/// lecture seule, rien n'est écrit.
enum PngTexture {
    /// Plafond d'une dimension, aligné sur `XnbTexture` — la plus grande
    /// planche du jeu mesurée (note C0) en reste très loin.
    private static let maxDimension = 4096

    /// La première image du PNG : dimensions et octets RGBA prémultipliés
    /// (`premultipliedLast`, `deviceRGB`). `nil` — jamais d'erreur — si le
    /// fichier est absent, illisible, sans image, ou de largeur ou hauteur 0
    /// ou > 4096 : l'objet garde alors l'icône générique. Sans fil imposé —
    /// appelé depuis le chargement des planches, hors du fil principal.
    static func read(_ url: URL) -> XnbTexture? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else { return nil }
        let width = image.width
        let height = image.height
        guard width > 0, height > 0, width <= maxDimension, height <= maxDimension else { return nil }
        var rgba = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = rgba.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: width, height: height,
                                          bitsPerComponent: 8, bytesPerRow: width * 4,
                                          space: CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return false }
            // Dessin taille pour taille : le PNG fournit l'alpha droit, le
            // contexte le prémultiplie ; l'ordre des rangées (haut d'abord)
            // est celui des planches du jeu.
            context.interpolationQuality = .none
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { return nil }
        return XnbTexture(width: width, height: height, rgba: rgba)
    }
}
