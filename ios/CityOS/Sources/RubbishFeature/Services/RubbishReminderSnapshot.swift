import Foundation

/// Reuse only a schedule that was checked for this exact street and Berlin day.
nonisolated struct RubbishReminderSnapshot: Codable {
    let verifiedAt: Date
    let street: RubbishCollectionStreet
    let items: [RubbishPickupItem]
}
