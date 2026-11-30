import Foundation
import Testing
@testable import DailyGames

/// History, stats, and the next game to play.
@MainActor
struct HistoryTests {
    final class Clock {
        var now: Date
        init(_ now: Date) { self.now = now }
    }

    private func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!
    }

    @Test func keepsEachDayWhenTheNextStarts() throws {
        let defaults = try #require(UserDefaults(suiteName: "test-\(UUID().uuidString)"))
        let clock = Clock(date(2026, 11, 29))
        let store = Store(defaults: defaults, clock: { clock.now })
        store.add(store.games[3], "Spotle #1675\nhttps://spotle.io")
        store.add(store.games[0], "Perceptle #135 - B (80)")
        #expect(store.history.isEmpty)

        clock.now = date(2026, 11, 30)
        store.checkDay()
        let past = try #require(store.history.first)
        #expect(past.date == "2026-11-29")
        #expect(past.total == 6)
        #expect(past.results.map(\.name) == ["Perceptle", "Spotle"], "In list order")
        #expect(past.message == "Perceptle #135 - B (80)\n\nSpotle #1675\nspotle.io")

        // An empty day isn't kept, and a day is only kept once.
        clock.now = date(2026, 12, 1)
        store.checkDay()
        #expect(store.history.map(\.date) == ["2026-11-29"])
        #expect(Store(defaults: defaults, clock: { clock.now }).history.map(\.date) == ["2026-11-29"])
    }

    @Test func keepsTheDayWhenTheAppOpensOnALaterOne() throws {
        let defaults = try #require(UserDefaults(suiteName: "test-\(UUID().uuidString)"))
        let clock = Clock(date(2026, 11, 29))
        let store = Store(defaults: defaults, clock: { clock.now })
        store.add(store.games[4], "Krillion #137 🦐\n420")

        clock.now = date(2026, 11, 30)
        let reopened = Store(defaults: defaults, clock: { clock.now })
        #expect(reopened.history.map(\.date) == ["2026-11-29"])
        #expect(reopened.history.first?.results.first?.text == "Krillion #137 🦐\n420")
    }

    @Test func readsScores() {
        #expect(Score(in: "I solved the 11/30/2026 New York Times Mini Crossword in 1:00!") == .time(60))
        #expect(Score(in: "Zip #120 | 0:23 🏁") == .time(23))
        #expect(Score(in: "www.maptap.gg November 30\n81✨ 96🔥 92🏆 91👑 74🙃\nFinal score: 856") == .points(856))
        #expect(Score(in: "Perceptle #136 - A (88)\n🔢 98  🎯 97  📐 97  🥁 60  ✂️ 89") == .points(88))
        #expect(Score(in: "Krillion #138 🦐\n445\n\n🦑🦑🦑🦑🦑🏮🦑") == .points(445))
        #expect(Score(in: "Score: 1,250") == .points(1250))
        #expect(Score(in: "Spotle.io #1676\n\n📅👥📈🚻💽🌎\n🟨⬜⬜⬜⬜🟩") == nil)
        #expect(Score(in: "Songless #459\n\n⬜🟨🟨🟨🟩 [Top Hits]") == nil)
        #expect(Score(in: "DailyTens #938\n\n       🏆   ❌") == nil)
        #expect(Score.time(65).text == "1:05")
        #expect(Score.points(856).text == "856")
        #expect(Score.points(87.26).text == "87.3")
    }

    @Test func statsForAGame() {
        let times = GameStats([
            (date: "2026-11-27", text: "in 0:42!"),
            (date: "2026-11-29", text: "in 1:30!"),
            (date: "2026-11-30", text: "in 1:00!"),
        ], today: "2026-11-30")
        #expect(times.played == 3)
        #expect(times.streak == 2)
        #expect(times.best == .time(42))
        #expect(times.average == .time(64))

        let points = GameStats([
            (date: "2026-11-28", text: "Final score: 876"),
            (date: "2026-11-29", text: "Final score: 856"),
        ], today: "2026-11-30")
        #expect(points.streak == 2, "Yesterday still counts")
        #expect(points.best == .points(876))
        #expect(points.average == .points(866))

        let none = GameStats([(date: "2026-11-25", text: "Spotle #1 🟩")], today: "2026-11-30")
        #expect(none.played == 1)
        #expect(none.streak == 0)
        #expect(none.best == nil)
    }

    @Test func statsIncludeToday() throws {
        let defaults = try #require(UserDefaults(suiteName: "test-\(UUID().uuidString)"))
        let clock = Clock(date(2026, 11, 29))
        let store = Store(defaults: defaults, clock: { clock.now })
        let mini = store.games[5]
        store.add(mini, "in 0:50!")
        clock.now = date(2026, 11, 30)
        store.checkDay()
        store.add(mini, "in 1:10!")
        let stats = store.stats(for: mini)
        #expect(stats.played == 2)
        #expect(stats.streak == 2)
        #expect(stats.best == .time(50))
    }

    @Test func offersTheNextGame() throws {
        let defaults = try #require(UserDefaults(suiteName: "test-\(UUID().uuidString)"))
        let store = Store(defaults: defaults)
        #expect(store.add(store.games[0], "Perceptle #1").next?.name == "Daily Tens")
        #expect(store.add(store.games[2], "Songless #1").next?.name == "Daily Tens")
        for game in store.games.dropLast() { store.add(game, "\(game.name) #1") }
        #expect(store.add(store.games[5], "Mini 0:31").next == nil)
    }
}
