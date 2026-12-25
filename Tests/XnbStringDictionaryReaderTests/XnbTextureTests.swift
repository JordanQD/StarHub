import Foundation
import Testing
@testable import StarHubTHCore

/// Le lecteur `Texture2DReader` (B6-C1) : XNB non compressés fabriqués en
/// mémoire — aucune donnée du jeu dans le dépôt — plus une lecture d'une
/// planche réelle derrière `STARDEW_CONTENT_DIR`.
struct XnbTextureTests {
    static let texture2DReaderName =
        "Microsoft.Xna.Framework.Content.Texture2DReader, Microsoft.Xna.Framework.Graphics, " +
        "Version=4.0.0.0, Culture=neutral, PublicKeyToken=842cf8be1de50553"

    /// Corps `Texture2DReader` minimal : un seul mip par défaut, aucune
    /// ressource partagée — layout mesuré par la note C0.
    static func makeTextureXnb(format: Int = 0, width: Int, height: Int, mips: Int = 1,
                               pixels: [UInt8]) -> Data {
        var body = XnbFixture.u32(format) + XnbFixture.u32(width) + XnbFixture.u32(height)
        body += XnbFixture.u32(mips)              // mips déclarés — seul le premier est lu
        body += XnbFixture.u32(pixels.count)
        body += pixels
        let content = XnbFixture.body(readers: [texture2DReaderName], entryBytes: body)
        return XnbFixture.xnb(flags: 0, content: content)
    }

    @Test func aColorTextureIsRead() throws {
        let pixels: [UInt8] = [1, 2, 3, 4, 5, 6, 7, 8]
        let file = Self.makeTextureXnb(width: 2, height: 1, pixels: pixels)
        let texture = try XnbTexture.read(file)
        #expect(texture.width == 2)
        #expect(texture.height == 1)
        #expect(texture.rgba == pixels)
    }

    @Test func aCompressedSurfaceIsRefused() {
        let file = Self.makeTextureXnb(format: 12, width: 2, height: 1, pixels: [1, 2, 3, 4, 5, 6, 7, 8])
        #expect(throws: XnbTexture.XnbTextureError.unsupportedFormat(12)) {
            _ = try XnbTexture.read(file)
        }
    }

    @Test func aWrongDataSizeIsRefused() {
        // 2×1×4 = 8 octets attendus, taille annoncée (et fournie) 7.
        let file = Self.makeTextureXnb(width: 2, height: 1, pixels: [UInt8](repeating: 0, count: 7))
        #expect(throws: XnbTexture.XnbTextureError.badSize) {
            _ = try XnbTexture.read(file)
        }
    }

    @Test func aTextureWithoutMipsIsRefused() {
        // Aucun mip déclaré : le premier mip ne peut pas exister — refusé
        // comme une taille incohérente, jamais lu à moitié.
        let file = Self.makeTextureXnb(width: 2, height: 1, mips: 0, pixels: [1, 2, 3, 4, 5, 6, 7, 8])
        #expect(throws: XnbTexture.XnbTextureError.badSize) {
            _ = try XnbTexture.read(file)
        }
    }

    @Test func anotherReaderIsNotATexture() {
        let file = XnbFixture.xnb(flags: 0, content: XnbFixture.body(
            readers: [XnbFixture.stringReaderName], entryBytes: []))
        #expect(throws: XnbTexture.XnbTextureError.notTexture(XnbFixture.stringReaderName)) {
            _ = try XnbTexture.read(file)
        }
    }

    @Test(.enabled(if: XnbGameDataTests.content != nil, "STARDEW_CONTENT_DIR absent — dossier Content du jeu"))
    func theInstalledSpringObjectsSheetIsRead() throws {
        guard let content = XnbGameDataTests.content else { return }
        let data = try Data(contentsOf: content.appendingPathComponent("Maps/springobjects.xnb"))
        let texture = try XnbTexture.read(data)
        #expect(texture.width == 384)
        #expect(texture.height == 624)
        #expect(texture.rgba.count == 958_464)
    }
}
