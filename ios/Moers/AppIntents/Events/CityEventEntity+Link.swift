import AppIntents
import Foundation

@available(iOS 18, *)
extension CityEventEntity: URLRepresentableEntity {
    static var urlRepresentation: URLRepresentation { "https://moers.app/events/\(.id)" }
}

extension CityEventEntity {
    static func eventID(in url: URL) -> ID? {
        let path = url.pathComponents
        guard url.scheme == "https", url.host() == "moers.app",
              path.count == 3, path[1] == "events", let id = ID(path[2]), id > 0 else { return nil }
        return id
    }
}
