import EFAAPI
import Foundation

final class TransitLeg {
    let value: ITDPartialRoute
    let transfer: TransitTransfer?
    private(set) var expanded = false
    let messages: [String]
    private(set) var stops: DataState<[ITDPoint], Error> = .empty
    private var task: Task<Void, Never>?

    // VRR also marks some walking links as PT. They have no line or stops to fetch.
    var hasStopsControl: Bool { value.type == "PT" && value.meansOfTransport.motType != nil && !value.isCancelled }
    var canExpand: Bool { hasStopsControl && stops.value?.isEmpty != true && !stops.loading }

    init(value: ITDPartialRoute, previous: ITDPartialRoute?, walkingLink: ITDPartialRoute? = nil) {
        self.value = value
        let prefix = "Linie \(value.lineName):"
        messages = (value.infoTextList?.elements ?? []).compactMap { item in
            let raw = item.content.trimmingCharacters(in: .whitespacesAndNewlines)
            let message = raw.hasPrefix(prefix) ? String(raw.dropFirst(prefix.count)).trimmingCharacters(in: .whitespaces) : raw
            return message.contains { $0.isLetter || $0.isNumber } ? message : nil
        }
        if let previous, let arrival = previous.endPoint?.expected, let departure = value.startPoint?.expected,
           !value.isCancelled, !previous.isCancelled {
            let minutes = Int(departure.timeIntervalSince(arrival) / 60)
            let path = previous.footPathInfo
            let walk = walkingLink?.timeMinute ?? (path?.position == "AFTER" ? path?.duration ?? 0 : 0)
            transfer = minutes != 0 || walk > 0 ? TransitTransfer(minutes: minutes, walk: walk, distance: walkingLink?.distance) : nil
        } else {
            transfer = nil
        }
    }

    /// Keep a walk at either end of a journey. Between two rides, the transfer already
    /// connects the arrival and boarding stops and includes the time spent walking.
    static func grouped(_ routes: [ITDPartialRoute]) -> [TransitLeg] {
        var result: [TransitLeg] = []
        var walk: ITDPartialRoute?
        for (index, route) in routes.enumerated() {
            let previous = result.last?.value
            if index + 1 < routes.count, let previous, walk == nil,
               TransitTransfer.isWalk(route, from: previous, to: routes[index + 1]) {
                walk = route
                continue
            }
            result.append(TransitLeg(value: route, previous: previous, walkingLink: walk))
            walk = nil
        }
        return result
    }

    var disclosureTitle: String {
        switch stops {
        case .error: return String(localized: "Try again", bundle: .module)
        case .success(let points):
            switch points.count {
            case 0: return String(localized: "No intermediate stops", bundle: .module)
            case 1: return String(localized: "1 intermediate stop", bundle: .module)
            default: return String(localized: "\(points.count) intermediate stops", bundle: .module)
            }
        default: return String(localized: "Intermediate stops", bundle: .module)
        }
    }

    func toggleStops(service: TransitService, onChange: @escaping () -> Void) {
        guard canExpand else { return }
        if stops.value != nil {
            expanded.toggle()
            onChange()
            return
        }
        stops = .loading
        onChange()
        task = Task { [weak self, value] in
            do {
                let points = try await service.intermediateStops(for: value)
                guard !Task.isCancelled else { return }
                self?.stops = .success(points)
                self?.expanded = !points.isEmpty
            } catch {
                guard !Task.isCancelled else { return }
                self?.stops = .error(error)
            }
            onChange()
        }
    }

    nonisolated deinit { task?.cancel() }
}
