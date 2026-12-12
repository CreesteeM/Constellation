import Foundation

/// A NIBIRU night with fictional artists (HACKSTAGE rules: test data only fictional, no third-party names).
/// Venues and festivals are NIBIRU's own (Galaxia on Nibiru Arena, Promenada's Center Stage, Berăria Nibiru);
/// times are illustrative. Demo mode shifts the night so the next set starts 3 minutes after activation.
nonisolated struct ScheduleItem: Identifiable, Hashable, Sendable {
    let id: Int
    let festival: String
    let artist: String
    let stage: String
    let start: Date
    let end: Date
}

nonisolated enum Schedule {
    /// (start hour offset from 18:00, minutes, artist, stage, festival)
    static let night: [(h: Double, mins: Double, artist: String, stage: String, festival: String)] = [
        (0.0, 60, "Ilinca Lumen", "Nibiru Arena", "Galaxia"),
        (1.0, 60, "Vega Vox", "Nibiru Arena", "Galaxia"),
        (2.0, 60, "Kosmo Duo", "Nibiru Arena", "Galaxia"),
        (3.0, 60, "Astra Nova", "Nibiru Arena", "Galaxia"),
        (4.0, 60, "Mara Polaris", "Center Stage", "Promenada Nibiru"),
        (4.0, 120, "Fanfara Meteor", "Berăria Nibiru", "Berăria Nibiru"),
        (4.5, 75, "Zara Zenit", "Nibiru Arena", "Galaxia"),
        (6.0, 75, "DJ Perigeu", "Nibiru Arena", "Galaxia"),
        (7.5, 60, "Trompeta Orion", "Nibiru Arena", "Galaxia"),
        (8.5, 60, "Echinox", "Nibiru Arena", "Galaxia"),
    ]

    /// Demo order: headliners first so the pitch countdown lands on a big name.
    static let demoOrder = ["Zara Zenit", "Mara Polaris", "DJ Perigeu", "Fanfara Meteor", "Astra Nova", "Trompeta Orion"]

    static func items(now: Date = .now, demoAnchor: Date? = nil) -> [ScheduleItem] {
        if let demoAnchor {
            return demoOrder.enumerated().compactMap { i, name in
                guard let s = night.first(where: { $0.artist == name }) else { return nil }
                let start = demoAnchor.addingTimeInterval(180 + Double(i) * 15 * 60)
                return ScheduleItem(id: i, festival: s.festival, artist: s.artist, stage: s.stage,
                                    start: start, end: start.addingTimeInterval(12 * 60))
            }
        }
        let cal = Calendar.current
        var day = cal.startOfDay(for: now)
        if cal.component(.hour, from: now) < 8 { day = cal.date(byAdding: .day, value: -1, to: day)! }
        let first = day.addingTimeInterval(18 * 3600)
        return night.enumerated().map { i, s in
            let start = first.addingTimeInterval(s.h * 3600)
            return ScheduleItem(id: i, festival: s.festival, artist: s.artist, stage: s.stage,
                                start: start, end: start.addingTimeInterval(s.mins * 60))
        }
    }

    static func next(now: Date = .now, demoAnchor: Date? = nil) -> ScheduleItem? {
        items(now: now, demoAnchor: demoAnchor).first { $0.start > now }
            ?? items(now: now.addingTimeInterval(86400)).first
    }
}
