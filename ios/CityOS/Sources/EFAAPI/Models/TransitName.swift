import Foundation

public nonisolated enum TransitName {
    /// VRR sometimes appends the written-out train brand to an already complete service number.
    public static func line(_ value: String) -> String {
        let name = value.trimmingCharacters(in: .whitespacesAndNewlines)
        let words = name.split(separator: " ")
        guard words.count == 3, words[1].allSatisfy(\.isNumber) else { return name }
        switch (words[0], words[2]) {
        case ("ICE", "InterCityExpress"), ("IC", "InterCity"), ("FLX", "FlixTrain"):
            return words.prefix(2).joined(separator: " ")
        default: return name
        }
    }

    /// Some stop finder results and older stored searches prefix an already qualified station with its city.
    public static func display(_ name: String) -> String {
        let text = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let comma = text.firstIndex(of: ",") else { return text }
        let city = text[..<comma].trimmingCharacters(in: .whitespacesAndNewlines)
        let rest = text[text.index(after: comma)...].trimmingCharacters(in: .whitespacesAndNewlines)
        guard !city.isEmpty, rest == city || rest.hasPrefix(city + " ") || rest.hasPrefix(city + ",") else { return text }
        return rest
    }
}
