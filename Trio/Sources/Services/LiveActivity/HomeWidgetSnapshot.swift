import Foundation
import WidgetKit

/// The values the Home Screen and Lock Screen widget shows.
///
/// The app writes one snapshot to the shared App Group each time the Live Activity content is rebuilt,
/// and the widget extension reads it back. The widget is display only.
struct HomeWidgetSnapshot: Codable, Equatable {
    static let kind = "TrioHomeWidget"
    static let defaultsKey = "homeWidgetSnapshot"
    /// A reading older than this is shown as stale.
    static let staleAfter: TimeInterval = 15 * 60

    /// Formatted glucose in the user's units.
    let bg: String
    let unit: String
    /// Latest glucose reading in mg/dL.
    let glucose: Decimal?
    let direction: String?
    let change: String
    let glucoseDate: Date
    /// Time of the last loop determination.
    let loopDate: Date?
    let iob: Decimal
    let cob: Decimal
    let highGlucose: Decimal
    let lowGlucose: Decimal

    static var appGroupID: String? {
        appGroupID(from: Bundle.main.object(forInfoDictionaryKey: "AppGroupID"))
    }

    static func appGroupID(from plistValue: Any?) -> String? {
        guard let id = plistValue as? String, !id.isEmpty, !id.contains("$(") else { return nil }
        return id
    }

    static var defaults: UserDefaults? {
        appGroupID.flatMap { UserDefaults(suiteName: $0) }
    }

    static func load(from defaults: UserDefaults? = HomeWidgetSnapshot.defaults) -> HomeWidgetSnapshot? {
        guard let data = defaults?.data(forKey: defaultsKey) else { return nil }
        return try? JSONDecoder().decode(HomeWidgetSnapshot.self, from: data)
    }

    /// Stores the snapshot and asks WidgetKit to redraw. Does nothing when the values are unchanged.
    /// - Returns: true when a new snapshot was written.
    @discardableResult func save(to defaults: UserDefaults? = HomeWidgetSnapshot.defaults) -> Bool {
        guard let defaults, HomeWidgetSnapshot.load(from: defaults) != self,
              let data = try? JSONEncoder().encode(self)
        else { return false }
        defaults.set(data, forKey: HomeWidgetSnapshot.defaultsKey)
        WidgetCenter.shared.reloadTimelines(ofKind: HomeWidgetSnapshot.kind)
        return true
    }
}
