import Foundation
@testable import WellingtonEvents

enum EventsJSONFixture {
    static let futureDate = "2099-03-14-19:30"
    static let laterFutureDate = "2099-03-20-10:00"
    static let pastDate = "2000-01-01-10:00"

    static func eventJSON(
        id: String = "event-1",
        dates: [String] = [futureDate],
        displayDate: String = "Sat 14 Mar",
        labels: [String]? = ["Music"],
        coordinates: Location? = Location(lat: -41.2925, long: 174.7766)
    ) -> String {
        var fields = [
            #""id": "\#(id)""#,
            #""name": "Jazz Night""#,
            #""description": "Live jazz""#,
            #""venue": "Meow""#,
            #""dates": [\#(dates.map { "\"\($0)\"" }.joined(separator: ","))]"#,
            #""displayDate": "\#(displayDate)""#,
            #""url": "https://example.com/\#(id)""#,
            #""source": "Eventfinda""#,
        ]
        if let labels {
            fields.append(#""labels": [\#(labels.map { "\"\($0)\"" }.joined(separator: ","))]"#)
        }
        if let coordinates {
            fields.append(#""coordinates": {"lat": \#(coordinates.lat), "long": \#(coordinates.long)}"#)
        }
        return "{\(fields.joined(separator: ","))}"
    }

    static func responseJSON(events: [String], includeFilters: Bool = true) -> Data {
        let filters = includeFilters ? #","filters": {"eventTypes": ["Music"], "sources": ["Eventfinda"]}"# : ""
        return Data(#"{"events": [\#(events.joined(separator: ","))]\#(filters)}"#.utf8)
    }

    static func response(eventIds: [String]) throws -> EventsResponse {
        try JSONDecoder().decode(EventsResponse.self, from: responseJSON(events: eventIds.map { eventJSON(id: $0) }))
    }
}
