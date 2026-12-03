import Testing
import Foundation
@testable import WellingtonEvents

struct DateFormattingTests {
    private let calendar = Date.calendar
    private let sunday = 1
    private let monday = 2
    private let saturday = 7
    private let secondsPerWeek: TimeInterval = 7 * 24 * 60 * 60

    private func date(hour: Int, minute: Int) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: 2099, month: 3, day: 14, hour: hour, minute: minute)))
    }

    @Test func oneMinutePastOneIsAllDay() throws {
        #expect(try date(hour: 1, minute: 1).displayAsAllDay)
    }

    @Test(arguments: [(1, 0), (1, 2), (13, 1), (0, 1)])
    func otherTimesAreNotAllDay(hour: Int, minute: Int) throws {
        #expect(try !date(hour: hour, minute: minute).displayAsAllDay)
    }

    @Test func dashedFormatRoundTrips() throws {
        let parsed = try #require("2099-03-14-19:30".asDate(with: .yyyyMMddHHmmDashed))

        #expect(parsed.asString(with: .yyyyMMddHHmmDashed) == "2099-03-14-19:30")
        #expect(calendar.component(.hour, from: parsed) == 19)
        #expect(calendar.component(.minute, from: parsed) == 30)
    }

    @Test func tomorrowIsStartOfNextDay() throws {
        let startOfToday = calendar.startOfDay(for: .now)
        let expected = try #require(calendar.date(byAdding: .day, value: 1, to: startOfToday))

        #expect(Date.tomorrow() == expected)
    }

    @Test(arguments: 0..<7)
    func weekendRangeIsTheComingOrCurrentSaturdayAndSunday(dayOffset: Int) throws {
        let mondayNoon = try #require(calendar.date(from: DateComponents(year: 2099, month: 3, day: 16, hour: 12)))
        #expect(calendar.component(.weekday, from: mondayNoon) == monday)
        let day = try #require(calendar.date(byAdding: .day, value: dayOffset, to: mondayNoon))
        let saturdayOfThatWeek = try #require(calendar.date(byAdding: .day, value: saturday - monday, to: mondayNoon))

        let (start, end) = Date.weekEndRange(from: day)

        #expect(calendar.component(.weekday, from: start) == saturday)
        #expect(calendar.isDate(start, inSameDayAs: saturdayOfThatWeek))
        #expect(try #require(calendar.dateComponents([.day], from: start, to: end).day) == 1)
    }

    @Test func weekendRangeOnSundayCoversToday() throws {
        let sundayNoon = try #require(calendar.date(from: DateComponents(year: 2099, month: 3, day: 22, hour: 12)))
        #expect(calendar.component(.weekday, from: sundayNoon) == sunday)

        let (_, end) = Date.weekEndRange(from: sundayNoon)

        #expect(calendar.isDate(end, inSameDayAs: sundayNoon))
    }

    @Test func weekRangeStartsNowAndEndsWithinSevenDays() throws {
        let before = Date.now
        let (start, end) = Date.weekRange()

        #expect(start >= before)
        #expect(end > start)
        #expect(end.timeIntervalSince(start) <= secondsPerWeek)
    }

    @Test func nextMonthRangeCoversTheWholeNextMonth() throws {
        let (start, end) = Date.nextMonthRange()
        let nextMonth = try #require(calendar.date(byAdding: .month, value: 1, to: .now))

        #expect(calendar.component(.month, from: start) == calendar.component(.month, from: nextMonth))
        #expect(calendar.component(.day, from: start) == 1)
        #expect(calendar.component(.month, from: end) == calendar.component(.month, from: start))
        let dayAfterEnd = try #require(calendar.date(byAdding: .day, value: 1, to: end))
        #expect(calendar.component(.day, from: dayAfterEnd) == 1)
    }

    @Test func monthRangeEndsOnTheLastDayOfThisMonth() throws {
        let (_, end) = Date.monthRange()
        let dayAfterEnd = try #require(calendar.date(byAdding: .day, value: 1, to: end))

        #expect(calendar.component(.month, from: end) == calendar.component(.month, from: .now))
        #expect(calendar.component(.day, from: dayAfterEnd) == 1)
    }

    @Test func isTodayOnlyMatchesTheCurrentDay() throws {
        let yesterday = try #require(calendar.date(byAdding: .day, value: -1, to: .now))

        #expect(Date.now.isToday())
        #expect(!yesterday.isToday())
    }

    @Test func firstValidDateSkipsPastDates() throws {
        let past = Date.now.addingTimeInterval(-3600)
        let future = Date.now.addingTimeInterval(3600)

        #expect([past, future].firstValidDate == future)
        #expect([past].firstValidDate == nil)
    }
}
