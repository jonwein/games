import SwiftUI

/// How it works, over the list when the app opens, until "Don't show again".
struct InstructionsView: View {
    /// Got it, and whether "Don't show again" was checked.
    let done: (Bool) -> Void
    @State private var dontShowAgain = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .accessibilityHidden(true)
            // Scrolls only if it doesn't fit, at the largest text sizes.
            ViewThatFits(in: .vertical) {
                card
                ScrollView { card }.scrollBounceBehavior(.basedOnSize)
            }
            .padding(24)
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("How it works")
                .font(.title3.weight(.bold))
                .foregroundStyle(Color.ink)
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 10) {
                Text("Tap a game to play it.")
                Text("When you tap Share at the end, your result lands here.")
                Text("Played it somewhere else? Copy the result and tap Paste.")
                Text("Tap Edit to add, remove, or reorder games.")
            }
            .foregroundStyle(Color.ink)
            .fixedSize(horizontal: false, vertical: true)
            Toggle("Don't show again", isOn: $dontShowAgain)
                .toggleStyle(Checkbox())
            Button("Got It") { done(dontShowAgain) }
                .buttonStyle(BarButtonStyle(prominent: true))
        }
        .padding(20)
        .frame(maxWidth: 420)
        .background(Color.surface, in: .rect(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 20, y: 6)
        .accessibilityAddTraits(.isModal)
    }
}

/// A checkbox, for a Toggle.
private struct Checkbox: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(spacing: 10) {
                Image(systemName: configuration.isOn ? "checkmark.square.fill" : "square")
                    .font(.title3)
                    .foregroundStyle(configuration.isOn ? Color.accentColor : Color.muted)
                configuration.label
                    .foregroundStyle(Color.ink)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
    }
}
