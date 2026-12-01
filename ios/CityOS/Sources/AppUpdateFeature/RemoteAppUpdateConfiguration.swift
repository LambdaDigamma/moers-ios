import Foundation

nonisolated public struct RemoteAppUpdateConfiguration: Codable, Equatable, Sendable {
    public static let disabled = RemoteAppUpdateConfiguration(forceUpdate: false, enableClosing: false)

    public let forceUpdate: Bool
    public let enableClosing: Bool

    public init(forceUpdate: Bool, enableClosing: Bool) {
        self.forceUpdate = forceUpdate
        self.enableClosing = enableClosing
    }

    nonisolated enum CodingKeys: String, CodingKey {
        case forceUpdate = "force_update"
        case enableClosing = "enable_closing"
    }
}

public protocol RemoteAppUpdateConfigurationLoading: Sendable {
    func fetchConfiguration() async throws -> RemoteAppUpdateConfiguration
}
