//
//  ReportCategoryViewModel.swift
//  WellingtonEvents
//
//  Created by ialbuquerque on 10/08/2026.
//

import Foundation
import CasePaths

@MainActor
@Observable
final class ReportCategoryViewModel {
    @CasePathable
    enum Destination: Equatable {
        case error(String)
    }

    static let sendFailureMessage = String(localized: "Couldn’t send your report. Please try again.")

    let event: EventInfo
    let eventTypes: [String]
    let dismiss: () -> Void
    weak var repository: EventsRepository?

    var selectedCategories: Set<String> = []
    var note: String = ""
    var isSending = false
    var route: Destination?

    init(event: EventInfo, eventTypes: [String], repository: EventsRepository?, dismiss: @escaping () -> Void) {
        self.event = event
        self.eventTypes = eventTypes
        self.repository = repository
        self.dismiss = dismiss
    }

    var errorMessage: String? {
        if case .error(let message) = route { return message }
        return nil
    }

    var trimmedNote: String {
        note.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var canSubmit: Bool {
        !selectedCategories.isEmpty || !trimmedNote.isEmpty
    }

    func isSelected(_ category: String) -> Bool {
        selectedCategories.contains(category)
    }

    func toggle(_ category: String) {
        if selectedCategories.contains(category) {
            selectedCategories.remove(category)
        } else {
            selectedCategories.insert(category)
        }
    }

    var report: CategoryReport {
        CategoryReport(
            eventId: event.id,
            eventName: event.name,
            eventURL: event.url,
            currentCategories: event.labels,
            suggestedCategories: selectedCategories.sorted(),
            note: trimmedNote)
    }

    func submit() async {
        guard canSubmit, !isSending else { return }
        guard let repository else {
            route = .error(Self.sendFailureMessage)
            return
        }
        isSending = true
        defer { isSending = false }
        do {
            try await repository.report(category: report)
            dismiss()
        } catch {
            route = .error(Self.sendFailureMessage)
        }
    }
}
