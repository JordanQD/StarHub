import Foundation

/// Lit le corps `Texture2DReader` d'un `.xnb` : format de surface, largeur,
/// hauteur, puis les octets RGBA du premier mip — les mips suivants, s'il y
/// en a, restent non lus. Un seul format accepté, `SurfaceFormat.Color`
/// (0), alpha prémultiplié (mesuré sur les planches du jeu, note C0) ;
/// tout autre format (DXT des mods) est signalé par une erreur nommée,
/// jamais lu à moitié.
public struct XnbTexture: Sendable, Equatable {
    public let width: Int
    public let height: Int
    public let rgba: [UInt8]

    public enum XnbTextureError: Error, Equatable, Sendable {
        /// Le reader racine n'est pas un `Texture2DReader` (nom tel qu'écrit).
        case notTexture(String)
        /// `SurfaceFormat` autre que `Color` (0).
        case unsupportedFormat(Int32)
        /// Largeur ou hauteur nulle ou > 4096, aucun mip, ou taille annoncée
        /// ≠ largeur × hauteur × 4.
        case badSize
    }

    /// Plafond d'une dimension — la plus grande planche du jeu mesurée
    /// (note C0) en reste très loin (624 px). Interne (revue B6-D) :
    /// `PngTexture` l'applique aussi aux planches des mods — un seul
    /// plafond, une seule constante.
    static let maxDimension = 4096

    public static func read(_ data: Data) throws -> XnbTexture {
        let (readers, opened) = try XnbContainer.open(data)
        var cursor = opened

        let rootIndex = try cursor.vint()
        guard rootIndex >= 1, rootIndex <= readers.count else {
            throw XnbTextureError.notTexture("reader \(rootIndex) of \(readers.count)")
        }
        let rootReader = readers[rootIndex - 1]
        guard rootReader.contains("Texture2DReader") else {
            throw XnbTextureError.notTexture(rootReader)
        }

        let format = try cursor.i32LE()
        guard format == 0 else { throw XnbTextureError.unsupportedFormat(format) }

        let width = Int(try cursor.u32LE())
        let height = Int(try cursor.u32LE())
        let mips = Int(try cursor.u32LE())       // mips déclarés — seul le premier est lu
        let size = Int(try cursor.u32LE())

        guard width > 0, height > 0, width <= maxDimension, height <= maxDimension,
              mips >= 1, size == width * height * 4 else {
            throw XnbTextureError.badSize
        }

        return XnbTexture(width: width, height: height, rgba: try cursor.take(size))
    }
}
