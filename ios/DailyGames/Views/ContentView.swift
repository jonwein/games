import Combine
import SwiftUI
import UIKit

/// Today's games: play each one, and its result comes back here. Then send them all in one message.
struct ContentView: View {
    @Environment(Store.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(Sync.reminderOnKey) private var reminderOn = false
    @AppStorage(Sync.reminderTimeKey) private var reminderMinutes = Sync.defaultReminderTime
    /// Don't show how it works when the app opens.
    @AppStorage("hideInstructions") private var hideInstructions = false
    @State private var showingInstructions = false
    /// Notifications are turned off for the app in Settings.
    @State private var notificationsOff = false

    @State private var editMode = EditMode.inactive
    @State private var playing: Game?
    /// A game that opened in its own app.
    @State private var away: String?
    /// A result caught while a game was open, handled once its browser has closed.
    @State private var caught: String?
    @State private var pick: Pick?
    @State private var editingGame: Game?
    @State private var toast: Toast?
    @State private var nudges = 0
    @State private var successes = 0
    @State private var newLink = ""
    @State private var newName = ""
    /// A game we're back from with something newly copied, likely its result: offer to paste it.
    @State private var offer: Game?
    /// The clipboard's change count when a game opened, to tell whether anything was copied since.
    @State private var clipboardMark = 0
    @State private var celebrating = false

    private var isEditing: Bool { editMode.isEditing }

    var body: some View {
        NavigationStack {
            List {
                gamesSection
                if isEditing {
                    addSection
                    suggestionsSection
                    reminderSection
                }
            }
            .listStyle(.insetGrouped)
            .listRowSpacing(10)
            .scrollContentBackground(.hidden)
            .background(Color.page)
            .environment(\.editMode, $editMode)
            .navigationTitle("Daily Games")
            .toolbar {
                if !isEditing {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { withAnimation { store.shuffleGames() } } label: {
                            Label("Shuffle", systemImage: "shuffle")
                        }
                        .disabled(store.games.count < 2)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(isEditing ? "Done" : "Edit") {
                        withAnimation { editMode = isEditing ? .inactive : .active }
                    }
                    .fontWeight(isEditing ? .semibold : .regular)
                }
            }
            // Above the bottom bar, since the bar is inset below it.
            .overlay(alignment: .bottom) {
                if let offer, store.result(for: offer) == nil, !isEditing {
                    offerCard(offer)
                        .padding(.bottom, 12)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else if let toast {
                    ToastView(toast: toast) { act(on: toast) }
                        .padding(.bottom, 12)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !isEditing { bottomBar }
            }
        }
        .tint(.accentColor)
        .overlay {
            if showingInstructions {
                InstructionsView { dontShowAgain in
                    if dontShowAgain { hideInstructions = true }
                    withAnimation { showingInstructions = false }
                }
                .transition(.opacity)
            }
        }
        .overlay {
            if celebrating {
                Confetti()
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .task {
                        try? await Task.sleep(for: .seconds(6))
                        celebrating = false
                    }
            }
        }
        .onChange(of: store.allDone) { wasDone, done in
            if done && !wasDone && !reduceMotion { celebrating = true }
        }
        .sensoryFeedback(.success, trigger: successes)
        .fullScreenCover(item: $playing, onDismiss: browserClosed) { game in
            GameBrowser(game: game) { caught = $0 }
        }
        .sheet(item: $pick) { pick in
            PickGameSheet(pick: pick, games: store.games) { game in
                self.pick = nil
                show(store.choose(game, for: pick))
            } onAdd: { name in
                if let result = store.addNamed(name, for: pick) {
                    self.pick = nil
                    show(result)
                }
            }
        }
        .sheet(item: $editingGame) { game in
            EditGameSheet(game: game) { name, link in
                store.updateGame(game.id, name: name, link: link)
            }
        }
        .task(id: toast?.id) {
            guard let shown = toast else { return }
            try? await Task.sleep(for: .seconds(shown.newGame == nil && shown.next == nil ? 2.6 : 6))
            if toast?.id == shown.id { withAnimation { toast = nil } }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                store.opened()
                cameBack()
                // Today's reminder depends on the time too.
                Sync.update(store.progress)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            if scenePhase == .active { store.opened() } else { store.checkDay() }
        }
        .onChange(of: store.progress, initial: true) { _, progress in Sync.update(progress) }
        .onChange(of: reminderOn) { Sync.update(store.progress) }
        .onChange(of: reminderMinutes) { Sync.update(store.progress) }
        .task {
            // How it works, each time the app opens, until "Don't show again".
            var show = !hideInstructions
            #if DEBUG
            let env = ProcessInfo.processInfo.environment
            if env["DAILYGAMES_TEST_GAMES"] != nil { show = env["DAILYGAMES_TEST_INSTRUCTIONS"] != nil }
            #endif
            showingInstructions = show
        }
        #if DEBUG
        .task {
            // Tests can open a game, or Edit, on launch.
            let env = ProcessInfo.processInfo.environment
            if let id = env["DAILYGAMES_TEST_OPEN"], let game = store.games.first(where: { $0.id == id }) {
                play(game)
            }
            if env["DAILYGAMES_TEST_EDIT"] != nil { editMode = .active }
            if let text = env["DAILYGAMES_TEST_PASTE"] { apply(store.handle(text)) }
            if let id = env["DAILYGAMES_TEST_OFFER"] { offer = store.games.first { $0.id == id } }
        }
        #endif
    }

    // MARK: The list

    private var gamesSection: some View {
        Section {
            ForEach(store.games) { game in
                Group {
                    if isEditing { editRow(game) } else { playRow(game) }
                }
                .listRowBackground(Color.surface)
            }
            .onMove(perform: isEditing ? { store.moveGames(from: $0, to: $1) } : nil)
            .onDelete(perform: isEditing ? { store.deleteGames(at: $0) } : nil)

            if store.games.isEmpty && !isEditing {
                Text("No games yet. Paste a result to add its game, or tap Edit.")
                    .foregroundStyle(Color.muted)
                    .listRowBackground(Color.surface)
            }
        } header: {
            // Stacked at the largest text sizes, where side by side breaks up the words.
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
            layout {
                Text(store.now.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                    .foregroundStyle(Color.muted)
                if !typeSize.isAccessibilitySize { Spacer(minLength: 8) }
                if store.currentStreak > 1 {
                    Label("\(store.currentStreak)-day streak", systemImage: "flame.fill")
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.accentColor)
                        .accessibilityLabel("Opened \(store.currentStreak) days in a row")
                }
            }
            .font(.subheadline)
            .textCase(nil)
        } footer: {
            if isEditing {
                Text("Tap a game to change its name or link. Results go into the message in this order. Your list is saved on this phone only.")
                    .foregroundStyle(Color.muted)
                    .padding(.top, 8)
            }
        }
    }

    private func playRow(_ game: Game) -> some View {
        let result = store.result(for: game)
        return Button { play(game) } label: {
            HStack(spacing: 12) {
                CheckCircle(done: result != nil)
                VStack(alignment: .leading, spacing: 1) {
                    Text(game.name)
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.ink)
                    Text(result.map { JS.split($0, "\n")[0] } ?? "Not played yet")
                        .font(.subheadline)
                        .foregroundStyle(Color.muted)
                        .lineLimit(typeSize.isAccessibilitySize ? 3 : 1)
                }
                Spacer(minLength: 8)
                if result == nil {
                    Text("Play ›")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                }
            }
            .padding(.vertical, 6)
            .contentShape(.rect)
        }
        .swipeActions(edge: .trailing) {
            if result != nil {
                Button("Clear", role: .destructive) { withAnimation { store.clearResult(game) } }
            }
        }
        .contextMenu {
            Button { play(game) } label: { Label("Play", systemImage: "play") }
            if let result {
                Button { UIPasteboard.general.string = result } label: { Label("Copy Result", systemImage: "doc.on.doc") }
                Button(role: .destructive) { withAnimation { store.clearResult(game) } } label: {
                    Label("Clear Result", systemImage: "xmark.circle")
                }
            }
        }
        .accessibilityHint(result == nil ? "Opens the game" : "Played. Swipe to clear the result.")
    }

    private func editRow(_ game: Game) -> some View {
        Button { editingGame = game } label: {
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Text(game.name)
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.ink)
                    Image(systemName: "pencil")
                        .font(.caption)
                        .foregroundStyle(Color.muted)
                }
                Text(linkLabel(game))
                    .font(.subheadline)
                    .foregroundStyle(Color.muted)
                    .lineLimit(1)
            }
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        .accessibilityLabel("Edit \(game.name)")
    }

