import Foundation
import XMLCoder

nonisolated struct ITDMessage: Codable, Hashable, Sendable, DynamicNodeDecoding {
    let code: Int

    static func nodeDecoding(for key: CodingKey) -> XMLDecoder.NodeDecoding {
        .attribute
    }
}
