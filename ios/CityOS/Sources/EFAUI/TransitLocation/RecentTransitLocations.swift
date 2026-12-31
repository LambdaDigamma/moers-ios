import EFAAPI
import Foundation

actor RecentTransitLocations {
    static let shared = RecentTransitLocations()

    private let file: URL

    init(file: URL = URL.documentsDirectory.appending(path: "recent_efa_searches.json")) {
        self.file = file
    }

    func read() -> [TransitLocation] {
        guard let data = try? Data(contentsOf: file) else { return [] }
        return (try? JSONDecoder().decode([TransitLocation].self, from: data)) ?? []
    }

    func write(_ locations: [TransitLocation]) throws {
        let data = try JSONEncoder().encode(locations)
        try data.write(to: file, options: .atomic)
    }
}
