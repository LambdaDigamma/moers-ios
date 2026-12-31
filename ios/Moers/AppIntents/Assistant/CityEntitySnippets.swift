#if compiler(>=6.4.4)
import AppIntents
import SwiftUI

// Card snippets may render while the app is suspended. Use only the resolved entity.
// Compact surfaces retain the system display representation.
// Swift 6.4.4 crashes when it extracts nested view conditions from snippet properties.
// Keep those view builders in methods, outside App Intents metadata extraction.
@available(iOS 27.3, *)
extension ParkingAreaEntity: SnippetRepresentableEntity {
    static var snippet: some Snippet {
        CardSnippet(supportedFamilies: [.standard]) { area, _ in
            area.makeCard()
        }
    }

    @MainActor
    private func makeCard() -> some View {
        CityEntityCard(title: name, icon: "parkingsign.circle.fill", color: .blue) {
            if let free = freeSpaces {
                Text("Free spaces: \(free)").bold()
            } else if isOpen == false {
                Text("Closed")
            } else {
                Text("Availability unknown")
            }
            if let date = updatedAt {
                LabeledContent("Last Updated", value: date.formatted(date: .abbreviated, time: .shortened))
            }
        }
    }
}

@available(iOS 27.3, *)
extension FuelStationEntity: SnippetRepresentableEntity {
    static var snippet: some Snippet {
        CardSnippet(supportedFamilies: [.standard]) { station, _ in
            station.makeCard()
        }
    }

    @MainActor
    private func makeCard() -> some View {
        CityEntityCard(title: name, icon: "fuelpump.fill", color: .orange) {
            Text(address).foregroundStyle(.secondary)
            if !isOpen {
                Text("Closed")
            } else if diesel == nil && superE5 == nil && superE10 == nil {
                Text("No current prices.")
            } else {
                ForEach(FuelGrade.allCases, id: \.self) { grade in
                    if let price = price(for: grade) {
                        LabeledContent {
                            Text(price, format: .currency(code: "EUR").precision(.fractionLength(3)))
                        } label: {
                            Text(grade.localizedStringResource)
                        }
                    }
                }
                Text("Prices per liter from Tankerkönig").font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

@available(iOS 27.3, *)
extension CityEventEntity: SnippetRepresentableEntity {
    static var snippet: some Snippet {
        CardSnippet(supportedFamilies: [.standard]) { event, _ in
            event.makeCard()
        }
    }

    @MainActor
    private func makeCard() -> some View {
        CityEntityCard(title: name, icon: "calendar", color: .red) {
            if !summary.isEmpty { Text(summary) }
            if let overview, !overview.isEmpty {
                Text(overview).lineLimit(3).foregroundStyle(.secondary)
            }
            if isFree == true { Text("Free Admission").bold() }
        }
    }
}

@available(iOS 27.3, *)
extension CityPlaceEntity: SnippetRepresentableEntity {
    static var snippet: some Snippet {
        CardSnippet(supportedFamilies: [.standard]) { place, _ in
            place.makeCard()
        }
    }

    @MainActor
    private func makeCard() -> some View {
        CityEntityCard(title: name, icon: "mappin.circle.fill", color: .green) {
            if !address.isEmpty { Text(address) }
            if let phone { Label(phone, systemImage: "phone") }
            if let site = website?.host() { Label(site, systemImage: "globe") }
        }
    }
}

@available(iOS 27.3, *)
extension TransitDepartureEntity: SnippetRepresentableEntity {
    static var snippet: some Snippet {
        CardSnippet(supportedFamilies: [.standard]) { row, _ in
            row.makeCard()
        }
    }

    @MainActor
    private func makeCard() -> some View {
        CityEntityCard(title: "\(line) → \(direction)", icon: "bus.fill", color: .teal) {
            Text(stop.name).foregroundStyle(.secondary)
            LabeledContent("Departure Time", value: departure.formatted(date: .omitted, time: .shortened))
            if let scheduled, let delay = delayMinutes, delay != 0 {
                LabeledContent("Scheduled Departure", value: scheduled.formatted(date: .omitted, time: .shortened))
            }
            if let platform {
                if platformChanged {
                    LabeledContent("Platform Changed", value: platform).bold()
                } else {
                    LabeledContent("Platform", value: platform)
                }
            }
        }
    }
}

@available(iOS 27.3, *)
extension TransitConnectionEntity: SnippetRepresentableEntity {
    static var snippet: some Snippet {
        CardSnippet(supportedFamilies: [.standard]) { trip, _ in
            trip.makeCard()
        }
    }

    @MainActor
    private func makeCard() -> some View {
        CityEntityCard(title: "\(origin.name) → \(destination.name)", icon: "tram.fill", color: .teal) {
            Text((departure..<arrival).formatted(.interval.day().month().hour().minute()))
            if !lines.isEmpty { Text(lines.joined(separator: " → ")).bold() }
            LabeledContent("Transfers", value: transfers.formatted())
        }
    }
}

@available(iOS 27.3, *)
extension LocalNewsEntity: SnippetRepresentableEntity {
    static var snippet: some Snippet {
        CardSnippet(supportedFamilies: [.standard]) { article, _ in
            article.makeCard()
        }
    }

    @MainActor
    private func makeCard() -> some View {
        CityEntityCard(title: headline, icon: "newspaper.fill", color: .indigo) {
            if let source = publisher ?? link.host() { Text(source) }
            if let date = published {
                Text(date.formatted(date: .abbreviated, time: .shortened)).foregroundStyle(.secondary)
            }
        }
    }
}

@available(iOS 27.3, *)
extension RadioBroadcastEntity: SnippetRepresentableEntity {
    static var snippet: some Snippet {
        CardSnippet(supportedFamilies: [.standard]) { show, _ in
            show.makeCard()
        }
    }

    @MainActor
    private func makeCard() -> some View {
        CityEntityCard(title: title, icon: "radio.fill", color: .purple) {
            if let end = end, end > start {
                Text((start..<end).formatted(.interval.day().month().hour().minute()))
            } else {
                Text(start.formatted(date: .abbreviated, time: .shortened))
            }
            if let site = website?.host() { Text(site).foregroundStyle(.secondary) }
        }
    }
}

@available(iOS 27.3, *)
extension WasteCollectionEntity: SnippetRepresentableEntity {
    static var snippet: some Snippet {
        CardSnippet(supportedFamilies: [.standard]) { collection, _ in
            WasteCollectionSnippet(collection: collection)
        }
        .contentMarginsDisabled()
    }
}
#endif
