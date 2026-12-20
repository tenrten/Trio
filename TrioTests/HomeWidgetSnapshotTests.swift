import Foundation
import Testing
@testable import Trio

@Suite("Home widget snapshot") struct HomeWidgetSnapshotTests {
    private func makeSnapshot(bg: String = "112", iob: Decimal = 1.25) -> HomeWidgetSnapshot {
        HomeWidgetSnapshot(
            bg: bg,
            unit: "mg/dL",
            glucose: 112,
            direction: "→",
            change: "+2",
            glucoseDate: Date(timeIntervalSince1970: 1_800_000_000),
            loopDate: Date(timeIntervalSince1970: 1_800_000_060),
            iob: iob,
            cob: 20,
            highGlucose: 180,
            lowGlucose: 70
        )
    }

    private func makeDefaults() -> UserDefaults {
        let suite = "HomeWidgetSnapshotTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    @Test("No app group without a resolved AppGroupID") func appGroupNeedsResolvedID() {
        #expect(HomeWidgetSnapshot.appGroupID(from: nil) == nil)
        #expect(HomeWidgetSnapshot.appGroupID(from: "") == nil)
        #expect(HomeWidgetSnapshot.appGroupID(from: "$(APP_GROUP_ID)") == nil)
        #expect(HomeWidgetSnapshot.appGroupID(from: "group.org.example.trio") == "group.org.example.trio")
    }

    @Test("A saved snapshot loads back unchanged") func roundTrip() {
        let defaults = makeDefaults()
        let snapshot = makeSnapshot()
        #expect(HomeWidgetSnapshot.load(from: defaults) == nil)
        #expect(snapshot.save(to: defaults))
        #expect(HomeWidgetSnapshot.load(from: defaults) == snapshot)
    }

    @Test("Saving identical values does not write again") func unchangedIsSkipped() {
        let defaults = makeDefaults()
        #expect(makeSnapshot().save(to: defaults))
        #expect(!makeSnapshot().save(to: defaults))
        #expect(makeSnapshot(iob: 1.3).save(to: defaults))
        #expect(HomeWidgetSnapshot.load(from: defaults)?.iob == 1.3)
    }

    @Test("Nothing is written without a shared container") func noDefaults() {
        #expect(!makeSnapshot().save(to: nil))
    }
}
