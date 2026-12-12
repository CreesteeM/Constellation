import Foundation

/// A NIBIRU night built from nibiru.net (researched 12 dec 2026): Galaxia Festival on Nibiru Arena
/// (2026 lineup + 2027 headliners Becky G, Lucenzo), Promenada's NIBIRU Center Stage (22:00–23:00) and
/// Berăria Nibiru (22:00–00:00). Times on Arena are illustrative; the 2027 programme isn't published yet.
/// Demo mode shifts the night so the next set starts 3 minutes after activation.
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
        (0.0, 60, "Antonia", "Nibiru Arena", "Galaxia"),
        (1.0, 60, "Lucenzo", "Nibiru Arena", "Galaxia"),
        (2.0, 60, "GORDO", "Nibiru Arena", "Galaxia"),
        (3.0, 60, "Inna", "Nibiru Arena", "Galaxia"),
        (4.0, 60, "Irina Rimes", "Center Stage", "Promenada Nibiru"),
        (4.0, 120, "BDLP", "Berăria Nibiru", "Berăria Nibiru"),
        (4.5, 75, "Becky G", "Nibiru Arena", "Galaxia"),
        (6.0, 75, "DJ Snake", "Nibiru Arena", "Galaxia"),
        (7.5, 60, "Timmy Trumpet", "Nibiru Arena", "Galaxia"),
        (8.5, 60, "Salvatore Ganacci", "Nibiru Arena", "Galaxia"),
    ]

    /// Demo order: headliners first so the pitch countdown lands on a big name.
    static let demoOrder = ["Becky G", "Irina Rimes", "DJ Snake", "BDLP", "Inna", "Timmy Trumpet"]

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
