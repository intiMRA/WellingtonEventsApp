//
//  WellingtonEventsUITests.swift
//  WellingtonEventsUITests
//
//  Created by ialbuquerque on 06/01/2025.
//

import XCTest

private enum AccessibilityID {
    static let favouritesFilterButton = "toolbar.favouritesFilter"
    static let searchPlaceholder = "search.placeholder"
    static let searchField = "search.field"
    static let eventDetailsFavouriteButton = "eventDetails.favourite"
    static let eventDetailsViewEventButton = "eventDetails.viewEvent"

    static func eventCard(id: String) -> String {
        "eventCard.\(id)"
    }
}

private enum MockEvent {
    static let jazz = "mock-jazz"
    static let market = "mock-market"
    static let exhibition = "mock-exhibition"
}

final class WellingtonEventsUITests: XCTestCase {
    private static let mockEventsJSONKey = "UITEST_MOCK_EVENTS_JSON"
    private static let loadTimeout: TimeInterval = 15
    private static let elementTimeout: TimeInterval = 5

    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        let mockURL = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "mock-events", withExtension: "json"))
        app = XCUIApplication()
        app.launchEnvironment[Self.mockEventsJSONKey] = try String(contentsOf: mockURL, encoding: .utf8)
        app.launch()
        dismissLocationPermissionAlertIfShown()
    }

    @MainActor
    func testListShowsEveryMockEvent() {
        XCTAssertTrue(card(MockEvent.jazz).waitForExistence(timeout: Self.loadTimeout))
        XCTAssertTrue(card(MockEvent.market).exists)
        XCTAssertTrue(card(MockEvent.exhibition).exists)
    }

    @MainActor
    func testSearchShowsOnlyMatchingEvents() {
        XCTAssertTrue(card(MockEvent.jazz).waitForExistence(timeout: Self.loadTimeout))

        app.buttons[AccessibilityID.searchPlaceholder].firstMatch.tap()
        let searchField = app.textFields[AccessibilityID.searchField]
        XCTAssertTrue(searchField.waitForExistence(timeout: Self.elementTimeout))
        searchField.typeText("Harbour")

        XCTAssertTrue(card(MockEvent.jazz).waitForNonExistence(timeout: Self.elementTimeout))
        XCTAssertTrue(card(MockEvent.market).exists)
        XCTAssertFalse(card(MockEvent.exhibition).exists)
    }

    @MainActor
    func testTappingCardOpensEventDetails() {
        let jazzCard = card(MockEvent.jazz)
        XCTAssertTrue(jazzCard.waitForExistence(timeout: Self.loadTimeout))

        jazzCard.tap()

        XCTAssertTrue(app.buttons[AccessibilityID.eventDetailsViewEventButton].waitForExistence(timeout: Self.elementTimeout))
        XCTAssertTrue(app.buttons[AccessibilityID.eventDetailsFavouriteButton].exists)
    }

    @MainActor
    func testFavouritesFilterShowsOnlyFavouritedEvents() {
        let jazzCard = card(MockEvent.jazz)
        XCTAssertTrue(jazzCard.waitForExistence(timeout: Self.loadTimeout))

        jazzCard.tap()
        let favouriteButton = app.buttons[AccessibilityID.eventDetailsFavouriteButton]
        XCTAssertTrue(favouriteButton.waitForExistence(timeout: Self.elementTimeout))
        favouriteButton.tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()

        let favouritesFilter = app.buttons[AccessibilityID.favouritesFilterButton]
        XCTAssertTrue(favouritesFilter.waitForExistence(timeout: Self.elementTimeout))
        favouritesFilter.tap()

        XCTAssertTrue(card(MockEvent.market).waitForNonExistence(timeout: Self.elementTimeout))
        XCTAssertTrue(card(MockEvent.jazz).exists)
        XCTAssertFalse(card(MockEvent.exhibition).exists)
    }

    private func card(_ id: String) -> XCUIElement {
        app.buttons[AccessibilityID.eventCard(id: id)]
    }

    private func dismissLocationPermissionAlertIfShown() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let alert = springboard.alerts.firstMatch
        guard alert.waitForExistence(timeout: Self.elementTimeout) else {
            return
        }
        alert.buttons.element(boundBy: alert.buttons.count - 1).tap()
    }
}
