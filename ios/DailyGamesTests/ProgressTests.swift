import Foundation
import Testing
@testable import DailyGames

/// Streaks, what the widget is told, and when reminders go off.
@MainActor
struct ProgressTests {
    final class Clock {
        var now: Date
        init(_ now: Date) { self.now = now }
    }

    let calendar = Calendar.current

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12, _ min: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    private func store(_ clock: Clock) throws -> Store {
        let defaults = try #require(UserDefaults(suiteName: "test-\(UUID().uuidString)"))
        return Store(defaults: defaults, clock: { clock.now })
    }

    private func finish(_ store: Store) -> Toast? {
        var last: Toast?
        for game in store.games { last = store.add(game, "\(game.name) #1 ✅") }
        return last
    }

    @Test func streakCountsDaysInARow() throws {
        let clock = Clock(date(2026, 11, 29))
        let store = try store(clock)
        #expect(store.currentStreak == 0)
        #expect(finish(store)?.message.hasSuffix("all done!") == true)
        #expect(store.currentStreak == 1)

        clock.now = date(2026, 11, 30)
        store.checkDay()
        #expect(store.currentStreak == 1, "Still alive until today is over")
        #expect(finish(store)?.message.hasSuffix("all done! 2 days in a row 🔥") == true)
        #expect(store.currentStreak == 2)

        // Updating a result after finishing doesn't count the day twice.
        store.add(store.games[0], "Again")
        #expect(store.currentStreak == 2)

        // Missing a day ends it.
        clock.now = date(2026, 12, 2)
        store.checkDay()
        #expect(store.currentStreak == 0)
        _ = finish(store)
        #expect(store.currentStreak == 1)
    }

    @Test func streakIsSaved() throws {
        let defaults = try #require(UserDefaults(suiteName: "test-\(UUID().uuidString)"))
        let clock = Clock(date(2026, 11, 30))
        _ = finish(Store(defaults: defaults, clock: { clock.now }))
        #expect(Store(defaults: defaults, clock: { clock.now }).currentStreak == 1)
    }

    @Test func removingTheLastUnplayedGameFinishesTheDay() throws {
        let store = try store(Clock(date(2026, 11, 30)))
        for game in store.games.dropLast() { store.add(game, "\(game.name) #1") }
        #expect(store.currentStreak == 0)
        store.deleteGames(at: [store.games.count - 1])
        #expect(store.currentStreak == 1)
    }

    @Test func progressStartsEachDayFresh() {
        let p = Progress(
            date: "2026-11-30",
            games: [.init(name: "Spotle", done: true), .init(name: "Krillion", done: false)],
            streak: 4,
            streakDate: "2026-11-30"
        )
        #expect(p.doneCount == 1)
        #expect(p.left == ["Krillion"])
        #expect(p.on("2026-11-30") == p)

        let tomorrow = p.on("2026-12-01")
        #expect(tomorrow.doneCount == 0)
        #expect(tomorrow.left == ["Spotle", "Krillion"])
        #expect(tomorrow.streak == 4, "Still alive until the day is over")
        #expect(p.on("2026-12-02").streak == 0)
    }

    @Test func daysCountBackAcrossMonthsAndYears() {
        #expect(Days.before("2026-11-30") == "2026-11-29")
        #expect(Days.before("2026-03-01") == "2026-02-28")
        #expect(Days.before("2027-01-01") == "2026-12-31")
        #expect(Days.before("nonsense") == "")
    }

    @Test func listsNames() {
        #expect(listOfNames([]) == "")
        #expect(listOfNames(["A"]) == "A")
        #expect(listOfNames(["A", "B"]) == "A and B")
        #expect(listOfNames(["A", "B", "C"]) == "A, B and C")
        #expect(listOfNames(["A", "B", "C", "D", "E"]) == "A, B, C and 2 more")
    }

    private let halfDone = Progress(
        date: "2026-11-30",
        games: [.init(name: "Spotle", done: true), .init(name: "Krillion", done: false), .init(name: "NYT Mini", done: false)],
        streak: 3,
        streakDate: "2026-11-29"
    )

    @Test func remindsAboutWhatsLeftToday() {
        let reminders = halfDone.reminders(at: 20 * 60, now: date(2026, 11, 30, 12))
        #expect(reminders.count == 10)
        let today = reminders[0]
        #expect(today.date == date(2026, 11, 30, 20))
        #expect(today.id == "reminder-2026-11-30")
        #expect(today.title == "2 games left today")
        #expect(today.body == "Krillion and NYT Mini. Keep your 3-day streak going.")

        let tomorrow = reminders[1]
        #expect(tomorrow.date == date(2026, 12, 1, 20))
        #expect(tomorrow.title == "Time for your daily games")
        #expect(tomorrow.body == "Spotle, Krillion and NYT Mini")
        #expect(reminders.last?.id == "reminder-2026-12-09")
    }

    @Test func skipsTodayOnceDoneOrPast() {
        let past = halfDone.reminders(at: 9 * 60 + 30, now: date(2026, 11, 30, 12))
        #expect(past.first?.id == "reminder-2026-12-01")
        #expect(past.count == 9)

        var done = halfDone
        done.games = done.games.map { .init(name: $0.name, done: true) }
        #expect(done.reminders(at: 20 * 60, now: date(2026, 11, 30, 12)).first?.id == "reminder-2026-12-01")

        // Yesterday's progress, read today, has everything left.
        let stale = done.reminders(at: 20 * 60, now: date(2026, 12, 1, 12))
        #expect(stale.first?.title == "3 games left today")

        var empty = halfDone
        empty.games = []
        #expect(empty.reminders(at: 20 * 60, now: date(2026, 11, 30, 12)).isEmpty)
    }
}
