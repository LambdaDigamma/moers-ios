#if DEBUG && targetEnvironment(simulator)
struct ScreenshotParkingArea: Decodable {
    let name: String
    let capacity: Int
    let free: Int
    let latitude: Double?
    let longitude: Double?
    let secondsAgo: Double
}
#endif
