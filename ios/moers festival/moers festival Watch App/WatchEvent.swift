import FestivalAPI
import Foundation

struct WatchEvent: Identifiable, Hashable {
    let programEvent: Components.Schemas.Event
    let locationName: String?

    var id: Int { programEvent.id }
    var name: String { programEvent.title }
    var startDate: Date? { programEvent.startDate }
    var endDate: Date? { programEvent.endDate }
    var showsTime: Bool { programEvent.scheduleDisplay == .dateTime }
    var isOpenEnd: Bool { programEvent.openEnd }

    var isActive: Bool {
        guard showsTime, let startDate else { return false }
        let end = endDate ?? startDate.addingTimeInterval(30 * 60)
        return startDate <= Date.now && Date.now <= end
    }

    var description: String {
        programEvent.body.compactMap { block in
            switch block {
            case .text(let block):
                Self.plainText(block.text)
            case .quote(let block):
                block.text
            default:
                nil
            }
        }.joined(separator: "\n\n")
    }

    private static func plainText(_ node: Components.Schemas.RichTextNode) -> String {
        if let text = node.text { return text }
        return (node.content ?? []).map(plainText).joined(separator: node._type == "doc" ? "\n" : "")
    }
}
