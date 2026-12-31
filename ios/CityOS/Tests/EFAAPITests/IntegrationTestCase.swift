//
//  IntegrationTestCase.swift
//  
//
//  Created by Lennart Fischer on 10.12.21.
//

import Foundation
import XCTest
@testable import EFAAPI

@MainActor
class IntegrationTestCase: XCTestCase {
    
    override func setUp() async throws {
        try await super.setUp()
        guard ProcessInfo.processInfo.environment["RUN_EFA_INTEGRATION_TESTS"] == "1" else {
            throw XCTSkip("Set RUN_EFA_INTEGRATION_TESTS=1 to run live transit API tests.")
        }
    }
    
    var service: DefaultTransitService {
        DefaultTransitService(loader: DefaultTransitService.defaultLoader())
    }

    func tomorrowAtNoon() throws -> Date {
        let calendar = ITDDateTime.calendar
        let tomorrow = try XCTUnwrap(calendar.date(byAdding: .day, value: 1, to: .now))
        return try XCTUnwrap(calendar.date(bySettingHour: 12, minute: 0, second: 0, of: tomorrow))
    }
    
}
