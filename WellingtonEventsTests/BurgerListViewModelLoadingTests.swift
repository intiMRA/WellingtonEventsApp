import Testing
import Foundation
@testable import WellingtonEvents

private actor RecordingBurgerRepository: BurgerRepositoryProtocol {
    private let result: Result<BurgerResponse, BurgerRepositoryError>
    private(set) var requestedPolicies: [CachePolicy] = []

    init(result: Result<BurgerResponse, BurgerRepositoryError>) {
        self.result = result
    }

    func fetchBurgers(cachePolicy: CachePolicy) async throws(BurgerRepositoryError) -> BurgerResponse {
        requestedPolicies.append(cachePolicy)
        return try result.get()
    }
    func getFavoriteBurgers() async -> [BurgerModel] { [] }
    func addFavoriteBurger(_ burger: BurgerModel) async throws {}
    func removeFavoriteBurger(_ burger: BurgerModel) async throws {}
}

private struct FetchFailure: Error {}

@MainActor
struct BurgerListViewModelLoadingTests {
    private static let burger = BurgerModel(
        id: "burger-1",
        name: "Test Burger",
        image: "https://example.com/image.jpg",
        description: "A test burger",
        price: 18,
        beerMatchPrice: nil,
        mealAvailable: "Lunch & Dinner",
        beerMatch: "Pale Ale",
        venue: "Test Venue",
        coordinates: Location(lat: -41.29, long: 174.78),
        sidesIncluded: false,
        mainProtein: "Beef",
        dietaryRequirements: [],
        url: "https://example.com/burger")

    private static let response = BurgerResponse(
        burgers: [burger],
        filters: .init(dietaryRequirements: [], priceRange: .init(min: 10, max: 30), beerMatch: [], proteins: []))

    @Test func needsInitialLoadUntilBurgersAreFetched() async {
        let viewModel = BurgerListViewModel(repository: RecordingBurgerRepository(result: .success(Self.response)))
        #expect(viewModel.needsInitialLoad)

        await viewModel.fetchBurgers(cachePolicy: .useCacheIfFresh)

        #expect(!viewModel.needsInitialLoad)
        #expect(viewModel.burgers.map(\.id) == ["burger-1"])
        #expect(viewModel.allBurgers.map(\.id) == ["burger-1"])
    }

    @Test func stillNeedsInitialLoadWhenFetchFails() async {
        let repository = RecordingBurgerRepository(result: .failure(.failedToFetchResponse(underlying: FetchFailure())))
        let viewModel = BurgerListViewModel(repository: repository)

        await viewModel.fetchBurgers(cachePolicy: .useCacheIfFresh)

        #expect(viewModel.needsInitialLoad)
        #expect(viewModel.burgers.isEmpty)
    }

    @Test func fetchPassesTheCachePolicyToTheRepository() async {
        let repository = RecordingBurgerRepository(result: .success(Self.response))
        let viewModel = BurgerListViewModel(repository: repository)

        await viewModel.fetchBurgers(cachePolicy: .useCacheIfFresh)
        await viewModel.fetchBurgers(cachePolicy: .reloadIgnoringCache)

        #expect(await repository.requestedPolicies == [.useCacheIfFresh, .reloadIgnoringCache])
    }
}
