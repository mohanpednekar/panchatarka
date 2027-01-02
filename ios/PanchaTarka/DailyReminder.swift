import Foundation

/// The shared reminder rules, scheduled the way Puzzall does it: opt-in, at most one
/// quiet alert a day between 09:00 and 20:00 local time, for today only, and only
/// while today's daily is still open. Pure policy; `PanchaReminders` talks to the system.
enum DailyReminder {
    static let enabledKey = "panchatarka.reminders.enabled.v1"
    static let minuteKey = "panchatarka.reminders.minute.v1"
    static let reservedKey = "panchatarka.reminders.reservedFire.v1"
    static let requestID = "panchatarka.daily.reminder.v1"
    static let defaultMinute = 18 * 60 + 30
    static let firstMinute = 9 * 60
    static let lastMinute = 20 * 60 - 1

    static func clamped(_ minute: Int) -> Int { min(lastMinute, max(firstMinute, minute)) }

    /// When today's reminder should fire, or nil for none. `today` is the day of the
    /// puzzles on show, in their pinned time zone; `lastReserved` is the fire time last
    /// handed to the system, so a delivered alert is not repeated the same day.
    static func fire(now: Date, calendar input: Calendar = .current, minute: Int, lastReserved: Date?,
                     today: LocalDailyDay, garden: DailyGarden) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = input.timeZone
        if let lastReserved, lastReserved <= now, calendar.isDate(lastReserved, inSameDayAs: now) { return nil }
        guard !garden.summary(today: DailyGarden.number(today)).todayDone else { return nil }
        let time = clamped(minute)
        guard let fire = calendar.date(bySettingHour: time / 60, minute: time % 60, second: 0,
                                       of: calendar.startOfDay(for: now), matchingPolicy: .strict,
                                       repeatedTimePolicy: .first, direction: .forward),
              fire > now, calendar.isDate(fire, inSameDayAs: now),
              // Never promise puzzles that will have rolled over by then.
              LocalDailyCalendar(timeZoneID: today.timeZoneID)?.day(at: fire) == today else { return nil }
        return fire
    }
}