    private func linkLabel(_ game: Game) -> String {
        if Matching.isSearch(game.url) { return "No link · Play searches for it" }
        guard let host = WebLink(game.url)?.host else { return game.url }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }

    private var addSection: some View {
        Section {
            TextField("Link, like nytimes.com/games/wordle", text: $newLink)
                .keyboardType(.URL)
                .textContentType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.next)
            TextField("Name (optional)", text: $newName)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .onSubmit(addGame)
            Button("Add Game", action: addGame)
                .fontWeight(.semibold)
                .disabled(JS.trim(newLink).isEmpty)
        } header: {
            Text("Add a game")
        }
        .listRowBackground(Color.surface)
    }

    @ViewBuilder
    private var suggestionsSection: some View {
        let suggestions = store.suggestions
        if !suggestions.isEmpty {
            Section("Starter games") {
                ForEach(suggestions) { game in
                    Button { withAnimation { store.addSuggestion(game) } } label: {
                        Label(game.name, systemImage: "plus.circle.fill")
                    }
                }
            }
            .listRowBackground(Color.surface)
        }
    }

    private var reminderSection: some View {
        Section {
            Toggle("Daily reminder", isOn: Binding(get: { reminderOn }, set: setReminder))
            if reminderOn {
                DatePicker("Time", selection: reminderTime, displayedComponents: .hourAndMinute)
            }
        } footer: {
            Text(notificationsOff
                ? "Notifications are off for Daily Games. Turn them on in Settings, then try again."
                : "A nudge at this time on days you still have games to play.")
                .foregroundStyle(Color.muted)
        }
        .listRowBackground(Color.surface)
    }

    private func setReminder(_ on: Bool) {
        guard on else {
            reminderOn = false
            return
        }
        Task {
            let allowed = await Sync.allowNotifications()
            notificationsOff = !allowed
            withAnimation { reminderOn = allowed }
        }
    }

    private var reminderTime: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: reminderMinutes / 60, minute: reminderMinutes % 60, second: 0, of: Date()) ?? Date()
        } set: { date in
            let c = Calendar.current.dateComponents([.hour, .minute], from: date)
            reminderMinutes = (c.hour ?? 20) * 60 + (c.minute ?? 0)
        }
    }

    // MARK: The bottom bar

    /// Side by side, or stacked at the largest text sizes so Paste has room to show its label. The system Paste
    /// button draws nothing when its label doesn't fit.
    private var bottomBar: some View {
        let stacked = typeSize.isAccessibilitySize
        let layout = stacked ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
        let height: CGFloat = stacked ? 88 : 52
        return layout {
            PasteControl(prominent: !store.allDone) { text in
                apply(store.handle(text))
            }
            .id(store.allDone)
            .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
            .phaseAnimator([1.0, 1.04, 1.0, 1.04, 1.0], trigger: nudges) { content, scale in
                content.scaleEffect(scale)
            } animation: { _ in .easeInOut(duration: 0.22) }
            .accessibilityLabel("Paste result")

            ShareLink(item: store.message) {
                Text(store.allDone ? "Send all" : "Send \(store.doneCount)/\(store.games.count)")
            }
            .buttonStyle(BarButtonStyle(prominent: store.allDone))
            .disabled(store.doneCount == 0)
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

    // MARK: Actions

    /// Games with their own app (like the NYT's) open there, as they do from the website: the app's Share gives
    /// the full result ("I solved the … Mini Crossword in 4:35!"), where its web page shares only a link. Other
    /// games open here.
    private func play(_ game: Game) {
        store.lastOpened = game.id
        caught = nil
        offer = nil
        clipboardMark = UIPasteboard.general.changeCount
        guard let url = URL(string: game.url) else {
            playing = game
            return
        }
        UIApplication.shared.open(url, options: [.universalLinksOnly: true]) { opened in
            if opened { away = game.id } else { playing = game }
        }
    }

    /// Back from a game's own app: offer to paste its result, or nudge Paste.
    private func cameBack() {
        guard let id = away else { return }
        away = nil
        missingResult(id)
    }

    /// Back from a game: add the result it shared, or offer to paste one it copied, or nudge Paste.
    private func browserClosed() {
        store.checkDay()
        if let text = caught {
            caught = nil
            apply(store.handle(text))
        } else if let id = store.lastOpened {
            missingResult(id)
        }
    }

    /// Back from a game without its result. If something's been copied since it opened, that's most likely the
    /// result, so offer to paste it. Checking doesn't read the clipboard, so iOS doesn't ask about pasting.
    private func missingResult(_ id: String) {
        guard let game = store.games.first(where: { $0.id == id }), store.result(for: game) == nil else { return }
        let pasteboard = UIPasteboard.general
        if pasteboard.changeCount != clipboardMark && pasteboard.hasStrings {
            withAnimation(.snappy) { offer = game }
        } else {
            nudges += 1
        }
    }

    private func offerCard(_ game: Game) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text("Copied your \(game.name) result?")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.ink)
                Text("Paste it to add it.")
                    .font(.footnote)
                    .foregroundStyle(Color.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            PasteControl(prominent: true, iconOnly: typeSize.isAccessibilitySize) { text in
                withAnimation { offer = nil }
                apply(store.handle(text))
            }
            .frame(width: typeSize.isAccessibilitySize ? 52 : 104, height: 44)
            Button { withAnimation { offer = nil } } label: {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Color.muted)
                    .frame(width: 28, height: 44)
                    .contentShape(.rect)
            }
            .accessibilityLabel("Dismiss")
        }
        .padding(.leading, 16)
        .padding(.trailing, 6)
        .padding(.vertical, 10)
        .background(Color.surface, in: .rect(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.14), radius: 14, y: 4)
        .padding(.horizontal, 16)
    }

    private func apply(_ feedback: Feedback) {
        switch feedback {
        case .toast(let toast): show(toast)
        case .pick(let pick): self.pick = pick
        }
    }

    private func show(_ toast: Toast) {
        withAnimation(.snappy) { self.toast = toast }
        if toast.success { successes += 1 }
    }

    /// Change, for a game just added, or Play for the next game.
    private func act(on toast: Toast) {
        withAnimation { self.toast = nil }
        if let newGame = toast.newGame {
            pick = store.undo(newGame)
        } else if let next = toast.next {
            play(next)
        }
    }

    private func addGame() {
        let result = store.addGame(link: newLink, name: newName)
        if result.added {
            newLink = ""
            newName = ""
        }
        show(Toast(message: result.message))
    }
}

#Preview {
    ContentView().environment(Store(defaults: UserDefaults(suiteName: "preview")!))
}
