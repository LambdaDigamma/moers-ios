#if DEBUG && targetEnvironment(simulator)
struct ScreenshotStation: Decodable {
    let brand: String
    let street: String
    let price: Double
}
#endif
