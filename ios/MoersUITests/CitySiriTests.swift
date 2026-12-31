#if canImport(SiriEvaluations) && !targetEnvironment(simulator)
import AppIntentsTesting
import Evaluations
import Foundation
import SiriEvaluations
import Testing

// Siri actually performs these actions. Run only on a dedicated test device.
@Suite(.serialized, .enabled(if: ["de", "en"].contains(ProcessInfo.processInfo.environment["MOERS_SIRI_LANGUAGE"] ?? "")))
nonisolated struct CitySiriTests {
    @available(iOS 27.3, *)
    static var evaluation: CitySiriEvaluation {
        let language = ProcessInfo.processInfo.environment["MOERS_SIRI_LANGUAGE"] ?? "en"
        let german = language == "de"
        let app = IntentDefinitions(bundleIdentifier: "de.okfn.niederrhein.Moers")
        let carPark = app.entities["ParkingAreaEntity"].expectIdentifier("3")
        let dataset = SiriScenarioLoader {
            SiriScenario {
                UserTurn(german
                    ? "Wie viele Parkplätze sind am Kastell noch frei? Frag Mein Moers."
                    : "How many parking spaces are free at Kastell according to Mein Moers?") {
                    Finds { carPark }
                    Calls { app.intents["GetFreeParkingSpacesIntent"].expect(area: carPark) }
                    Calls(.disallowed) { app.intents["OpenParkingAreaIntent"] }
                }
            }
            SiriScenario {
                UserTurn(german
                    ? "Frag Mein Moers, wann die nächste Müllabfuhr kommt."
                    : "Use Mein Moers to check when my next waste collection is.") {
                    Calls { app.intents["GetNextWasteCollectionIntent"] }
                }
            }
            SiriScenario {
                UserTurn(german
                    ? "Suche in Mein Moers nach Veranstaltungen am Schloss."
                    : "Find events at Schloss with Mein Moers.") {
                    Calls { app.intents["FindCityEventsIntent"].expect(search: .contains("Schloss")) }
                    Calls(.disallowed) { app.intents["SetEventFavoriteIntent"] }
                }
            }
        }
        return CitySiriEvaluation(dataset: dataset, language: language)
    }

    @available(iOS 27.3, *)
    @Test(.evaluates(CitySiriTests.evaluation))
    func cityRequests() async throws {
        let result = EvaluationContext.current.result
        #expect(!result.errors.hasFailures)
        #expect(result.aggregateValue(.mean(of: .intentsAllPass)) == 1)
        #expect(result.aggregateValue(.mean(of: .foundEntitiesAllPass)) == 1)
    }
}
#endif
