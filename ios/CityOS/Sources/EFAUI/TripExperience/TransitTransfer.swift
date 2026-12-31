import EFAAPI
import Foundation

struct TransitTransfer {
    let minutes: Int
    let walk: Int
    var distance: Int?
    var samePlatform: TransportType?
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
        if !atRisk, let samePlatform {
            return samePlatform.isBus ? String(localized: "Change at the same bay", bundle: .module)
                : String(localized: "Change on the same platform", bundle: .module)
        }
        guard walk > 0 else { return change }
        let length = TransitFormat.walkingDistance(distance)
        let time = TransitFormat.duration(walk)
        let onFoot = length.map { String(localized: "\($0) on foot (\(time))", bundle: .module) }
            ?? String(localized: "\(time) on foot", bundle: .module)
        return atRisk ? "\(change) · \(onFoot)" : onFoot
    }
}

extension TransitTransfer {
    init?(from previous: ITDPartialRoute, to next: ITDPartialRoute, walkingLink: ITDPartialRoute?) {
        guard !previous.isCancelled, !next.isCancelled,
              let start = previous.endPoint, let arrival = start.expected,
              let end = next.startPoint, let departure = end.expected else { return nil }
        minutes = Int(departure.timeIntervalSince(arrival) / 60)
        let path = previous.footPathInfo
        walk = walkingLink?.timeMinute ?? (path?.position == "AFTER" ? path?.duration ?? 0 : 0)
        guard minutes != 0 || walk > 0 else { return nil }
        distance = walkingLink?.distance
        if walk == 0, start.stopID > 0, start.stopID == end.stopID, start.area == end.area,
           let first = previous.meansOfTransport.motType, let last = next.meansOfTransport.motType,
           first.isBus == last.isBus, start.pointType == end.pointType,
           let platform = start.displayPlatform(for: first), platform == end.displayPlatform(for: last) {
            samePlatform = last
        }
    }
}
