import Testing
import Foundation
@testable import WellingtonEvents

private actor RecordingFetchRepository: EventsRepository {
    private let result: Result<EventsResponse?, EventsRepositoryError>
    private(set) var requestedPolicies: [CachePolicy] = []

    init(result: Result<EventsResponse?, EventsRepositoryError>) {
        self.result = result
    }

    func fetchEvents(cachePolicy: CachePolicy) async throws(EventsRepositoryError) -> EventsResponse? {
        requestedPolicies.append(cachePolicy)
        return try result.get()
    }
    func saveToFavorites(event: EventInfo) throws {}
    func retrieveFavorites() throws -> [EventInfo] { [] }
    func deleteFromFavorites(event: EventInfo) throws {}
    func deleteFromFavorites(eventIds: [String]) throws {}
    func didSaveToCalendar(event: EventInfo) throws {}
    func retrieveSavedToCalendar() throws -> [EventInfo] { [] }
    func didDeleteFromCalendar(event: EventInfo) throws {}
    func didDeleteFromCalendar(eventIds: [String]) throws {}
    func canFetchFromCache() -> Bool { true }
}

private struct FetchFailure: Error {}

@MainActor
struct ListViewModelLoadingTests {
    @Test func needsInitialLoadUntilEventsAreFetched() async throws {
        let repository = RecordingFetchRepository(result: .success(try EventsJSONFixture.response(eventIds: ["one"])))
        let viewModel = ListViewModel(repository: repository)
        #expect(viewModel.needsInitialLoad)

        await viewModel.fetchEvents(cachePolicy: .useCacheIfFresh)

        #expect(!viewModel.needsInitialLoad)
        #expect(viewModel.events.map(\.id) == ["one"])
    }

    @Test func stillNeedsInitialLoadWhenFetchFails() async {
        let repository = RecordingFetchRepository(result: .failure(.failedToFetchResponse(underlying: .request(underlying: FetchFailure()))))
        let viewModel = ListViewModel(repository: repository)

        await viewModel.fetchEvents(cachePolicy: .useCacheIfFresh)

        #expect(viewModel.needsInitialLoad)
    }

    @Test func refetchingDoesNotDuplicateDisplayFilters() async throws {
        let repository = RecordingFetchRepository(result: .success(try EventsJSONFixture.response(eventIds: ["one"])))
        let viewModel = ListViewModel(repository: repository)

        await viewModel.fetchEvents(cachePolicy: .useCacheIfFresh)
        await viewModel.fetchEvents(cachePolicy: .reloadIgnoringCache)

        #expect(viewModel.displayFilters.filter { $0 == .eventType }.count == 1)
        #expect(viewModel.displayFilters.filter { $0 == .source }.count == 1)
    }

    @Test func fetchPassesTheCachePolicyToTheRepository() async throws {
        let repository = RecordingFetchRepository(result: .success(try EventsJSONFixture.response(eventIds: ["one"])))
        let viewModel = ListViewModel(repository: repository)

        await viewModel.setup()
        await viewModel.fetchEvents(cachePolicy: .reloadIgnoringCache)

        #expect(await repository.requestedPolicies == [.useCacheIfFresh, .reloadIgnoringCache])
    }
}
