import Foundation

extension URL {
    nonisolated var isCityWebLink: Bool {
        guard let scheme = scheme?.lowercased(), scheme == "https" || scheme == "http" else { return false }
        return host?.isEmpty == false
    }
}
