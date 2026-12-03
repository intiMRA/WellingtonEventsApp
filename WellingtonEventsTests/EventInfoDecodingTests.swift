import Testing
import Foundation
@testable import WellingtonEvents

struct EventInfoDecodingTests {

    private func decodeEvent(_ json: String) throws -> EventInfo {
        try JSONDecoder().decode(EventInfo.self, from: Data(json.utf8))
    }

    @Test func decodesDatesInTheDashedFormat() throws {
        let event = try decodeEvent(EventsJSONFixture.eventJSON(dates: [EventsJSONFixture.futureDate]))

        let expected = try #require(EventsJSONFixture.futureDate.asDate(with: .yyyyMMddHHmmDashed))
        #expect(event.dates == [expected])
    }

    @Test func dropsPastDates() throws {
        let event = try decodeEvent(EventsJSONFixture.eventJSON(dates: [EventsJSONFixture.pastDate, EventsJSONFixture.futureDate]))

        #expect(event.dates.count == 1)
        #expect(event.dates.allSatisfy { $0 > .now })
    }

    @Test func dropsUnparseableDates() throws {
        let event = try decodeEvent(EventsJSONFixture.eventJSON(dates: ["14/03/2099", EventsJSONFixture.futureDate]))

        #expect(event.dates.count == 1)
    }

    @Test func removesDuplicateDatesKeepingOrder() throws {
        let event = try decodeEvent(EventsJSONFixture.eventJSON(dates: [
            EventsJSONFixture.laterFutureDate,
            EventsJSONFixture.futureDate,
            EventsJSONFixture.laterFutureDate,
        ]))

        let later = try #require(EventsJSONFixture.laterFutureDate.asDate(with: .yyyyMMddHHmmDashed))
        let earlier = try #require(EventsJSONFixture.futureDate.asDate(with: .yyyyMMddHHmmDashed))
        #expect(event.dates == [later, earlier])
    }

    @Test func rebuildsPlusMoreDisplayDateWhenOnlyOneDateRemains() throws {
        let event = try decodeEvent(EventsJSONFixture.eventJSON(
            dates: [EventsJSONFixture.pastDate, EventsJSONFixture.futureDate],
            displayDate: "Sat 01 Jan + more"))

        let remaining = try #require(EventsJSONFixture.futureDate.asDate(with: .yyyyMMddHHmmDashed))
        #expect(event.displayDate == remaining.asString(with: .eeeddmmmSpaced))
    }

    @Test func keepsPlusMoreDisplayDateWhenSeveralDatesRemain() throws {
        let event = try decodeEvent(EventsJSONFixture.eventJSON(
            dates: [EventsJSONFixture.futureDate, EventsJSONFixture.laterFutureDate],
            displayDate: "Sat 14 Mar + more"))

        #expect(event.displayDate == "Sat 14 Mar + more")
    }

    @Test func decodesCoordinatesKeyIntoLocation() throws {
        let event = try decodeEvent(EventsJSONFixture.eventJSON(coordinates: Location(lat: -41.29, long: 174.78)))

        #expect(event.location == Location(lat: -41.29, long: 174.78))
    }

    @Test func missingCoordinatesGiveNoLocation() throws {
        let event = try decodeEvent(EventsJSONFixture.eventJSON(coordinates: nil))

        #expect(event.location == nil)
    }

    @Test func encodingRoundTripsDatesLabelsAndLocation() throws {
        let original = try decodeEvent(EventsJSONFixture.eventJSON(
            dates: [EventsJSONFixture.futureDate, EventsJSONFixture.laterFutureDate],
            labels: ["Music", "Outdoors"]))

        let roundTripped = try JSONDecoder().decode(EventInfo.self, from: JSONEncoder().encode(original))

        #expect(roundTripped.dates == original.dates)
        #expect(roundTripped.labels == ["Music", "Outdoors"])
        #expect(roundTripped.location == original.location)
        #expect(roundTripped.displayDate == original.displayDate)
    }

    @Test func responseDecodesFilters() throws {
        let response = try JSONDecoder().decode(
            EventsResponse.self,
            from: EventsJSONFixture.responseJSON(events: [EventsJSONFixture.eventJSON()]))

        #expect(response.filters == .init(eventTypes: ["Music"], sources: ["Eventfinda"]))
        #expect(response.events.map(\.id) == ["event-1"])
    }

    @Test func responseWithoutFiltersDecodesNilFilters() throws {
        let response = try JSONDecoder().decode(
            EventsResponse.self,
            from: EventsJSONFixture.responseJSON(events: [EventsJSONFixture.eventJSON()], includeFilters: false))

        #expect(response.filters == nil)
    }
}
