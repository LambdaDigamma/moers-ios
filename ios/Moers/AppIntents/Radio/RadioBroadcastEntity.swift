import AppIntents
import Core
import CoreTransferable
import Foundation

struct RadioBroadcastEntity: AppEntity {
    static let defaultQuery = RadioBroadcastQuery()
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Community Radio Broadcast", synonyms: ["Radio Show"])

    let id: Int
    @Property(title: "Broadcast Title", description: "Name of the community radio program.") var title: String
    @Property(title: "Start Time", description: "When the broadcast starts on Radio K.W.") var start: Date
    @Property(title: "End Time", description: "When the broadcast ends.") var end: Date?
    @Property(title: "Website", description: "Official page for this broadcast.") var website: URL?

    @MainActor
    init?(_ broadcast: RadioBroadcast, now: Date) {
        let title = broadcast.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard broadcast.id > 0, !title.isEmpty, let start = broadcast.startsAt,
              (broadcast.endsAt ?? start) > now else { return nil }
        self.id = broadcast.id
        self.title = title
        self.start = start
        self.end = broadcast.endsAt
        self.website = broadcast.url.flatMap(URL.init(string:)).flatMap { $0.isCityWebLink ? $0 : nil }
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(title)", subtitle: "\(start.formatted())", image: .init(systemName: "radio"))
    }
}

extension RadioBroadcastEntity: Transferable {
    nonisolated static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation { (broadcast: Self) in
            [broadcast.title, broadcast.start.formatted(), broadcast.website?.absoluteString]
                .compactMap { $0 }.joined(separator: "\n")
        }
    }
}
