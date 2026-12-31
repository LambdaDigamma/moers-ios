//
//  TripRequestConfiguration.swift
//  
//
//  Created by Lennart Fischer on 08.04.22.
//

import Foundation

nonisolated public enum RouteType: String, Codable, CaseIterable, Identifiable {
    
    case leastTime = "LEASTTIME"
    case leastInterchange = "LEASTINTERCHANGE"
    case leastWalking = "LEASTWALKING"
    
    public var id: String {
        self.rawValue
    }
    
    public var localizedName: String {
        switch self {
            case .leastTime:
                return String(localized: "Fastest route", bundle: .module)
            case .leastInterchange:
                return String(localized: "Fewest transfers", bundle: .module)
            case .leastWalking:
                return String(localized: "Shortest walking distance", bundle: .module)
        }
    }
    
}

nonisolated public enum ChangeSpeed: String, Codable, CaseIterable, Identifiable {
    
    case fast = "fast"
    case normal = "normal"
    case slow = "slow"
    
    public var id: String {
        self.rawValue
    }
    
    public var localizedName: String {
        switch self {
            case .fast:
                return String(localized: "Fast", bundle: .module)
            case .normal:
                return String(localized: "Normal", bundle: .module)
            case .slow:
                return String(localized: "Slow", bundle: .module)
        }
    }
    
}

nonisolated public enum LineRestriction: Int, Codable {
    
    /// All lines (`alle Linien`)
    case `default` = 400
    
    /// All lines with out ICE (`alle Linien außer ICE`)
    case withoutICE = 401
    
    /// All lines in network without surcharge (`Verbund ohne Aufschlag`)
    case networkWithoutSurcharge = 402
    
    /// All lines in network and local transport (`Verbund und Nahverkehr`)
    case networkAndLocalTransport = 403
    
}

extension TripRequest {
    
    public struct Configuration: Equatable, Hashable, Codable {
        
        internal init(
            calcNumberOfTrips: Int = 4,
            calcOneDirection: Bool = true,
            useRealtime: Bool = true,
            imparedOptionsActive: Bool = false,
            lowPlatformVhcl: Bool = false,
            noElevators: Bool = false,
            noSolidStairs: Bool = false,
            wheelchair: Bool = false,
            maxChanges: Int = 9,
            routeType: RouteType = .leastTime
        ) {
            self.calcNumberOfTrips = calcNumberOfTrips
            self.calcOneDirection = calcOneDirection
            self.useRealtime = useRealtime
            self.imparedOptionsActive = imparedOptionsActive
            self.lowPlatformVhcl = lowPlatformVhcl
            self.noElevators = noElevators
            self.noSolidStairs = noSolidStairs
            self.wheelchair = wheelchair
            self.maxChanges = maxChanges
            self.routeType = routeType
        }
        
        public init() {
            
        }
        
        /// Specifies the number of trips by public transport.
        /// By default, four trips are calculated.
        /// If there are alternative trips, the specified number can be exceeded.
        public var calcNumberOfTrips: Int = 4
        
        /// By default, one of the trips is output before the selected
        /// departure time or after the selected arrival time.
        /// This parameter suppresses the default behavior.
        public var calcOneDirection: Bool = true
        
        /// Activates the real-time monitoring feature
        public var useRealtime: Bool = true
        
        /// Activates the parameters for limited mobility.
        public var imparedOptionsActive: Bool = false
        
        /// If this parameter is activated, only low-floor
        /// vehicles are taken into account.
        public var lowPlatformVhcl: Bool = false
        
        /// Exclude transfers that require an elevator.
        public var noElevators: Bool = false
        
        /// Only journeys with transfers that do not take place
        /// via normal stairs will be reported.
        public var noSolidStairs: Bool = false
        
        /// Only wheelchair-accessible vehicles are taken into account
        /// in the information. Wheelchair-accessible vehicles have a
        /// lift or ramp or allow level access.
        public var wheelchair: Bool = false
        
        /// Maximum number of changes in a trip.
        /// Trips with more than the specified number of transfers will
        /// be discarded during the trip calculation.
        /// By default, 9 transfers are defined as the maximum number.
        /// Possible values are:
        /// 0 (direct connection), 1, 2, 9
        public var maxChanges: Int = 9
        
        /// Specifies the criteria for optimizing the trip information.
        public var routeType: RouteType = .leastTime

        public var changeSpeed: ChangeSpeed = .normal

        /// An empty set leaves EFA's mode selection unrestricted.
        public var includedMeans: Set<TransportType> = []

        var queryItems: [URLQueryItem] {
            var items = [
                URLQueryItem(name: "ptOptionsActive", value: "1"),
                URLQueryItem(name: "useRealtime", value: useRealtime ? "1" : "0"),
                URLQueryItem(name: "calcNumberOfTrips", value: String(calcNumberOfTrips)),
                URLQueryItem(name: "calcOneDirection", value: calcOneDirection ? "1" : "0"),
                URLQueryItem(name: "maxChanges", value: String(maxChanges)),
                URLQueryItem(name: "routeType", value: routeType.rawValue),
                URLQueryItem(name: "changeSpeed", value: changeSpeed.rawValue)
            ]
            if imparedOptionsActive || lowPlatformVhcl || noElevators || noSolidStairs || wheelchair {
                items.append(URLQueryItem(name: "imparedOptionsActive", value: "1"))
                if lowPlatformVhcl { items.append(URLQueryItem(name: "lowPlatformVhcl", value: "1")) }
                if noElevators { items.append(URLQueryItem(name: "noElevators", value: "1")) }
                if noSolidStairs { items.append(URLQueryItem(name: "noSolidStairs", value: "1")) }
                if wheelchair { items.append(URLQueryItem(name: "wheelchair", value: "1")) }
            }
            if !includedMeans.isEmpty {
                items.append(URLQueryItem(name: "includedMeans", value: "checkbox"))
                for type in TransportType.allCases where includedMeans.contains(type) {
                    items.append(URLQueryItem(name: "inclMOT_\(type.rawValue)", value: "1"))
                }
            }
            return items
        }
        
    }
    
}
