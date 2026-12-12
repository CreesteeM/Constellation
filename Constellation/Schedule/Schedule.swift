import Foundation

/// Fictive programme (SPEC §9: fictive artists only). In demo mode the night is
/// shifted so the next set starts 3 minutes after demo activation.
nonisolated struct ScheduleItem: Identifiable, Hashable, Sendable {
    let id: Int
    let festival: String
    let artist: String
    let stage: String
    let start: Date
    let end: Date
}

nonisolated enum Schedule {
    static let artists = ["NOVA RIVA", "ORBITAL 7", "LUNA SUD", "KASIOPEEA", "ZENIT BLOOM", "MAREA NOAPTE",
                          "ECHO DUNE", "AURORA VEST", "PULSAR KID", "STELLA VOID", "COMETA", "ASTRA LINE"]
    static let stages = ["Arena", "Promenada", "Berăria", "Scena Plajă"]
    static let festivals = ["Galaxia", "Nebula X", "Stardust"]

    static func night(now: Date = .now, demoAnchor: Date? = nil) -> [ScheduleItem] {
        let first: Date
        let step: TimeInterval
        if let demoAnchor {
            first = demoAnchor.addingTimeInterval(180); step = 15 * 60
        } else {
            let cal = Calendar.current
            var day = cal.startOfDay(for: now)
            if cal.component(.hour, from: now) < 8 { day = cal.date(byAdding: .day, value: -1, to: day)! }
            first = day.addingTimeInterval(19 * 3600); step = 3600
        }
        return artists.enumerated().map { i, artist in
            let start = first.addingTimeInterval(Double(i) * step)
            return ScheduleItem(id: i, festival: festivals[i % festivals.count], artist: artist,
                                stage: stages[i % stages.count], start: start, end: start.addingTimeInterval(step * 0.85))
        }
    }

    static func next(now: Date = .now, demoAnchor: Date? = nil) -> ScheduleItem? {
        night(now: now, demoAnchor: demoAnchor).first { $0.start > now }
            ?? night(now: now.addingTimeInterval(86400), demoAnchor: nil).first
    }
}
