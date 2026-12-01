import Foundation

/// Today's progress and the streak, saved where the home screen widget can read it. The app and the widget both
/// build this file.
struct Progress: Codable, Equatable {
    struct Entry: Codable, Equatable {
        var name: String
        var done: Bool
    }

    /// "2026-11-30", in local time.
    var date: String
    /// Every game on the list, in order.
    var games: [Entry]
    /// Days in a row the app was opened, the last of them `streakDate`.
    var streak: Int
    var streakDate: String?

    var doneCount: Int { games.filter(\.done).count }
    var left: [String] { games.filter { !$0.done }.map(\.name) }
    var allDone: Bool { !games.isEmpty && left.isEmpty }

    /// As it stands on `today`: a new day starts with nothing done, and a streak ends once a whole day goes by
    /// without opening the app.
    func on(_ today: String) -> Progress {
        var p = self
        if date != today {
            p.date = today
            p.games = games.map { Entry(name: $0.name, done: false) }
        }
        if streakDate != today && streakDate != Days.before(today) { p.streak = 0 }
        return p
    }

    /// Shared with the widget through this App Group.
    static let groupID = "group.com.jonwein.dailygames"
    static let key = "dailygames:progress:v1"

    static func load(from defaults: UserDefaults?) -> Progress? {
        defaults?.data(forKey: key).flatMap { try? JSONDecoder().decode(Progress.self, from: $0) }
    }

    func save(to defaults: UserDefaults?) {
        if let data = try? JSONEncoder().encode(self) { defaults?.set(data, forKey: Self.key) }
    }

    /// For the widget gallery.
    static let sample = Progress(
        date: Days.string(Date()),
        games: [
            Entry(name: "Perceptle", done: true), Entry(name: "Daily Tens", done: true),
            Entry(name: "Songless", done: true), Entry(name: "Spotle", done: true),
            Entry(name: "Krillion", done: false), Entry(name: "NYT Mini", done: false),
        ],
        streak: 5,
        streakDate: Days.before(Days.string(Date()))
    )
}

/// Days as "2026-11-30" strings, in local time.
enum Days {
    static func string(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    /// The start of the day, or nil for something that isn't a date.
    static func date(_ day: String, calendar: Calendar = .current) -> Date? {
        let parts = day.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }

    /// The day before, or "" for something that isn't a date.
    static func before(_ day: String, calendar: Calendar = .current) -> String {
        guard let date = date(day, calendar: calendar),
              let previous = calendar.date(byAdding: .day, value: -1, to: date)
        else { return "" }
        return string(previous, calendar: calendar)
    }
}

/// "Krillion", "Krillion and Spotle", "Krillion, Spotle and Songless", "Krillion, Spotle, Songless and 2 more".
func listOfNames(_ names: [String]) -> String {
    switch names.count {
    case 0: return ""
    case 1: return names[0]
    case 2, 3: return names.dropLast().joined(separator: ", ") + " and " + names[names.count - 1]
    default: return names.prefix(3).joined(separator: ", ") + " and \(names.count - 3) more"
    }
}
