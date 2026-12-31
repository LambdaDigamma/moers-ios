import Foundation

nonisolated struct StopSequenceResponse: BaseModel, Sendable {
    let sequence: TransitStopSequence

    private enum CodingKeys: String, CodingKey {
        case sequence = "itdStopSeqCoordRequest"
    }
}
