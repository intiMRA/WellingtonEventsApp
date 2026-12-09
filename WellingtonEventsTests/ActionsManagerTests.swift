import Testing
import Foundation
@testable import WellingtonEvents

private struct RepositoryFailure: Error {}

private actor RecordingEventsRepository: EventsRepository {
    var favourites: [EventInfo]
    var calendar: [EventInfo]
    var shouldFail = false
    private(set) var deletedFavouriteIds: [[String]] = []
    private(set) var deletedCalendarIds: [[String]] = []

    init(favourites: [EventInfo] = [], calendar: [EventInfo] = []) {
        self.favourites = favourites
        self.calendar = calendar
    }

    func failNextCalls() {
        shouldFail = true
    }

    func fetchEvents(cachePolicy: CachePolicy) async throws(EventsRepositoryError) -> EventsResponse? { nil }
    func canFetchFromCache() -> Bool { false }

    func saveToFavorites(event: EventInfo) throws {
        guard !shouldFail else { throw RepositoryFailure() }
        favourites.append(event)
    }

    func retrieveFavorites() throws -> [EventInfo] { favourites }

    func deleteFromFavorites(event: EventInfo) throws {
        guard !shouldFail else { throw RepositoryFailure() }
        favourites.removeAll { $0.id == event.id }
    }

    func deleteFromFavorites(eventIds: [String]) throws {
        deletedFavouriteIds.append(eventIds)
    }

    func didSaveToCalendar(event: EventInfo) throws {
        calendar.append(event)
    }

    func retrieveSavedToCalendar() throws -> [EventInfo] { calendar }

    func didDeleteFromCalendar(event: EventInfo) throws {
        calendar.removeAll { $0.id == event.id }
    }

    func didDeleteFromCalendar(eventIds: [String]) throws {
        deletedCalendarIds.append(eventIds)
    }
}

@MainActor
struct ActionsManagerTests {

    private func makeEvent(id: String) -> EventInfo {
        EventInfo(
            id: id,
            name: "Event \(id)",
            description: "desc",
            imageUrl: nil,
            venue: "Venue",
            dates: [Date.tomorrow()],
            displayDate: "",
            url: "https://example.com/\(id)",
            source: "Source",
            labels: ["Music"],
            location: nil)
    }

    @Test func setUpDeletesSavedEventsThatLeftTheFeed() async {
        let kept = makeEvent(id: "kept")
        let gone = makeEvent(id: "gone")
        let repository = RecordingEventsRepository(favourites: [kept, gone], calendar: [gone])
        let manager = ActionsManager(repository: repository)

        await manager.setUp(events: [kept])

        #expect(await repository.deletedFavouriteIds == [["gone"]])
        #expect(await repository.deletedCalendarIds == [["gone"]])
    }

    @Test func setUpDropsEventsThatLeftTheFeedFromMemory() async {
        let kept = makeEvent(id: "kept")
        let gone = makeEvent(id: "gone")
        let manager = ActionsManager(repository: RecordingEventsRepository(favourites: [kept, gone], calendar: [kept, gone]))

        await manager.setUp(events: [kept])

        #expect(manager.isEventFavourited(id: "kept"))
        #expect(!manager.isEventFavourited(id: "gone"))
        #expect(manager.isEventInCalendar(id: "kept"))
        #expect(!manager.isEventInCalendar(id: "gone"))
    }

    @Test func setUpLoadsFavouritesAndCalendarState() async {
        let favourite = makeEvent(id: "favourite")
        let inCalendar = makeEvent(id: "in-calendar")
        let manager = ActionsManager(repository: RecordingEventsRepository(favourites: [favourite], calendar: [inCalendar]))

        await manager.setUp(events: [favourite, inCalendar])

        #expect(manager.isEventFavourited(id: "favourite"))
        #expect(manager.isEventInCalendar(id: "in-calendar"))
        #expect(!manager.isEventFavourited(id: "in-calendar"))
    }

    @Test func setUpWithEmptyFeedKeepsSavedEvents() async {
        let repository = RecordingEventsRepository(favourites: [makeEvent(id: "favourite")])
        let manager = ActionsManager(repository: repository)

        await manager.setUp(events: [])

        #expect(await repository.deletedFavouriteIds.isEmpty)
        #expect(await repository.deletedCalendarIds.isEmpty)
    }

    @Test func savingFavouriteUpdatesStateWithoutError() async {
        let event = makeEvent(id: "1")
        let repository = RecordingEventsRepository()
        let manager = ActionsManager(repository: repository)
        var reportedError: String?

        let saved = await manager.saveToFavorites(event: event) { _, message in reportedError = message }

        #expect(saved)
        #expect(manager.isEventFavourited(id: "1"))
        #expect(await repository.favourites.map(\.id) == ["1"])
        #expect(reportedError == nil)
    }

    @Test func failedFavouriteSaveReportsErrorAndLeavesStateUnchanged() async {
        let repository = RecordingEventsRepository()
        await repository.failNextCalls()
        let manager = ActionsManager(repository: repository)
        var reportedError: String?

        let saved = await manager.saveToFavorites(event: makeEvent(id: "1")) { _, message in reportedError = message }

        #expect(!saved)
        #expect(!manager.isEventFavourited(id: "1"))
        #expect(reportedError == AlertMessages.addFavoritesFail.message)
    }

    @Test func deletingFavouriteRemovesIt() async {
        let event = makeEvent(id: "1")
        let repository = RecordingEventsRepository(favourites: [event])
        let manager = ActionsManager(repository: repository)
        await manager.setUp(events: [event])

        let deleted = await manager.deleteFromFavorites(event: event) { _, _ in }

        #expect(deleted)
        #expect(!manager.isEventFavourited(id: "1"))
        #expect(await repository.favourites.isEmpty)
    }

    @Test func failedFavouriteDeleteReportsErrorAndKeepsIt() async {
        let event = makeEvent(id: "1")
        let repository = RecordingEventsRepository(favourites: [event])
        let manager = ActionsManager(repository: repository)
        await manager.setUp(events: [event])
        await repository.failNextCalls()
        var reportedError: String?

        let deleted = await manager.deleteFromFavorites(event: event) { _, message in reportedError = message }

        #expect(!deleted)
        #expect(manager.isEventFavourited(id: "1"))
        #expect(reportedError == AlertMessages.deleteFavoritesFail.message)
    }
}
