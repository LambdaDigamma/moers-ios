import AppIntents

// The .tool macro requires the entire intent to target iOS 27.3. Apply its availability-
// gated conformance separately so the same actions still work in iOS 17 Shortcuts.
#if compiler(>=6.4.4)
@available(iOS 27.3, *)
extension FindAvailableParkingIntent: ToolIntent {}

@available(iOS 27.3, *)
extension FindCityEventsIntent: ToolIntent {}

@available(iOS 27.3, *)
extension FindCityPanoramasIntent: ToolIntent {}

@available(iOS 27.3, *)
extension FindCityPlacesIntent: ToolIntent {}

@available(iOS 27.3, *)
extension FindFuelPricesIntent: ToolIntent {}

@available(iOS 27.3, *)
extension FindTransitConnectionsIntent: ToolIntent {}

@available(iOS 27.3, *)
extension FindTransitStopsIntent: ToolIntent {}

@available(iOS 27.3, *)
extension GetCityLinkIntent: ToolIntent {}

@available(iOS 27.3, *)
extension GetCityLocationIntent: ToolIntent {}

@available(iOS 27.3, *)
extension GetCommunityRadioIntent: ToolIntent {}

@available(iOS 27.3, *)
extension GetDeparturesIntent: ToolIntent {}

@available(iOS 27.3, *)
extension GetEventCalendarFileIntent: ToolIntent {}

@available(iOS 27.3, *)
extension GetFreeParkingSpacesIntent: ToolIntent {}

@available(iOS 27.3, *)
extension GetFuelPriceIntent: ToolIntent {}

@available(iOS 27.3, *)
extension GetLocalNewsIntent: ToolIntent {}

@available(iOS 27.3, *)
extension GetNextWasteCollectionIntent: ToolIntent {}

@available(iOS 27.3, *)
extension GetOpeningHoursIntent: ToolIntent {}

@available(iOS 27.3, *)
extension GetParkingTimerEndIntent: ToolIntent {}

@available(iOS 27.3, *)
extension GetSavedParkingLocationIntent: ToolIntent {}

@available(iOS 27.3, *)
extension GetWasteCollectionsIntent: ToolIntent {}

@available(iOS 27.3, *)
extension OpenCityEventIntent: ToolIntent {}

@available(iOS 27.3, *)
extension OpenCityPlaceIntent: ToolIntent {}

@available(iOS 27.3, *)
extension OpenCitySectionIntent: ToolIntent {}

@available(iOS 27.3, *)
extension OpenDepartureBoardIntent: ToolIntent {}

@available(iOS 27.3, *)
extension OpenFuelStationIntent: ToolIntent {}

@available(iOS 27.3, *)
extension OpenLocalNewsIntent: ToolIntent {}

@available(iOS 27.3, *)
extension OpenParkingAreaIntent: ToolIntent {}

@available(iOS 27.3, *)
extension OpenRadioBroadcastIntent: ToolIntent {}

@available(iOS 27.3, *)
extension SetEventFavoriteIntent: ToolIntent {}

@available(iOS 27.3, *)
extension ShowTransitConnectionsIntent: ToolIntent {}
#endif
