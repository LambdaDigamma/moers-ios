import AppIntents
import FuelFeature

nonisolated enum FuelGrade: String, AppEnum {
    case diesel
    case superE5 = "e5"
    case superE10 = "e10"

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Fuel Type"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .diesel: "Diesel",
        .superE5: .init(title: "Super E5", synonyms: ["E5"]),
        .superE10: .init(title: "Super E10", synonyms: ["E10"])
    ]

    init(_ grade: PetrolType) {
        switch grade {
        case .diesel: self = .diesel
        case .e5: self = .superE5
        case .e10: self = .superE10
        }
    }
}
