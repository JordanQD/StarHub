import Foundation
import Testing
@testable import StarHubTHCore

/// Mesure temporaire de la pagination (2026-12-27) : le réglage caché choisit
/// entre la liste paginée et deux listes continues.
struct ModListMeasureModeTests {
    private func defaults(_ value: Int?) throws -> UserDefaults {
        let name = "ModListMeasureModeTests.\(UUID().uuidString)"
        let d = try #require(UserDefaults(suiteName: name))
        d.removePersistentDomain(forName: name)
        if let value { d.set(value, forKey: UDKey.debugModListMeasureMode) }
        return d
    }

    @Test func absentKeyKeepsPagination() throws {
        let mode = ModListMeasureMode.current(try defaults(nil))
        #expect(mode == .paged)
        #expect(mode.pageSize(paged: 12) == 12)
        #expect(!mode.lazyRows)
    }

    @Test func continuousModesShowEveryModOnOnePage() throws {
        for raw in [1, 2] {
            let mode = ModListMeasureMode.current(try defaults(raw))
            #expect(mode.pageSize(paged: 12) >= 100_000)
        }
        #expect(!ModListMeasureMode.current(try defaults(1)).lazyRows)
        #expect(ModListMeasureMode.current(try defaults(2)).lazyRows)
    }

    @Test func unknownValueFallsBackToPagination() throws {
        #expect(ModListMeasureMode.current(try defaults(7)) == .paged)
        #expect(ModListMeasureMode.current(try defaults(-1)) == .paged)
    }

    /// La page unique ne déborde pas les calculs de tranche de la vue.
    @Test func continuousPageSizeDoesNotOverflowSliceArithmetic() throws {
        let size = ModListMeasureMode.continuousEager.pageSize(paged: 12)
        let (product, overflow) = size.multipliedReportingOverflow(by: 2)
        #expect(!overflow && product > size)
    }
}
