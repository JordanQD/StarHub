import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import StarHubTHCore

/// Le lecteur de PNG des planches de mods (B6-D3) : PNG fabriqués par
/// `CGImageDestination` — aucune donnée de jeu ni de mod dans le dépôt.
struct PngTextureTests {
    /// Un PNG écrit par ImageIO depuis des octets RGBA prémultipliés
    /// (`premultipliedLast`, `deviceRGB` — le format que livre `XnbTexture`) :
    /// le fichier garde l'alpha droit, comme les PNG des packs.
    static func writePng(_ rgba: [UInt8], width: Int, height: Int) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString).appendingPathComponent("sheet.png")
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        guard rgba.count == width * height * 4,
              let provider = CGDataProvider(data: Data(rgba) as CFData),
              let image = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
                                  bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                                  provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent),
              let destination = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)
        else {
            throw NSError(domain: "PngTextureTests", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "PNG non fabriqué"])
        }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else {
            throw NSError(domain: "PngTextureTests", code: 2,
                          userInfo: [NSLocalizedDescriptionKey: "PNG non écrit"])
        }
        return url
    }

    @Test func aPngBecomesPremultipliedRgba() throws {
        // Rouge opaque + blanc alpha 128 : le fichier garde l'alpha droit, la
        // lecture rend l'alpha prémultiplié — le format que `XnbTexture` livre
        // et que `ItemIcon.cgImage()` attend.
        let url = try Self.writePng([255, 0, 0, 255, 128, 128, 128, 128], width: 2, height: 1)
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let texture = PngTexture.read(url)
        #expect(texture?.width == 2)
        #expect(texture?.height == 1)
        let rgba = try #require(texture?.rgba, "PNG non lu")
        // Prémultiplié, à l'arrondi près : blanc alpha 128 → 128 partout.
        let expected = [255, 0, 0, 255, 128, 128, 128, 128]
        for (index, byte) in expected.enumerated() {
            #expect(abs(Int(rgba[index]) - byte) <= 1, "octet \(index) : \(rgba[index]) au lieu de \(byte)")
        }
    }

    @Test func aBrokenPngGivesNoIcon() throws {
        // Du texte renommé `.png`, un fichier vide, un PNG démesuré, un
        // fichier absent : `nil`, jamais d'erreur — l'objet reste sans icône.
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        try Data("not a png".utf8).write(to: dir.appendingPathComponent("text.png"))
        #expect(PngTexture.read(dir.appendingPathComponent("text.png")) == nil)
        try Data().write(to: dir.appendingPathComponent("empty.png"))
        #expect(PngTexture.read(dir.appendingPathComponent("empty.png")) == nil)
        // 4097 px : au-dessus du plafond d'`XnbTexture`.
        let huge = try Self.writePng([UInt8](repeating: 0, count: 4097 * 4), width: 4097, height: 1)
        #expect(PngTexture.read(huge) == nil)
        #expect(PngTexture.read(dir.appendingPathComponent("gone.png")) == nil)
    }
}
