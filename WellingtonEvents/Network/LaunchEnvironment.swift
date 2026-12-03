//
//  LaunchEnvironment.swift
//  WellingtonEvents
//

import Foundation

enum LaunchEnvironment {
    static let mockEventsJSONKey = "UITEST_MOCK_EVENTS_JSON"
    static let mockDefaultsSuiteName = "WellingtonEventsUITests"

    static let mockEventsJSON: Data? = ProcessInfo.processInfo.environment[mockEventsJSONKey].map { Data($0.utf8) }

    static var isUsingMockEvents: Bool {
        mockEventsJSON != nil
    }

    static var eventsRemoteSource: any EventsRemoteSource {
        guard let mockEventsJSON else {
            return NetworkEventsRemoteSource()
        }
        return MockEventsRemoteSource(json: mockEventsJSON)
    }

    /// UI-test runs get a suite that is wiped once per launch, so favourites and the cache never leak between tests.
    static var eventsDefaults: UserDefaults {
        guard isUsingMockEvents, let defaults = UserDefaults(suiteName: mockDefaultsSuiteName) else {
            return .standard
        }
        _ = wipeMockDefaultsOnce
        return defaults
    }

    private static let wipeMockDefaultsOnce: Void = {
        UserDefaults(suiteName: mockDefaultsSuiteName)?.removePersistentDomain(forName: mockDefaultsSuiteName)
    }()
}
