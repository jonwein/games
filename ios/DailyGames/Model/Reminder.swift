import Foundation

/// A nudge at the reminder time on a day with games left.
struct Reminder: Equatable {
    let id: String
    let date: Date
    let title: String
    let body: String
}

extension Progress {
    /// Reminders for the coming days at `minutes` past midnight. Today's names the games still to play, and is
    /// left out once they're all done or the time has gone by. Later days can't know yet, so they name them all.
    /// They stop after `days` days, so someone who stops opening the app stops getting them.
    func reminders(at minutes: Int, now: Date, days: Int = 10, calendar: Calendar = .current) -> [Reminder] {
        guard !games.isEmpty else { return [] }
        let start = calendar.startOfDay(for: now)
        return (0..<days).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: start),
                  let time = calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day),
                  time > now
            else { return nil }
            let id = "reminder-" + Days.string(day, calendar: calendar)
            guard offset == 0 else {
                return Reminder(id: id, date: time, title: "Time for your daily games", body: listOfNames(games.map(\.name)))
            }
            let today = on(Days.string(now, calendar: calendar))
            let left = today.left
            if left.isEmpty { return nil }
            let title = left.count == 1 ? "1 game left today" : "\(left.count) games left today"
            let keepGoing = today.streak > 0 ? " Keep your \(today.streak)-day streak going." : ""
            return Reminder(id: id, date: time, title: title, body: listOfNames(left) + "." + keepGoing)
        }
    }
}
