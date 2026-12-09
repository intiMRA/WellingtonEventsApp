//
//  EventsViewModel.swift
//  WellingtonEvents
//
//  Created by ialbuquerque on 06/01/2025.
//

import Foundation
import CasePaths
import Combine
import SwiftUI
import DesignLibrary
import CoreLocation

struct FilterValues: Identifiable, Equatable, Hashable {
    var id: FilterIds
    var items: [String]
}

struct DateModel: Equatable, Identifiable {
    let id: String
    let month: String
    var dates: [Date]
    
    init?(id: String, month: String, dates: [Date]?) {
        guard let dates else {
            return nil
        }
        self.id = id
        self.month = month
        self.dates = dates
    }
}

@MainActor
class ListViewModel: ObservableObject {
    
    @CasePathable
    enum Destination: Equatable {
        case calendar(event: EventInfo)
        case filters(for: FilterValues)
        case alert(ToastStyle)
        case dateSelector(startDate: Date, endDate: Date, selectedQuickDate: QuickDateType?, id: String)
        case distance(distance: Double)
        case webView(url: String)
        case reportCategory(event: EventInfo)
    }
    
    let repository: EventsRepository
    let locationManager = CLLocationManager()
    var allEvents: [EventInfo]
    @Published var events: [EventInfo]
    @Published var isLoading: Bool = true
    private(set) var needsInitialLoad = true
    
    @Published var searchText = ""
    var oldSearchText: String = ""
    @Published var scrollToTop = false
    
    var filters: EventsResponse.Filters?
    @Published var selectedFilters: [any FilterObjectProtocol] = []
    
    @Published var displayFilters: [FilterIds] = [
        .date,
        .distance,
        .favorited,
        .oneOf,
        .quickDate,
        .search,
        .multipleDates
    ]
    
    @Published var route: Destination?
    var cancellables = Set<AnyCancellable>()
    
    func setup() async {
        locationManager.requestWhenInUseAuthorization()
        await fetchEvents(cachePolicy: .useCacheIfFresh)
    }
    
    init(
        favourites: [EventInfo] = [],
        eventsInCalendar: [EventInfo] = [],
        allEvents: [EventInfo] = [],
        events: [EventInfo] = [],
        repository: EventsRepository = DefaultEventsRepository()) {
            self.allEvents = allEvents
            self.events = events
            self.repository = repository
            $searchText
                .dropFirst()
                .debounce(for: .seconds(0.1), scheduler: DispatchQueue.main)
                .sink { [weak self] value in
                    guard let self else {
                        return
                    }
                    if oldSearchText != value {
                        didTypeSearch(string: value)
                        oldSearchText = value
                    }
                }
                .store(in: &cancellables)
        }
    
    func fetchEvents(cachePolicy: CachePolicy) async {
        selectedFilters = []
        isLoading = true
        defer {
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(2))
                self?.isLoading = false
            }
        }
        do {
            let response = try await repository.fetchEvents(cachePolicy: cachePolicy)
            events = (response?.events.filter { !$0.dates.isEmpty } ?? [])
                .sorted(by: {
                    guard let date1 = $0.dates.first, let date2 = $1.dates.first else {
                        return false
                    }
                    return date1 < date2
                })
            
            filters = response?.filters
            if response?.filters?.eventTypes != nil, !displayFilters.contains(.eventType) {
                displayFilters.append(.eventType)
            }
            if response?.filters?.sources != nil, !displayFilters.contains(.source) {
                displayFilters.append(.source)
            }
            allEvents = events
            needsInitialLoad = false
        }
        catch {
            print(error.localizedDescription)
        }
    }
    
    func appBecameActive() {
        Task { [weak self] in
            guard let self else { return }
            if await !repository.canFetchFromCache() {
                await setup()
            }
        }
    }    
    
    var allCategories: [String] {
        let fromEvents = allEvents.flatMap { $0.labels }
        let fromFilters = filters?.eventTypes ?? []
        return Array(Set(fromEvents + fromFilters)).sorted()
    }

    func resetRoute() {
        route = nil
    }
    
    func dissmissCalendar(_ style: ToastStyle?) {
        withAnimation {
            guard let style else {
                resetRoute()
                return
            }
            route = .alert(style)
        }
    }
    
    func showErrorAlert(_ title: String? = nil, _ message: String) {
        route = .alert(.error(title: title, message: message))
    }
}
