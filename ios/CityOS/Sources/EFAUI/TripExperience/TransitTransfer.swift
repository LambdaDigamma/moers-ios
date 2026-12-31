import EFAAPI
import Foundation

struct TransitTransfer {
    let minutes: Int
    let walk: Int
    var distance: Int?
    var atRisk: Bool { minutes < walk }

    static func isWalk(_ link: ITDPartialRoute, from previous: ITDPartialRoute, to next: ITDPartialRoute) -> Bool {
        guard link.meansOfTransport.type == 99, link.timeMinute > 0, link.infoTextList?.elements.isEmpty != false,
              !link.isCancelled, !previous.isCancelled, !next.isCancelled,
              previous.meansOfTransport.motType != nil, next.meansOfTransport.motType != nil,
              let start = previous.endPoint, let end = next.startPoint, start.expected != nil, end.expected != nil else { return false }
        return start.stopID == link.startPoint?.stopID && end.stopID == link.endPoint?.stopID
    }

    var instruction: String {
        let change = atRisk ? String(localized: "Connection at risk", bundle: .module) : String(localized: "Change", bundle: .module)
        guard walk > 0 else { return change }
        let length = TransitFormat.walkingDistance(distance)
        let time = TransitFormat.duration(walk)
        let onFoot = length.map { String(localized: "\($0) on foot (\(time))", bundle: .module) }
            ?? String(localized: "\(time) on foot", bundle: .module)
        return "\(change) · \(onFoot)"
    }
}
