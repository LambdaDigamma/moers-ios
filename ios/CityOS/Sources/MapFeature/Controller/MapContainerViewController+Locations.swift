import Core
import CoreLocation
import FuelFeature

extension MapContainerViewController {
    func loadLocations() {
        let entries = Task { await loadEntries() }
        entriesTask = entries
        camerasTask = Task {
            await entries.value
            loadPetrolStations()
            await loadCameras()
        }
    }

    /// Select the map's own annotation, even when the map has just opened.
    public func showEntry(id: String) async -> Bool {
        loadViewIfNeeded()
        await entriesTask?.value
        guard !Task.isCancelled,
              let entry = locations.first(where: { ($0 as? Entry)?.mapIdentifier == id }) as? Entry,
              entry.isPublicOnMap else { return false }
        showLocation(entry, userInitiated: false, animated: false)
        return true
    }

    public func showPanorama(id: PanoID) async -> Bool {
        loadViewIfNeeded()
        await camerasTask?.value
        guard !Task.isCancelled,
              let camera = locations.first(where: { ($0 as? Camera)?.id == id }) else { return false }
        showLocation(camera, userInitiated: false, animated: false)
        return true
    }

    public func addLocation(_ location: Location) {
        self.locations.append(location)
        self.mapViewController.addLocation(location)
        self.searchViewController.addLocation(location)
    }
}

private extension MapContainerViewController {
    func loadEntries() async {

        do {

            let entries = try await entryManager.mapEntries()

            self.searchViewController.didReceiveEntries(entries)
            self.mapViewController.didReceiveEntries(entries)

            self.locations = self.locations.filter { !($0 is Entry) }
            self.locations.append(contentsOf: entries)
            onEntriesLoaded?(entries)

        } catch {
            print(error.localizedDescription)
        }

    }

    func loadCameras() async {

        do {
            let cameras = try await cameraManager.getCameras(shouldReload: false)

            self.searchViewController.didReceiveCameras(cameras)
            self.mapViewController.didReceiveCameras(cameras)

            self.locations = self.locations.filter { !($0 is Camera) }
            self.locations.append(contentsOf: cameras)
        } catch {
            print(error.localizedDescription)
        }

    }

    func loadPetrolStations() {

        Task {
            do {
                let preferredPetrolType = petrolManager.petrolType

                let petrolStations = try await petrolManager.getPetrolStations(
                    coordinate: CLLocationCoordinate2D(latitude: 51.4516, longitude: 6.6255),
                    radius: 10,
                    sorting: .distance,
                    type: preferredPetrolType,
                    shouldReload: false
                )

                await MainActor.run {

                    let stations = petrolStations.map { (petrolStation: FuelFeature.PetrolStation) in

                        return MapFeature.PetrolStationViewModel(
                            id: petrolStation.id,
                            name: petrolStation.name,
                            brand: petrolStation.name,
                            street: petrolStation.street,
                            place: petrolStation.place,
                            houseNumber: petrolStation.houseNumber,
                            postCode: petrolStation.postCode,
                            lat: petrolStation.lat, lng: petrolStation.lng,
                            // The fuel service measures from the city center. LocationManager supplies the user's distance.
                            dist: nil,
                            diesel: petrolStation.diesel,
                            e5: petrolStation.e5,
                            e10: petrolStation.e10,
                            price: petrolStation.price,
                            isOpen: petrolStation.isOpen,
                            wholeDay: petrolStation.wholeDay,
                            openingTimes: (petrolStation.openingTimes ?? []).map { openingTime in
                                MapFeature.PetrolStationViewModel.TimeEntry(
                                    text: openingTime.text, start: openingTime.start, end: openingTime.end
                                )
                            },
                            overrides: petrolStation.overrides,
                            state: petrolStation.state
                        )

                    }

                    self.searchViewController.didReceivePetrolStations(stations)
                    self.mapViewController.didReceivePetrolStations(stations)

                    self.locations = self.locations.filter { !($0 is MapFeature.PetrolStationViewModel) }
                    self.locations.append(contentsOf: stations)

                }
            } catch {
                print("Error loading petrol stations: \(error.localizedDescription)")
            }
        }

    }

}
