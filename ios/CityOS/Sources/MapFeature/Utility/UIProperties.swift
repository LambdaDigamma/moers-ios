//
//  UIProperties.swift
//  Moers
//
//  Created by Lennart Fischer on 06.04.19.
//  Copyright © 2019 Lennart Fischer. All rights reserved.
//

import Core
import UIKit

public struct UIProperties {
    
    public static func symbolName(for location: Location) -> String {
        if location is Camera { return "camera.fill" }
        if location is PetrolStationViewModel { return "fuelpump.fill" }
        return "mappin.circle.fill"
    }

    @MainActor
    static func listContent(for location: Location) -> UIListContentConfiguration {
        var content = UIListContentConfiguration.subtitleCell()
        content.text = location.name
        content.secondaryText = detailSubtitle(for: location)
        content.textProperties.font = .preferredFont(forTextStyle: .headline)
        content.secondaryTextProperties.font = .preferredFont(forTextStyle: .subheadline)
        content.textProperties.numberOfLines = 0
        content.secondaryTextProperties.numberOfLines = 0
        content.textProperties.color = .label
        content.secondaryTextProperties.color = .secondaryLabel
        let badge: (symbol: String, color: UIColor)
        switch location {
        case is Camera: badge = ("camera.circle.fill", .systemGreen)
        case is PetrolStationViewModel: badge = ("fuelpump.circle.fill", .systemRed)
        default: badge = ("mappin.circle.fill", .systemOrange)
        }
        let palette = UIImage.SymbolConfiguration(paletteColors: [.white, badge.color])
        content.image = UIImage(systemName: badge.symbol, withConfiguration: palette)
        content.imageProperties.preferredSymbolConfiguration = .init(pointSize: 28, weight: .semibold)
        content.imageProperties.reservedLayoutSize = CGSize(width: 32, height: 32)
        content.imageToTextPadding = 12
        content.textToSecondaryTextVerticalPadding = 2
        content.directionalLayoutMargins = .init(top: 12, leading: 16, bottom: 12, trailing: 16)
        return content
    }

    public static func detailImage(for location: Location) -> UIImage {
        
        if location is Camera {
            return UIImage(named: "camera") ?? UIImage(systemName: "camera.fill") ?? UIImage()
        }/* else if location is BikeChargingStation {
            return #imageLiteral(resourceName: "ebike")
        }*/ else if location is Entry {
            return UIImage(named: "entry") ?? UIImage(systemName: "mappin.circle.fill") ?? UIImage()
        } else if location is PetrolStationViewModel {
            return UIImage(named: "petrol") ?? UIImage(systemName: "fuelpump.fill") ?? UIImage()
        } else {
            return UIImage()
        }
        
    }
    
    public static func detailSubtitle(for location: Location) -> String {
        detailSubtitle(for: location, showsOpeningStatus: true)
    }

    static func detailSubtitle(for location: Location, showsOpeningStatus: Bool) -> String {
        
        if let location = location as? Entry {

            if location.distance.value != 0 {
                
                let dist = prettifyDistance(distance: location.distance.converted(to: .meters).value)
                
                return "\(dist) · \(location.street) \(location.houseNumber ?? "")"
                
            } else {
                return location.street + " " + (location.houseNumber ?? "")
            }
            
        } else if let location = location as? PetrolStationViewModel {
            let status = location.isOpen ? String(localized: "open", bundle: .module) : String(localized: "closed", bundle: .module)
            let street = [location.street, location.houseNumber].compactMap { $0 }.joined(separator: " ")
            let distance = location.distance.converted(to: .meters).value
            return [distance > 0 ? prettifyDistance(distance: distance) : nil, showsOpeningStatus ? status : nil, street]
                .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")

        } else {
            
            if location.distance.value != 0 {
                
                let dist = prettifyDistance(distance: location.distance.converted(to: .meters).value)
                
                return "\(dist) · \(location.localizedCategory)"
                
            } else {
                return location.localizedCategory
            }
            
        }
        
    }
    
}
