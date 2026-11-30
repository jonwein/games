import SwiftUI
import UIKit

/// Past days, to look back at or send again, and how each game has gone.
struct HistoryView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var tab: Tab

    enum Tab: Identifiable {
        case days, games
        var id: Self { self }
    }

    init(tab: Tab = .days) {
        _tab = State(initialValue: tab)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Show", selection: $tab) {
                        Text("Days").tag(Tab.days)
                        Text("Games").tag(Tab.games)
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }
                switch tab {
                case .days: days
                case .games: games
                }
            }
            .listStyle(.insetGrouped)
            .listRowSpacing(10)
            .scrollContentBackground(.hidden)
            .background(Color.page)
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: PastDay.self) { PastDayView(day: $0) }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .tint(.accentColor)
    }

    @ViewBuilder
    private var days: some View {
        if store.history.isEmpty {
            ContentUnavailableView(
                "No Past Days Yet",
                systemImage: "calendar",
                description: Text("Each day's results are kept here once the day is over, starting tomorrow.")
            )
            .listRowBackground(Color.clear)
        } else {
            Section {
                ForEach(store.history) { day in
                    NavigationLink(value: day) {
                        HStack(spacing: 12) {
                            CheckCircle(done: day.results.count >= day.total)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(Self.title(for: day.date))
                                    .fontWeight(.semibold)
                                    .foregroundStyle(Color.ink)
                                Text("\(day.results.count) of \(day.total) played")
                                    .font(.subheadline)
                                    .foregroundStyle(Color.muted)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowBackground(Color.surface)
                }
            }
        }
    }

    @ViewBuilder
    private var games: some View {
        Section {
            ForEach(store.games) { game in
                let stats = store.stats(for: game)
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(game.name)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.ink)
                        Spacer()
                        if stats.streak > 1 {
                            Label("\(stats.streak)", systemImage: "flame.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color.accentColor)
                                .accessibilityLabel("\(stats.streak) days in a row")
                        }
                    }
                    Text(stats.played == 1 ? "Played 1 day" : "Played \(stats.played) days")
                        .font(.subheadline)
                        .foregroundStyle(Color.muted)
                    if let best = stats.best, let average = stats.average, stats.scored > 1 {
                        Text("\(best.isTime ? "Fastest" : "Best") \(best.text) · Average \(average.text)")
                            .font(.subheadline)
                            .foregroundStyle(Color.muted)
                    }
                }
                .padding(.vertical, 4)
                .listRowBackground(Color.surface)
            }
        } footer: {
            Text("Best and average show for games whose results include a score or a time.")
                .foregroundStyle(Color.muted)
        }
    }

    /// "Sunday, November 29", with the year if it isn't this one.
    static func title(for date: String) -> String {
        guard let day = Days.date(date) else { return date }
        let sameYear = Calendar.current.isDate(day, equalTo: Date(), toGranularity: .year)
        return sameYear
            ? day.formatted(.dateTime.weekday(.wide).month(.wide).day())
            : day.formatted(.dateTime.weekday(.wide).month(.wide).day().year())
    }
}

/// One past day's results, to read or send again.
struct PastDayView: View {
    let day: PastDay
    @State private var copied = false

    var body: some View {
        List {
            ForEach(day.results, id: \.gameID) { result in
                Section(result.name) {
                    Text(result.text)
                        .foregroundStyle(Color.ink)
                        .textSelection(.enabled)
                }
                .listRowBackground(Color.surface)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color.page)
        .navigationTitle(HistoryView.title(for: day.date))
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            HStack(spacing: 10) {
                Button(copied ? "Copied" : "Copy") {
                    UIPasteboard.general.string = day.message
                    copied = true
                }
                .buttonStyle(BarButtonStyle(prominent: false))
                ShareLink(item: day.message) { Text("Send") }
                    .buttonStyle(BarButtonStyle(prominent: true))
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .background {
                Rectangle()
                    .fill(.bar)
                    .overlay(alignment: .top) { Divider() }
                    .ignoresSafeArea()
            }
        }
        .sensoryFeedback(.success, trigger: copied) { _, new in new }
    }
}
