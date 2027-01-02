import Combine
import SwiftUI
import UIKit
import UserNotifications

/// Device-local notifications only. Permission is asked from Settings, never at launch.
@MainActor enum PanchaReminders {
    private static var latest: Task<Void, Never>?

    static func allowed() async -> Bool {
        let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        return status == .authorized || status == .provisional || status == .ephemeral
    }

    /// Called only by the Settings switch.
    static func requestPermission() async -> Bool {
        if await allowed() { return true }
        return (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert])) == true
    }

    /// One at a time, in order, so an older state cannot replace a newer one.
    static func reconcile(today: LocalDailyDay?, garden: DailyGarden) {
        let previous = latest
        latest = Task {
            await previous?.value
            await apply(today: today, garden: garden)
        }
    }

    private static func apply(today: LocalDailyDay?, garden: DailyGarden) async {
        let center = UNUserNotificationCenter.current()
        let defaults = UserDefaults.standard
        let reserved = defaults.object(forKey: DailyReminder.reservedKey) as? Date
        // A cancelled reminder never fired, so it does not use up the day.
        func cancel() {
            center.removePendingNotificationRequests(withIdentifiers: [DailyReminder.requestID])
            if let reserved, reserved > Date() { defaults.removeObject(forKey: DailyReminder.reservedKey) }
        }
        guard defaults.bool(forKey: DailyReminder.enabledKey), await allowed() else { return cancel() }
        // Today's puzzles are not loaded yet: leave whatever is scheduled.
        guard let today else { return }
        let minute = defaults.object(forKey: DailyReminder.minuteKey) as? Int ?? DailyReminder.defaultMinute
        guard let fire = DailyReminder.fire(now: Date(), minute: minute, lastReserved: reserved,
                                            today: today, garden: garden) else { return cancel() }
        let content = UNMutableNotificationContent()
        content.title = "PanchaTarka"
        content.body = "Today’s five puzzles are ready."
        content.interruptionLevel = .passive
        let interval = fire.timeIntervalSinceNow
        guard interval > 0 else { return }
        // The same identifier replaces the pending request.
        do {
            try await center.add(UNNotificationRequest(identifier: DailyReminder.requestID, content: content,
                trigger: UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)))
            defaults.set(fire, forKey: DailyReminder.reservedKey)
        } catch {
            cancel()
        }
    }
}

/// Reschedules whenever the daily, the record, the settings or the app's state change.
@MainActor struct PanchaReminderSync: ViewModifier {
    @ObservedObject var model: DailyHubModel
    @ObservedObject private var store = DailyGardenStore.shared
    @AppStorage(DailyReminder.enabledKey) private var enabled = false
    @AppStorage(DailyReminder.minuteKey) private var minute = DailyReminder.defaultMinute
    @Environment(\.scenePhase) private var scenePhase

    init(model: DailyHubModel) { _model = ObservedObject(wrappedValue: model) }

    private struct Inputs: Equatable {
        var today: LocalDailyDay?
        var garden: DailyGarden
        var enabled: Bool
        var minute: Int
        var active: Bool
    }

    private var inputs: Inputs {
        var today: LocalDailyDay?
        if case .ready(let presentation) = model.phase { today = presentation.session.token.admission.day }
        return Inputs(today: today, garden: store.garden, enabled: enabled, minute: minute,
                      active: scenePhase == .active)
    }

    func body(content: Content) -> some View {
        content
            .onChange(of: inputs, initial: true) { _, value in
                if value.active { PanchaReminders.reconcile(today: value.today, garden: value.garden) }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                PanchaReminders.reconcile(today: inputs.today, garden: inputs.garden)
            }
    }
}

/// The Settings rows. Off until the player turns it on.
@MainActor struct PanchaReminderSection: View {
    @AppStorage(DailyReminder.enabledKey) private var enabled = false
    @AppStorage(DailyReminder.minuteKey) private var minute = DailyReminder.defaultMinute
    @Environment(\.scenePhase) private var scenePhase
    @State private var blocked = false

    var body: some View {
        Section {
            Toggle("Daily reminder", isOn: Binding(get: { enabled }, set: { turn($0) })).panchaListRow()
            if enabled {
                DatePicker("Time", selection: time, in: date(DailyReminder.firstMinute)...date(DailyReminder.lastMinute),
                           displayedComponents: .hourAndMinute).panchaListRow()
            }
        } header: {
            Text("Reminders")
        } footer: {
            Text(blocked ? "Notifications are off for PanchaTarka. Allow them in the Settings app."
                 : "At most one quiet alert a day, on days you’ve opened PanchaTarka and not yet finished a daily set.")
        }
        .task(id: scenePhase) { if enabled { blocked = await !PanchaReminders.allowed() } }
    }

    private func turn(_ on: Bool) {
        guard on else { enabled = false; blocked = false; return }
        // Switch on only once permission is there, so scheduling sees both together.
        Task {
            let granted = await PanchaReminders.requestPermission()
            enabled = granted
            blocked = !granted
        }
    }

    private func date(_ minute: Int) -> Date {
        Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date()) ?? Date()
    }

    private var time: Binding<Date> {
        Binding(get: { date(DailyReminder.clamped(minute)) }, set: { value in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: value)
            minute = DailyReminder.clamped((parts.hour ?? 18) * 60 + (parts.minute ?? 30))
        })
    }
}
