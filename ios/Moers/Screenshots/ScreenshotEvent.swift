#if DEBUG && targetEnvironment(simulator)
import Foundation

struct ScreenshotEvent: Decodable {
    let name: String
    let category: String
    let venue: String
    let photo: String?
    let start: Date
    let end: Date
}
#endif
