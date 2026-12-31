import AppIntents
import RubbishFeature

nonisolated enum WasteKind: String, AppEnum {
    case residual, organic, paper, plastic, cuttings

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Waste Type"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .residual: .init(title: "Residual Waste", synonyms: ["General Waste"]),
        .organic: .init(title: "Organic Waste", synonyms: ["Food Waste"]),
        .paper: .init(title: "Paper", synonyms: ["Waste Paper"]),
        .plastic: .init(title: "Yellow Bag", synonyms: ["Packaging Waste"]),
        .cuttings: .init(title: "Garden Waste", synonyms: ["Green Waste"])
    ]

    init(_ type: RubbishWasteType) {
        switch type {
        case .residual: self = .residual
        case .organic: self = .organic
        case .paper: self = .paper
        case .plastic: self = .plastic
        case .cuttings: self = .cuttings
        }
    }
}
