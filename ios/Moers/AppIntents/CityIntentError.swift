import AppIntents
import Foundation

nonisolated enum CityIntentError: Error, CustomLocalizedStringResourceConvertible {
    case setupWaste, noSchedule, noCollection, noParkingCount, closed, sameStop
    case fuelUnavailable, noBroadcastPage, noParkingTimer, noParkingLocation, noCalendarFile, noWebLink
    case unavailable, noWindow, missingItem, finishCurrentAction, noFuelPrice, noLocation, noOpeningHours

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .setupWaste: "Choose Citizen in Mein Moers settings, then enable waste collection and select your street."
        case .noSchedule: "The collection schedule for this year is not available yet."
        case .noCollection: "There are no more matching collections in the current schedule."
        case .noParkingCount: "The parking service has no current count for this car park."
        case .noParkingTimer: "There is no active parking timer in Mein Moers."
        case .noParkingLocation: "No location was saved with your parking timer."
        case .noWebLink: "There is no public web link for this item."
        case .noBroadcastPage: "There is no website for this broadcast."
        case .noCalendarFile: "This event has no calendar file with a published start time."
        case .noOpeningHours: "This place has no published hours for that day."
        case .noLocation: "No location is available for this item."
        case .fuelUnavailable: "Fuel prices are unavailable in this build of Mein Moers."
        case .noFuelPrice: "This station is closed or has no price for the selected fuel."
        case .closed: "This car park is closed."
        case .sameStop: "Choose two different stops."
        case .unavailable: "Couldn’t load the latest data. Check your connection and try again."
        case .noWindow: "Open Mein Moers and try again."
        case .finishCurrentAction: "Finish the current step in Mein Moers and try again."
        case .missingItem: "This item is no longer available."
        }
    }

    /// Keep service errors out of Siri dialogs and preserve cancellation.
    @MainActor
    static func loading<Value>(_ operation: @MainActor () async throws -> Value) async throws -> Value {
        try Task.checkCancellation()
        do {
            let value = try await operation()
            try Task.checkCancellation()
            return value
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as CityIntentError {
            throw error
        } catch {
            try Task.checkCancellation()
            throw CityIntentError.unavailable
        }
    }
}
