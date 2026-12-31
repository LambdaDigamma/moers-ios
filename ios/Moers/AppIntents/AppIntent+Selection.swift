import AppIntents

extension AppIntent {
    /// Only the parameter for the selected source is required.
    nonisolated func selection<T: AppEntity>(_ parameter: IntentParameter<T?>) throws -> T {
        guard let entity = parameter.wrappedValue else { throw parameter.needsValueError() }
        return entity
    }
}
