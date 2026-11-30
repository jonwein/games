import Foundation

/// A score read from a result. Games share them in all sorts of ways, so this only reads the clear ones: a time
/// ("in 1:00"), a "Final score: 856", a "(88)" at the end of a line, or a line that's just a number ("445").
enum Score: Equatable, Comparable {
    /// Seconds. Lower is better.
    case time(Int)
    /// Higher is better.
    case points(Double)

    private static let time = Pattern(#"(?<![0-9:])([0-9]{1,2}):([0-5][0-9])(?![0-9:])"#)
    private static let scoreWord = Pattern(#"score[: ]+([0-9][0-9,]*(?:\.[0-9]+)?)"#, ignoreCase: true)
    private static let bracketed = Pattern(#"\(([0-9]+(?:\.[0-9]+)?)\)[ \t]*$"#, multiline: true)
    private static let alone = Pattern(#"^[ \t]*([0-9][0-9,]*)[ \t]*$"#, multiline: true)

    init?(in text: String) {
        if let m = Self.time.match(text), let min = m[1].flatMap({ Int($0) }), let sec = m[2].flatMap({ Int($0) }) {
            self = .time(min * 60 + sec)
            return
        }
        for pattern in [Self.scoreWord, Self.bracketed, Self.alone] {
            if let n = pattern.match(text)?[1].flatMap({ Double($0.replacingOccurrences(of: ",", with: "")) }) {
                self = .points(n)
                return
            }
        }
        return nil
    }

    var isTime: Bool {
        if case .time = self { return true }
        return false
    }

    /// "1:05", "856", "87.5".
    var text: String {
        switch self {
        case .time(let s): return "\(s / 60):" + String(format: "%02d", s % 60)
        case .points(let n): return n == n.rounded() ? String(Int(n)) : String(format: "%.1f", n)
        }
    }

    /// The better of two scores of the same kind.
    func better(than other: Score) -> Bool {
        switch (self, other) {
        case (.time(let a), .time(let b)): return a < b
        case (.points(let a), .points(let b)): return a > b
        default: return false
        }
    }
}

/// How a game has gone over time.
struct GameStats: Equatable {
    /// Days with a result.
    var played: Int
    /// Days in a row with a result, through today or yesterday.
    var streak: Int
    /// Over the results that have the same kind of score as the latest.
    var best: Score?
    var average: Score?
    var scored: Int

    init(_ plays: [(date: String, text: String)], today: String) {
        let dates = Set(plays.map(\.date))
        played = dates.count
        var day = dates.contains(today) ? today : Days.before(today)
        var run = 0
        while dates.contains(day) {
            run += 1
            day = Days.before(day)
        }
        streak = run

        let scores = plays.sorted { $0.date < $1.date }.compactMap { Score(in: $0.text) }
        guard let latest = scores.last else {
            best = nil
            average = nil
            scored = 0
            return
        }
        let same = scores.filter { $0.isTime == latest.isTime }
        scored = same.count
        best = same.reduce(latest) { $1.better(than: $0) ? $1 : $0 }
        switch latest {
        case .time:
            let total = same.reduce(0) { if case .time(let s) = $1 { $0 + s } else { $0 } }
            average = .time(Int((Double(total) / Double(same.count)).rounded()))
        case .points:
            let total = same.reduce(0.0) { if case .points(let n) = $1 { $0 + n } else { $0 } }
            average = .points(total / Double(same.count))
        }
    }
}
