//
//  BurgerRepository.swift
//  WellingtonEvents
//
//  Created by Inti Albuquerque on 06/08/2025.
//

import Foundation
import NetworkLayerSPM

enum BurgerRepositoryError: Error {
    case failedToFetchResponse(underlying: any Error)
    case cancelled
    case decoding(underlying: any Error)
    case encoding(underlying: any Error)
}

protocol BurgerRepositoryProtocol: AnyObject, Actor {
    func fetchBurgers(cachePolicy: CachePolicy) async throws(BurgerRepositoryError) -> BurgerResponse
    func getFavoriteBurgers() async -> [BurgerModel]
    func addFavoriteBurger(_ burger: BurgerModel) async throws
    func removeFavoriteBurger(_ burger: BurgerModel) async throws
}

actor BurgerRepository: BurgerRepositoryProtocol {
    static let calendar = Calendar.current
    
    enum DefaultKeys: String {
        case favoriteBurgers
        case burgersCacheDate
        case burgersResponseCache
    }
    
    func getFavoriteBurgers() async -> [BurgerModel] {
        guard let data = UserDefaults.standard.object(forKey: DefaultKeys.favoriteBurgers.rawValue) as? Data else {
            return []
        }
        let events = (try? JSONDecoder().decode([BurgerModel].self, from: data)) ?? []
        return events
    }
    
    func addFavoriteBurger(_ burger: BurgerModel) async throws {
        var favourites = await getFavoriteBurgers()
        favourites.append(burger)
        try save(favourites: favourites)
    }
    
    func removeFavoriteBurger(_ burger: BurgerModel) async throws {
        var favourites = await getFavoriteBurgers()
        favourites.removeAll { $0.id == burger.id }
        try save(favourites: favourites)
    }
    
    func fetchBurgers(cachePolicy: CachePolicy) async throws(BurgerRepositoryError) -> BurgerResponse {
        if cachePolicy == .useCacheIfFresh, canFetchFromCache(), let cachedResponse = try cachedResponse() {
            return cachedResponse
        }
        let response: BurgerResponse
        do {
            response = try await NetworkLayer.defaultNetworkLayer.request(.init(urlBuilder: UrlBuilder.burgers, httpMethod: .GET))
        }
        catch {
            if error.isCancellation {
                throw .cancelled
            }
            guard let cachedResponse = try cachedResponse() else {
                throw .failedToFetchResponse(underlying: error)
            }
            return cachedResponse
        }
        do {
            UserDefaults.standard.set(try JSONEncoder().encode(response), forKey: DefaultKeys.burgersResponseCache.rawValue)
        }
        catch {
            throw .encoding(underlying: error)
        }
        UserDefaults.standard.set(Date.now.asString(with: .ddMMYyyy), forKey: DefaultKeys.burgersCacheDate.rawValue)
        
        return response
    }
    
    private func cachedResponse() throws(BurgerRepositoryError) -> BurgerResponse? {
        guard let cachedResponseData = UserDefaults.standard.data(forKey: DefaultKeys.burgersResponseCache.rawValue) else {
            return nil
        }
        do {
            return try JSONDecoder().decode(BurgerResponse.self, from: cachedResponseData)
        }
        catch {
            throw .decoding(underlying: error)
        }
    }
    
    func canFetchFromCache() -> Bool {
        guard
            let userDefaultsDateString = UserDefaults.standard.object(forKey: DefaultKeys.burgersCacheDate.rawValue) as? String,
            let userDefaultsDate = userDefaultsDateString.asDate(with: .ddMMYyyy)
        else {
            return false
        }
        return Self.calendar.isDate(.now, inSameDayAs: userDefaultsDate)
    }
        
    private func save(favourites: [BurgerModel]) throws {
        UserDefaults.standard.set(try JSONEncoder().encode(favourites), forKey: DefaultKeys.favoriteBurgers.rawValue)
    }
}
