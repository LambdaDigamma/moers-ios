#if canImport(SiriEvaluations) && !targetEnvironment(simulator)
import Evaluations
import SiriEvaluations
import XCTest

@available(iOS 27.3, *)
nonisolated struct CitySiriEvaluation: Evaluation {
    let name = "Mein Moers"
    let dataset: SiriScenarioLoader
    let language: String

    var evaluators: Evaluators { SiriExpectationEvaluator() }

    @MainActor
    func subject(from sample: SiriScenario) async throws -> SiriScenarioSubject {
        // Start each conversation with the same fixture data as the installed-app tests.
        let app = XCUIApplication()
        app.launchEnvironment["MOERS_USE_STATIC_SERVICES"] = "1"
        app.launchArguments = [
            "-FASTLANE_SNAPSHOT", "NO", "-UserDidCompleteSetup", "YES", "-userType", "citizen",
            "-AppleLanguages", "(\(language))", "-AppleLocale", language == "de" ? "de_DE" : "en_US"
        ]
        app.launch()
        defer { app.terminate() }
        return try await SiriService.run(scenario: sample)
    }

    func aggregateMetrics(using aggregator: inout MetricsAggregator) {
        Self.computeSiriMetrics(into: &aggregator)
    }
}
#endif
