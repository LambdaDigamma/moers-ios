import Foundation

nonisolated public struct RemoteAppUpdateConfiguration: Equatable, Sendable {
    public static let disabled = RemoteAppUpdateConfiguration(forceUpdate: false, enableClosing: false)

    public let forceUpdate: Bool
    public let enableClosing: Bool

    public init(forceUpdate: Bool, enableClosing: Bool) {
        self.forceUpdate = forceUpdate
        self.enableClosing = enableClosing
    }
}

public protocol RemoteAppUpdateConfigurationLoading: Sendable {
    func fetchConfiguration() async throws -> RemoteAppUpdateConfiguration
}
