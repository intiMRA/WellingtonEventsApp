//
//  CategoryReport.swift
//  WellingtonEvents
//
//  Created by ialbuquerque on 11/08/2026.
//

import Foundation

struct CategoryReport: Encodable, Sendable, Equatable {
    let eventId: String
    let eventName: String
    let eventURL: String
    let currentCategories: [String]
    let suggestedCategories: [String]
    let note: String
}
