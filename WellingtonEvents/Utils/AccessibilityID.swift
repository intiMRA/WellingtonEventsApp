//
//  AccessibilityID.swift
//  WellingtonEvents
//

import Foundation

enum AccessibilityID {
    static let favouritesFilterButton = "toolbar.favouritesFilter"
    static let searchPlaceholder = "search.placeholder"
    static let searchField = "search.field"
    static let eventDetailsFavouriteButton = "eventDetails.favourite"
    static let eventDetailsViewEventButton = "eventDetails.viewEvent"

    static func eventCard(id: String) -> String {
        "eventCard.\(id)"
    }
}
