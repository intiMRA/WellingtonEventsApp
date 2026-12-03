//
//  DefaultEventsRepository.swift
//  WellingtonEvents
//
//  Created by ialbuquerque on 25/02/2025.
//

import Foundation
import NetworkLayerSPM

enum UrlBuilder: String, NetworkLayerURLBuilder {
    case events = "https://raw.githubusercontent.com/intiMRA/Wellington-Events-Scrapper/refs/heads/main/events.json"
    case festivals = "https://raw.githubusercontent.com/intiMRA/Wellington-Events-Scrapper/refs/heads/main/currentFestivals.json"
    case festivalDetails = "https://raw.githubusercontent.com/intiMRA/Wellington-Events-Scrapper/refs/heads/main/currentFestivalDetails.json"
    case burgers = "https://raw.githubusercontent.com/intiMRA/Wellington-Events-Scrapper/refs/heads/main/burgers.json"
    func url() -> URL? {
        .init(string: rawValue)
    }
}

actor DefaultEventsRepository: EventsRepository {
    
    enum DefaultEventsRepositoryError: Error {
        case failedToFetchResponse(underlying: EventsRemoteSourceError)
        case cancelled
        case decoding(underlying: any Error)
        case encoding(underlying: any Error)
    }

    static let calendar = Calendar.current
    
    enum Keys: String {
        case favouriteEvents
        case calendar
        case date
        case eventsResponse
    }
    
    private let defaults: UserDefaults
    private let remote: any EventsRemoteSource
    
    init(
        defaults: UserDefaults = LaunchEnvironment.eventsDefaults,
        remote: any EventsRemoteSource = LaunchEnvironment.eventsRemoteSource
    ) {
        self.defaults = defaults
        self.remote = remote
    }
    
    func fetchEvents() async throws(DefaultEventsRepositoryError) -> EventsResponse? {
        if canFetchFromCache(), let cachedResponse = try cachedResponse() {
            return cachedResponse
        }
        let response: EventsResponse
        do {
            response = try await remote.fetchEvents()
        }
        catch {
            if case .cancelled = error {
                throw .cancelled
            }
            guard let cachedResponse = try cachedResponse() else {
                throw .failedToFetchResponse(underlying: error)
            }
            return cachedResponse
        }
        defaults.set(try encode(response), forKey: Keys.eventsResponse.rawValue)
        defaults.set(Date.now.asString(with: .ddMMYyyy), forKey: Keys.date.rawValue)
        
        return response
    }
    
    func canFetchFromCache() -> Bool {
        guard
            let userDefaultsDateString = defaults.object(forKey: Keys.date.rawValue) as? String,
            let userDefaultsDate = userDefaultsDateString.asDate(with: .ddMMYyyy)
        else {
            return false
        }
        return Self.calendar.isDate(.now, inSameDayAs: userDefaultsDate)
    }
    
    func didSaveToCalendar(event: EventInfo) throws(DefaultEventsRepositoryError) {
        var calendar = try retrieveSavedToCalendar()
        calendar.append(event)
        try save(toCalendar: calendar)
    }
    
    func retrieveSavedToCalendar() throws(DefaultEventsRepositoryError) -> [EventInfo] {
        guard let data = defaults.object(forKey: Keys.calendar.rawValue) as? Data else {
            return []
        }
        return try decode([EventInfo].self, from: data)
    }
    
    func didDeleteFromCalendar(event: EventInfo) throws(DefaultEventsRepositoryError) {
        var calendar = try retrieveSavedToCalendar()
        calendar.removeAll(where: { $0.id == event.id })
        try save(toCalendar: calendar)
    }
    
    func saveToFavorites(event: EventInfo) throws(DefaultEventsRepositoryError) {
        var favourites = retrieveFavorites()
        favourites.append(event)
        try save(favourites: favourites)
    }
    
    func retrieveFavorites() -> [EventInfo] {
        guard let data = defaults.object(forKey: Keys.favouriteEvents.rawValue) as? Data else {
            return []
        }
        let events = (try? JSONDecoder().decode([EventInfo].self, from: data)) ?? []
        return events
    }
    
    func deleteFromFavorites(event: EventInfo) throws(DefaultEventsRepositoryError) {
        var favourites = retrieveFavorites()
        favourites.removeAll(where: { $0.id == event.id })
        try save(favourites: favourites)
    }
    
    func deleteFromFavorites(eventIds: [String]) throws(DefaultEventsRepositoryError) {
        var favourites = retrieveFavorites()
        favourites.removeAll(where: { event in eventIds.contains(where: { event.id == $0 }) })
        try save(favourites: favourites)
    }
    
    func didDeleteFromCalendar(eventIds: [String]) throws(DefaultEventsRepositoryError) {
        var calendar = try retrieveSavedToCalendar()
        calendar.removeAll(where: { event in eventIds.contains(where: { event.id == $0 }) })
        try save(toCalendar: calendar)
    }
    
    private func cachedResponse() throws(DefaultEventsRepositoryError) -> EventsResponse? {
        guard let data = defaults.data(forKey: Keys.eventsResponse.rawValue) else {
            return nil
        }
        return try decode(EventsResponse.self, from: data)
    }
    
    private func save(favourites: [EventInfo]) throws(DefaultEventsRepositoryError) {
        defaults.set(try encode(favourites), forKey: Keys.favouriteEvents.rawValue)
    }
    
    private func save(toCalendar events: [EventInfo]) throws(DefaultEventsRepositoryError) {
        defaults.set(try encode(events), forKey: Keys.calendar.rawValue)
    }
    
    private func encode(_ value: some Encodable) throws(DefaultEventsRepositoryError) -> Data {
        do {
            return try JSONEncoder().encode(value)
        }
        catch {
            throw .encoding(underlying: error)
        }
    }
    
    private func decode<T: Decodable>(_ type: T.Type, from data: Data) throws(DefaultEventsRepositoryError) -> T {
        do {
            return try JSONDecoder().decode(type, from: data)
        }
        catch {
            throw .decoding(underlying: error)
        }
    }
}
