//
//  ReportCategoryViewModelTests.swift
//  WellingtonEventsTests
//
//  Created by ialbuquerque on 10/08/2026.
//

import Testing
import Foundation
@testable import WellingtonEvents

private actor FakeEventsRepository: EventsRepository {
    private(set) var reportedCategory: CategoryReport?
    private let shouldThrow: Bool

    init(shouldThrow: Bool = false) {
        self.shouldThrow = shouldThrow
    }

    func report(category report: CategoryReport) async throws {
        reportedCategory = report
        if shouldThrow {
            throw CategoryReportError.failed
        }
    }

    func fetchEvents(cachePolicy: CachePolicy) async throws(EventsRepositoryError) -> EventsResponse? { nil }
    func saveToFavorites(event: EventInfo) throws {}
    func retrieveFavorites() throws -> [EventInfo] { [] }
    func deleteFromFavorites(event: EventInfo) throws {}
    func deleteFromFavorites(eventIds: [String]) throws {}
    func didSaveToCalendar(event: EventInfo) throws {}
    func retrieveSavedToCalendar() throws -> [EventInfo] { [] }
    func didDeleteFromCalendar(event: EventInfo) throws {}
    func didDeleteFromCalendar(eventIds: [String]) throws {}
    func canFetchFromCache() -> Bool { false }
}

struct ReportCategoryViewModelTests {

    private func makeEvent(
        id: String = "event-1",
        name: String = "Jazz Night",
        url: String = "https://example.com/jazz",
        labels: [String] = ["Music"]
    ) -> EventInfo {
        EventInfo(
            id: id,
            name: name,
            description: "A description",
            imageUrl: nil,
            venue: "Test Venue, Wellington",
            dates: [],
            displayDate: "Fri 10 Aug",
            url: url,
            source: "Eventfinda",
            labels: labels,
            location: nil
        )
    }

    @MainActor
    private func makeViewModel(
        event: EventInfo? = nil,
        eventTypes: [String] = ["Music", "Theatre", "Food"],
        repository: EventsRepository? = nil,
        onDismiss: @escaping () -> Void = {}
    ) -> ReportCategoryViewModel {
        ReportCategoryViewModel(
            event: event ?? makeEvent(),
            eventTypes: eventTypes,
            repository: repository,
            dismiss: onDismiss)
    }

    @Test @MainActor func toggleAddsAndRemovesCategory() {
        let viewModel = makeViewModel()

        viewModel.toggle("Theatre")
        #expect(viewModel.isSelected("Theatre"))

        viewModel.toggle("Theatre")
        #expect(!viewModel.isSelected("Theatre"))
    }

    @Test @MainActor func canSubmitRequiresCategoryOrNote() {
        let viewModel = makeViewModel()
        #expect(!viewModel.canSubmit)

        viewModel.note = "   \n  "
        #expect(!viewModel.canSubmit)

        viewModel.note = "Actually it's theatre"
        #expect(viewModel.canSubmit)

        viewModel.note = ""
        viewModel.toggle("Theatre")
        #expect(viewModel.canSubmit)
    }

    @Test @MainActor func reportCapturesEventAndSelection() {
        let event = makeEvent(id: "abc", name: "Jazz Night", url: "https://example.com/jazz", labels: ["Music"])
        let viewModel = makeViewModel(event: event)
        viewModel.toggle("Theatre")
        viewModel.toggle("Food")
        viewModel.note = "  Wrong genre  "

        let report = viewModel.report
        #expect(report.eventId == "abc")
        #expect(report.eventName == "Jazz Night")
        #expect(report.eventURL == "https://example.com/jazz")
        #expect(report.currentCategories == ["Music"])
        #expect(report.suggestedCategories == ["Food", "Theatre"])
        #expect(report.note == "Wrong genre")
    }

    @Test @MainActor func submitSendsReportThenDismisses() async {
        var dismissed = false
        let repository = FakeEventsRepository()
        let viewModel = makeViewModel(repository: repository, onDismiss: { dismissed = true })
        viewModel.toggle("Theatre")

        await viewModel.submit()

        #expect(dismissed)
        #expect(viewModel.route == nil)
        #expect(!viewModel.isSending)
        #expect(await repository.reportedCategory?.suggestedCategories == ["Theatre"])
    }

    @Test @MainActor func submitDoesNothingWhenNothingSelected() async {
        var dismissed = false
        let repository = FakeEventsRepository()
        let viewModel = makeViewModel(repository: repository, onDismiss: { dismissed = true })

        await viewModel.submit()

        #expect(!dismissed)
        #expect(viewModel.route == nil)
        #expect(await repository.reportedCategory == nil)
    }

    @Test @MainActor func submitShowsErrorWhenSendFails() async {
        var dismissed = false
        let repository = FakeEventsRepository(shouldThrow: true)
        let viewModel = makeViewModel(repository: repository, onDismiss: { dismissed = true })
        viewModel.note = "Wrong category"

        await viewModel.submit()

        #expect(!dismissed)
        #expect(viewModel.errorMessage != nil)
        #expect(!viewModel.isSending)
    }

    @Test @MainActor func submitShowsErrorWhenNoRepository() async {
        var dismissed = false
        let viewModel = makeViewModel(repository: nil, onDismiss: { dismissed = true })
        viewModel.toggle("Theatre")

        await viewModel.submit()

        #expect(!dismissed)
        #expect(viewModel.errorMessage != nil)
    }
}
