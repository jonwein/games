import AVFoundation
import SwiftUI

@main
struct DailyGamesApp: App {
    @State private var store: Store

    init() {
        // Music games should play even with the ringer off, as they do in Safari.
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        _store = State(initialValue: Self.makeStore())
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
        }
    }

    private static func makeStore() -> Store {
        #if DEBUG
        // UI tests start from a list of their own, kept apart from the real one.
        let env = ProcessInfo.processInfo.environment
        if let json = env["DAILYGAMES_TEST_GAMES"], let defaults = UserDefaults(suiteName: "ui-tests") {
            defaults.removePersistentDomain(forName: "ui-tests")
            defaults.set(Data(json.utf8), forKey: Store.gamesKey)
            // And today's results, as {"game id": "result"}, for screenshots.
            if let json = env["DAILYGAMES_TEST_RESULTS"],
               let results = try? JSONDecoder().decode([String: String].self, from: Data(json.utf8)),
               let day = try? JSONEncoder().encode(Day(date: Store.dateString(Date()), results: results)) {
                defaults.set(day, forKey: Store.dayKey)
            }
            // And who Send goes to, as [Friend].
            if let json = env["DAILYGAMES_TEST_FRIENDS"] { defaults.set(Data(json.utf8), forKey: Store.friendsKey) }
            // And past days, as [PastDay].
            if let json = env["DAILYGAMES_TEST_PAST"] { defaults.set(Data(json.utf8), forKey: Store.historyKey) }
            // And a streak of this many days, through yesterday.
            if let days = env["DAILYGAMES_TEST_STREAK"].flatMap(Int.init),
               let streak = try? JSONEncoder().encode(Streak(count: days, last: Days.before(Days.string(Date())))) {
                defaults.set(streak, forKey: Store.streakKey)
            }
            return Store(defaults: defaults)
        }
        #endif
        return Store()
    }
}
