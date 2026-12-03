//
//  EventsRemoteSource.swift
//  WellingtonEvents
//

import Foundation
import NetworkLayerSPM

enum EventsRemoteSourceError: Error {
    case cancelled
    case request(underlying: any Error)
    case decoding(underlying: any Error)
}

protocol EventsRemoteSource: Sendable {
    func fetchEvents() async throws(EventsRemoteSourceError) -> EventsResponse
}

struct NetworkEventsRemoteSource: EventsRemoteSource {
    func fetchEvents() async throws(EventsRemoteSourceError) -> EventsResponse {
        do {
            return try await NetworkLayer.defaultNetworkLayer.request(.init(urlBuilder: UrlBuilder.events, httpMethod: .GET))
        }
        catch {
            if error is CancellationError || (error as? URLError)?.code == .cancelled {
                throw .cancelled
            }
            throw .request(underlying: error)
        }
    }
}

struct MockEventsRemoteSource: EventsRemoteSource {
    let json: Data

    func fetchEvents() async throws(EventsRemoteSourceError) -> EventsResponse {
        do {
            return try JSONDecoder().decode(EventsResponse.self, from: json)
        }
        catch {
            throw .decoding(underlying: error)
        }
    }
}
