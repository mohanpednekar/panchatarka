import XCTest
import PuzzleMechanics
@testable import PanchaPlay

final class DailyReminderTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Kolkata")!
        return calendar
    }
    private let today = LocalDailyDay(year: 2027, month: 1, day: 3, timeZoneID: "Asia/Kolkata")

    private func date(_ hour: Int, _ minute: Int = 0, day: Int = 3) -> Date {
        calendar.date(from: DateComponents(year: 2027, month: 1, day: day, hour: hour, minute: minute))!
    }

    private func fire(at now: Date, minute: Int = DailyReminder.defaultMinute, reserved: Date? = nil,
                      garden: DailyGarden = DailyGarden()) -> Date? {
        DailyReminder.fire(now: now, calendar: calendar, minute: minute, lastReserved: reserved,
                           today: today, garden: garden)
    }

    func testSchedulesTodayAtTheChosenTimeInsideTheWindow() {
        XCTAssertEqual(fire(at: date(8)), date(18, 30))
        XCTAssertEqual(fire(at: date(8), minute: 0), date(9))
        XCTAssertEqual(fire(at: date(8), minute: 23 * 60), date(19, 59))
    }

    func testNothingOnceTheTimeHasPassed() {
        XCTAssertNil(fire(at: date(18, 30)))
        XCTAssertNil(fire(at: date(21)))
    }

    func testNothingOnceAnyLevelIsFinishedToday() {
        var garden = DailyGarden()
        _ = garden.finish(.beginner, on: DailyGarden.number(today))
        XCTAssertNil(fire(at: date(8), garden: garden))
    }

    func testAtMostOneADayButAPendingOneCanMove() {
        XCTAssertNil(fire(at: date(10), minute: 19 * 60, reserved: date(9)))
        XCTAssertEqual(fire(at: date(10), minute: 19 * 60, reserved: date(18, 30)), date(19))
        XCTAssertEqual(fire(at: date(8), reserved: date(18, 30, day: 2)), date(18, 30))
    }

    func testNeverForAPuzzleDayThatWillHaveRolledOver() {
        XCTAssertNil(DailyReminder.fire(now: date(8), calendar: calendar, minute: DailyReminder.defaultMinute,
            lastReserved: nil, today: LocalDailyDay(year: 2027, month: 1, day: 2, timeZoneID: "Asia/Kolkata"),
            garden: DailyGarden()))
    }
}
