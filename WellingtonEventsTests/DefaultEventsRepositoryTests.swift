import Testing
import Foundation
@testable import WellingtonEvents

private actor FakeEventsRemoteSource: EventsRemoteSource {
    private let result: Result<EventsResponse, EventsRemoteSourceError>
    private(set) var callCount = 0

    init(result: Result<EventsResponse, EventsRemoteSourceError>) {
        self.result = result
    }

    func fetchEvents() async throws(EventsRemoteSourceError) -> EventsResponse {
        callCount += 1
        return try result.get()
    }
}

private struct RemoteFailure: Error {}

struct DefaultEventsRepositoryTests {
    private typealias Keys = DefaultEventsRepository.Keys
    private let suiteName = "DefaultEventsRepositoryTests.\(UUID().uuidString)"

    /// Each caller gets its own instance of the same suite, so none is shared with the repository actor.
    private func suite() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: suiteName))
    }

    private func makeEmptySuite() throws -> UserDefaults {
        let defaults = try suite()
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }

    private func seedCache(_ defaults: UserDefaults, eventIds: [String], savedOn date: String) throws {
        defaults.set(try JSONEncoder().encode(EventsJSONFixture.response(eventIds: eventIds)), forKey: Keys.eventsResponse.rawValue)
        defaults.set(date, forKey: Keys.date.rawValue)
    }

    @Test func fetchesFromRemoteAndCachesWhenNothingIsCached() async throws {
        let remote = FakeEventsRemoteSource(result: .success(try EventsJSONFixture.response(eventIds: ["remote"])))
        let repository = DefaultEventsRepository(defaults: try makeEmptySuite(), remote: remote)

        let response = try await repository.fetchEvents(cachePolicy: .useCacheIfFresh)

        #expect(response?.events.map(\.id) == ["remote"])
        #expect(await remote.callCount == 1)
        #expect(await repository.canFetchFromCache())
        #expect(try suite().data(forKey: Keys.eventsResponse.rawValue) != nil)
    }

    @Test func usesTodaysCacheWithoutCallingRemote() async throws {
        try seedCache(try makeEmptySuite(), eventIds: ["cached"], savedOn: Date.now.asString(with: .ddMMYyyy))
        let remote = FakeEventsRemoteSource(result: .success(try EventsJSONFixture.response(eventIds: ["remote"])))
        let repository = DefaultEventsRepository(defaults: try suite(), remote: remote)

        let response = try await repository.fetchEvents(cachePolicy: .useCacheIfFresh)

        #expect(response?.events.map(\.id) == ["cached"])
        #expect(await remote.callCount == 0)
    }

    @Test func reloadIgnoringCacheCallsRemoteEvenWithTodaysCache() async throws {
        try seedCache(try makeEmptySuite(), eventIds: ["cached"], savedOn: Date.now.asString(with: .ddMMYyyy))
        let remote = FakeEventsRemoteSource(result: .success(try EventsJSONFixture.response(eventIds: ["remote"])))
        let repository = DefaultEventsRepository(defaults: try suite(), remote: remote)

        let response = try await repository.fetchEvents(cachePolicy: .reloadIgnoringCache)

        #expect(response?.events.map(\.id) == ["remote"])
        #expect(await remote.callCount == 1)
        let cached = try #require(try suite().data(forKey: Keys.eventsResponse.rawValue))
        #expect(try JSONDecoder().decode(EventsResponse.self, from: cached).events.map(\.id) == ["remote"])
    }

    @Test func reloadIgnoringCacheFallsBackToCacheWhenRemoteFails() async throws {
        try seedCache(try makeEmptySuite(), eventIds: ["cached"], savedOn: Date.now.asString(with: .ddMMYyyy))
        let remote = FakeEventsRemoteSource(result: .failure(.request(underlying: RemoteFailure())))
        let repository = DefaultEventsRepository(defaults: try suite(), remote: remote)

        let response = try await repository.fetchEvents(cachePolicy: .reloadIgnoringCache)

        #expect(response?.events.map(\.id) == ["cached"])
        #expect(await remote.callCount == 1)
    }

    @Test func refetchesWhenCacheIsFromAnotherDay() async throws {
        try seedCache(try makeEmptySuite(), eventIds: ["cached"], savedOn: "01-01-2000")
        let remote = FakeEventsRemoteSource(result: .success(try EventsJSONFixture.response(eventIds: ["remote"])))
        let repository = DefaultEventsRepository(defaults: try suite(), remote: remote)

        #expect(await !repository.canFetchFromCache())
        let response = try await repository.fetchEvents(cachePolicy: .useCacheIfFresh)

        #expect(response?.events.map(\.id) == ["remote"])
        #expect(await remote.callCount == 1)
    }

    @Test func fallsBackToStaleCacheWhenRemoteFails() async throws {
        try seedCache(try makeEmptySuite(), eventIds: ["cached"], savedOn: "01-01-2000")
        let remote = FakeEventsRemoteSource(result: .failure(.request(underlying: RemoteFailure())))
        let repository = DefaultEventsRepository(defaults: try suite(), remote: remote)

        let response = try await repository.fetchEvents(cachePolicy: .useCacheIfFresh)

        #expect(response?.events.map(\.id) == ["cached"])
        #expect(await remote.callCount == 1)
    }

    @Test func throwsFailedToFetchWhenRemoteFailsAndNothingIsCached() async throws {
        let repository = DefaultEventsRepository(
            defaults: try makeEmptySuite(),
            remote: FakeEventsRemoteSource(result: .failure(.request(underlying: RemoteFailure()))))

        await #expect {
            _ = try await repository.fetchEvents(cachePolicy: .useCacheIfFresh)
        } throws: { error in
            guard case .failedToFetchResponse = error as? EventsRepositoryError else {
                return false
            }
            return true
        }
    }

    @Test func cancellationIsNotHiddenByStaleCache() async throws {
        try seedCache(try makeEmptySuite(), eventIds: ["cached"], savedOn: "01-01-2000")
        let repository = DefaultEventsRepository(defaults: try suite(), remote: FakeEventsRemoteSource(result: .failure(.cancelled)))

        await #expect {
            _ = try await repository.fetchEvents(cachePolicy: .useCacheIfFresh)
        } throws: { error in
            guard case .cancelled = error as? EventsRepositoryError else {
                return false
            }
            return true
        }
    }

    @Test func favouritesAreSavedAndDeletedByIds() async throws {
        let events = try EventsJSONFixture.response(eventIds: ["keep", "drop"]).events
        let repository = DefaultEventsRepository(
            defaults: try makeEmptySuite(),
            remote: FakeEventsRemoteSource(result: .failure(.cancelled)))

        for event in events {
            try await repository.saveToFavorites(event: event)
        }
        try await repository.deleteFromFavorites(eventIds: ["drop"])

        #expect(await repository.retrieveFavorites().map(\.id) == ["keep"])
    }

    @Test func calendarEventsAreSavedAndDeleted() async throws {
        let event = try #require(try EventsJSONFixture.response(eventIds: ["in-calendar"]).events.first)
        let repository = DefaultEventsRepository(
            defaults: try makeEmptySuite(),
            remote: FakeEventsRemoteSource(result: .failure(.cancelled)))

        try await repository.didSaveToCalendar(event: event)
        #expect(try await repository.retrieveSavedToCalendar().map(\.id) == ["in-calendar"])

        try await repository.didDeleteFromCalendar(event: event)
        #expect(try await repository.retrieveSavedToCalendar().isEmpty)
    }
}
