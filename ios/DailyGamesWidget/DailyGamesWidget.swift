import SwiftUI
import WidgetKit

@main
struct DailyGamesWidgets: WidgetBundle {
    var body: some Widget {
        TodayWidget()
    }
}

/// How many of today's games are played, what's left, and the streak. The app saves its progress for it
/// (`Progress`), and the widget starts a fresh day at midnight on its own.
struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "today", provider: TodayProvider()) { entry in
            TodayView(progress: entry.progress)
                .containerBackground(for: .widget) { Color.page }
        }
        .configurationDisplayName("Today's Games")
        .description("How many of today's games you've played, and which are left.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct TodayEntry: TimelineEntry {
    let date: Date
    let progress: Progress
}

struct TodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry {
        TodayEntry(date: .now, progress: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        completion(entry(at: .now, sample: context.isPreview))
    }

    /// Now, and a fresh day at midnight.
    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        let now = Date.now
        let midnight = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: now)) ?? now
        completion(Timeline(entries: [entry(at: now), entry(at: midnight)], policy: .after(midnight)))
    }

    private func entry(at date: Date, sample: Bool = false) -> TodayEntry {
        let saved = Progress.load(from: UserDefaults(suiteName: Progress.groupID))
        let progress = saved ?? (sample ? .sample : Progress(date: Days.string(date), games: [], streak: 0, streakDate: nil))
        return TodayEntry(date: date, progress: progress.on(Days.string(date)))
    }
}

struct TodayView: View {
    let progress: Progress
    @Environment(\.widgetFamily) private var family

    private var count: String { "\(progress.doneCount)/\(progress.games.count)" }

    var body: some View {
        switch family {
        case .accessoryCircular: circular
        case .accessoryRectangular: rectangular
        case .accessoryInline: inline
        case .systemMedium: medium
        default: small
        }
    }

    // MARK: Home screen

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Spacer(minLength: 4)
            if progress.games.isEmpty {
                Text("Add your games in the app.")
                    .font(.subheadline)
                    .foregroundStyle(Color.muted)
            } else {
                tally
                Spacer(minLength: 4)
                Text(progress.allDone ? "Send them to your friends." : "Next: \(listOfNames(progress.left))")
                    .font(.caption)
                    .foregroundStyle(Color.muted)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var medium: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 0) {
                header
                Spacer(minLength: 4)
                tally
            }
            .frame(maxHeight: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 5) {
                ForEach(Array(progress.games.prefix(6).enumerated()), id: \.offset) { _, game in
                    HStack(spacing: 6) {
                        Image(systemName: game.done ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(game.done ? Color.done : Color.muted)
                        Text(game.name)
                            .foregroundStyle(game.done ? Color.muted : Color.ink)
                            .lineLimit(1)
                    }
                }
                if progress.games.count > 6 {
                    Text("and \(progress.games.count - 6) more")
                        .foregroundStyle(Color.muted)
                }
            }
            .font(.footnote.weight(.medium))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private var header: some View {
        HStack(spacing: 4) {
            Text("Today")
                .foregroundStyle(Color.muted)
            Spacer(minLength: 4)
            if progress.streak > 1 {
                Label("\(progress.streak)", systemImage: "flame.fill")
                    .labelStyle(.titleAndIcon)
                    .foregroundStyle(Color.accent)
                    .accessibilityLabel("\(progress.streak)-day streak")
            }
        }
        .font(.caption.weight(.semibold))
    }

    @ViewBuilder
    private var tally: some View {
        if progress.allDone {
            Label("All done", systemImage: "checkmark.circle.fill")
                .font(.title3.weight(.bold))
                .foregroundStyle(Color.done)
        } else {
            VStack(alignment: .leading, spacing: 0) {
                Text(count)
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.ink)
                    .contentTransition(.numericText())
                Text("played")
                    .font(.subheadline)
                    .foregroundStyle(Color.muted)
            }
        }
    }

    // MARK: Lock screen

    private var circular: some View {
        Gauge(value: Double(progress.doneCount), in: 0...Double(max(progress.games.count, 1))) {
            Image(systemName: "gamecontroller.fill")
        } currentValueLabel: {
            if progress.allDone {
                Image(systemName: "checkmark")
            } else {
                Text("\(progress.doneCount)")
            }
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .widgetAccentable()
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(progress.allDone ? "Daily Games · done" : "Daily Games · \(count)")
                .font(.headline)
                .widgetAccentable()
            Text(progress.allDone
                ? (progress.streak > 1 ? "\(progress.streak) days in a row" : "Every game played")
                : "Left: \(listOfNames(progress.left))")
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var inline: some View {
        Text(progress.allDone ? "Daily games all done" : "\(count) daily games played")
    }
}

/// The app's palette, light and dark.
extension Color {
    static let page = Color(light: 0xF6F3EE, dark: 0x16151A)
    static let ink = Color(light: 0x1D1B20, dark: 0xF2EFF5)
    static let muted = Color(light: 0x6F6A72, dark: 0xA19CA8)
    static let accent = Color(light: 0xE8590C, dark: 0xFF7A2F)
    static let done = Color(light: 0x2B8A3E, dark: 0x69DB7C)

    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}

#Preview(as: .systemSmall) {
    TodayWidget()
} timeline: {
    TodayEntry(date: .now, progress: .sample)
}
