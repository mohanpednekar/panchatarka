import SwiftUI
import PuzzleFeel

/// The one door to haptics and sound: views name a `BoardFeel`, the shared player does the rest.
/// Both switches are PanchaTarka's own and are on until the player turns them off.
@MainActor enum PanchaFeel {
    static let hapticsKey = "panchatarka.settings.haptics.v1"
    static let soundKey = "panchatarka.settings.sound.v1"

    private static let player = FeelPlayer(isHapticsOn: { isOn(hapticsKey) }, isSoundOn: { isOn(soundKey) })

    static func play(_ event: BoardFeel) { player.play(event) }

    /// The feel of a tool button, by its symbol. A hint is felt when it lands, not when asked.
    static func playTool(_ symbol: String) {
        switch symbol {
        case "arrow.uturn.backward": play(.undo)
        case "eraser": play(.clear)
        case "lightbulb": break
        default: play(.toggle)
        }
    }

    /// A board move that landed. Undo and Erase are felt where they are tapped.
    static func playLanded(_ move: LocalDailyMove) {
        switch move {
        case .squareEnter(_, let value), .knightEnter(_, let value):
            if value != nil { play(.place) }
        case .undo: break
        case .loopSet, .loopCycle: play(.place)
        case .hunt, .relay, .mill, .leap, .bagh, .sow, .step: play(.move)
        }
    }

    private static func isOn(_ key: String) -> Bool { UserDefaults.standard.object(forKey: key) as? Bool ?? true }
}

extension View {
    /// Felt when the player picks a cell or piece; clearing the selection is silent.
    func panchaSelectFeedback<Value: Equatable>(_ selection: Value?) -> some View {
        onChange(of: selection) { _, new in
            if new != nil { PanchaFeel.play(.select) }
        }
    }
}

/// One typed destination shared by all admitted hub roots. It is not a tab or
/// a puzzle route, so opening Settings never starts a game.
enum PanchaSettingsRoute: Hashable { case settings }

struct PanchaSettingsGear: View {
    var body: some View {
        // Ordinary navigation stays silent, as for the other hub links. The
        // system handles activation, including VoiceOver and switch control.
        NavigationLink(value: PanchaSettingsRoute.settings) {
            Label("Settings", systemImage: "gearshape")
                .labelStyle(.iconOnly)
                .font(.title3.weight(.semibold))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .accessibilityLabel("Settings")
        .accessibilityHint("Opens game preferences")
    }
}

struct PanchaSettingsView: View {
    @AppStorage(PanchaFeel.hapticsKey) private var haptics = true
    @AppStorage(PanchaFeel.soundKey) private var sound = true

    var body: some View {
        Form {
            Section("Feedback") {
                Toggle("Haptic feedback", isOn: $haptics).panchaListRow()
                Toggle("Sound effects", isOn: $sound).panchaListRow()
            }
#if !PANCHATARKA_PUBLIC
            // The public build has no daily to be reminded of.
            PanchaReminderSection()
#endif
        }
        .panchaListTheme()
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}
