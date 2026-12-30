#if targetEnvironment(simulator)
import XCTest

@MainActor
final class CityStoreScreenshots: XCTestCase {
    private let marketing = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .appending(path: "../../marketing").standardizedFileURL

    func testCapture() async throws {
        continueAfterFailure = false
        let device = XCUIDevice.shared
        let name = try XCTUnwrap(ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"])
        try XCTSkipUnless(name.hasPrefix("Mein Moers Store - "), "Use the dedicated store simulators.")
        device.orientation = .portrait

        if #available(iOS 27.1, *), let hinge = device.hinge {
            let initialAngle = hinge.angle
            defer { hinge.angle = initialAngle }
            hinge.angle = 0
            try await capture(in: "duo-outer", width: 1398 / 3)
            hinge.angle = .pi
            try await capture(in: "duo-inner", width: 2853 / 3)
        } else {
            try await capture(in: String(name.dropFirst("Mein Moers Store - ".count)))
        }
    }

    private func capture(in folder: String, width: CGFloat? = nil) async throws {
        let output = marketing.appending(path: "out/city-native/\(folder)")
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        let screens = [
            ("home", "Moers"), ("events", "Jazz am Freitag"), ("parking", "Kautzstr."),
            ("rubbish", "Papiertonne"), ("news", "Wochenmarkt"), ("fuel", "Markant")
        ]
        for (index, item) in screens.enumerated() {
            if folder == "duo-outer" && index >= 3 { continue }
            if folder == "duo-inner" && index < 3 { continue }
            let (screen, expected) = item
            let app = XCUIApplication()
            app.launchEnvironment = [
                "CITY_SCREENSHOT_DIRECTORY": marketing.appending(path: "fixtures/city").path,
                "TZ": "Europe/Berlin"
            ]
            app.launchArguments = [
                "-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-FASTLANE_SNAPSHOT", "YES",
                "-ApplePersistenceIgnoreState", "YES", "-CityCapture", screen
            ]
            app.launch()
            defer { app.terminate() }
            XCTAssertTrue(app.wait(for: .runningForeground, timeout: 15))
            if let width {
                XCTAssertEqual(app.windows.firstMatch.frame.width, width, accuracy: 1, folder)
            }
            let content = app.descendants(matching: .any)
                .matching(NSPredicate(format: "label CONTAINS[c] %@", expected)).firstMatch
            XCTAssertTrue(content.waitForExistence(timeout: 12), "\(folder) / \(screen) did not load \(expected)")
            if screen == "parking" {
                try await waitForMapTiles()
            }
            try await Task.sleep(for: .seconds(1))
            try XCUIScreen.main.screenshot().pngRepresentation
                .write(to: output.appending(path: "\(screen).png"), options: .atomic)
        }
    }

    // The parking markers appear on an empty grid before MapKit draws the map.
    // The Moers viewport in this fixture includes green parkland on every device.
    private func waitForMapTiles() async throws {
        for _ in 0..<20 {
            try await Task.sleep(for: .seconds(2))
            let image = try XCTUnwrap(XCUIScreen.main.screenshot().image.cgImage)
            let sample = try XCTUnwrap(CGContext(
                data: nil, width: 96, height: 96, bitsPerComponent: 8, bytesPerRow: 96 * 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ))
            sample.draw(image, in: CGRect(x: 0, y: 0, width: 96, height: 96))
            let bytes = try XCTUnwrap(sample.data?.assumingMemoryBound(to: UInt8.self))
            var green = 0
            for offset in stride(from: 0, to: 96 * 96 * 4, by: 4) {
                let channel = Int(bytes[offset + 1])
                if channel > 135, channel > Int(bytes[offset]) + 8, channel > Int(bytes[offset + 2]) + 20 {
                    green += 1
                }
            }
            if green > 40 { return }
        }
        XCTFail("MapKit did not load the Moers map. Check the simulator network and retry.")
    }
}
#endif
