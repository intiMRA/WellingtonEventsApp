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
    static let eventsLoadingLabel = "events.loading"

    static func eventCard(id: String) -> String {
        "eventCard.\(id)"
    }
}

/// SwiftUI doesn't pass a `Tab`'s accessibility identifier on to its tab-bar button, so tabs are found by label.
private enum TabLabel {
    static let events = "Events"
    static let map = "Map"
}

private enum MockEvent {
    static let jazz = "mock-jazz"
    static let market = "mock-market"
    static let exhibition = "mock-exhibition"
    static let marketSearchTerm = "Harbour"
}

final class WellingtonEventsUITests: XCTestCase {
    private static let mockEventsJSONKey = "UITEST_MOCK_EVENTS_JSON"
    private static let loadTimeout: TimeInterval = 15
    private static let elementTimeout: TimeInterval = 5
    /// Longer than the loading screen stays up, so a reload that started earlier has come and gone.
    private static let reloadWindow: TimeInterval = 3
    private static let longPull: CGFloat = 400
    private static let shortPull: CGFloat = 40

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
        searchField.typeText(MockEvent.marketSearchTerm)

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

    /// Only iOS 18 re-runs a tab's `.task` when the tab is shown again, so this can only fail there.
    @MainActor
    func testReturningFromMapTabDoesNotReloadEvents() {
        let jazzCard = card(MockEvent.jazz)
        XCTAssertTrue(jazzCard.waitForExistence(timeout: Self.loadTimeout))

        app.tabBars.buttons[TabLabel.map].tap()
        XCTAssertTrue(jazzCard.waitForNonExistence(timeout: Self.elementTimeout))
        app.tabBars.buttons[TabLabel.events].tap()

        XCTAssertTrue(jazzCard.waitForExistence(timeout: Self.elementTimeout))
        XCTAssertFalse(loadingLabel.waitForExistence(timeout: Self.reloadWindow))
    }

    @MainActor
    func testPullToRefreshReloadsOnlyAfterRelease() {
        let jazzCard = card(MockEvent.jazz)
        XCTAssertTrue(jazzCard.waitForExistence(timeout: Self.loadTimeout))

        pullDown(from: jazzCard, by: Self.longPull, holdingFor: Self.reloadWindow)

        XCTAssertTrue(loadingLabel.waitForExistence(timeout: Self.elementTimeout))
        XCTAssertTrue(jazzCard.waitForExistence(timeout: Self.loadTimeout))
    }

    @MainActor
    func testPullToRefreshKeepsTheSearchApplied() {
        XCTAssertTrue(card(MockEvent.jazz).waitForExistence(timeout: Self.loadTimeout))
        app.buttons[AccessibilityID.searchPlaceholder].firstMatch.tap()
        let searchField = app.textFields[AccessibilityID.searchField]
        XCTAssertTrue(searchField.waitForExistence(timeout: Self.elementTimeout))
        searchField.typeText(MockEvent.marketSearchTerm)
        XCTAssertTrue(card(MockEvent.jazz).waitForNonExistence(timeout: Self.elementTimeout))

        pullDown(from: card(MockEvent.market), by: Self.longPull, holdingFor: 0)

        XCTAssertTrue(loadingLabel.waitForExistence(timeout: Self.elementTimeout))
        XCTAssertTrue(card(MockEvent.market).waitForExistence(timeout: Self.loadTimeout))
        XCTAssertFalse(card(MockEvent.jazz).exists)
        XCTAssertFalse(card(MockEvent.exhibition).exists)
    }

    @MainActor
    func testShortPullDoesNotReload() {
        let jazzCard = card(MockEvent.jazz)
        XCTAssertTrue(jazzCard.waitForExistence(timeout: Self.loadTimeout))

        pullDown(from: jazzCard, by: Self.shortPull, holdingFor: 0)

        XCTAssertFalse(loadingLabel.waitForExistence(timeout: Self.reloadWindow))
        XCTAssertTrue(jazzCard.exists)
    }

    private var loadingLabel: XCUIElement {
        app.staticTexts[AccessibilityID.eventsLoadingLabel]
    }

    private func pullDown(from element: XCUIElement, by distance: CGFloat, holdingFor holdDuration: TimeInterval) {
        let start = element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let end = start.withOffset(CGVector(dx: 0, dy: distance))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: holdDuration)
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
