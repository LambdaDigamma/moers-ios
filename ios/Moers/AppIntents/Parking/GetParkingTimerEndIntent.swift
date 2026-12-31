import AppIntents
import Foundation
import ParkingFeature

struct GetParkingTimerEndIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Parking Timer End Time"
    static let description = IntentDescription(
        "Get the end time of the active parking timer in Mein Moers.",
        categoryName: "Parking",
        searchKeywords: ["Parking Meter"],
        resultValueName: "Parking Timer End"
    )
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    static var parameterSummary: some ParameterSummary {
        Summary("Get parking timer end time")
    }

    @MainActor
    func perform() async throws -> some ReturnsValue<Date> & ProvidesDialog {
        guard let end = ParkingTimerViewModel.loadCurrentOrNew().activeEndDate else {
            throw CityIntentError.noParkingTimer
        }
        let time = end.formatted(date: .omitted, time: .shortened)
        return .result(value: end, dialog: "Your parking timer ends at \(time).")
    }
}
