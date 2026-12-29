//
//  RubbishPickupRow.swift
//  
//
//  Created by Lennart Fischer on 15.12.21.
//

import SwiftUI

public struct RubbishPickupRow: View {
    
    @ScaledMetric var iconSize: CGFloat = 44
    
    private let item: RubbishPickupItem
    private static let pickupDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .full
        formatter.timeZone = RubbishPickupItem.collectionCalendar.timeZone
        return formatter
    }()
    
    public init(item: RubbishPickupItem) {
        self.item = item
    }
    
    public var body: some View {
        
        HStack(alignment: .center) {
            
            RubbishTypeIcon(type: item.type)
                .frame(width: iconSize)
            
            VStack(alignment: .leading, spacing: 4) {
                
                Text(item.type.title)
                    .font(.body)
                    .fontWeight(.semibold)
                
                Text(item.date, formatter: Self.pickupDate)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        
    }
    
}

struct RubbishPickupRow_Previews: PreviewProvider {
    
    static var previews: some View {
        
        let item = RubbishPickupItem(
            date: .init(timeIntervalSinceNow: 1 * 24 * 60 * 60),
            type: .residual
        )
        
        RubbishPickupRow(item: item)
            .padding()
            .previewLayout(.sizeThatFits)
        
        RubbishPickupRow(item: item)
            .padding()
            .previewLayout(.sizeThatFits)
            .preferredColorScheme(.dark)
        
    }
    
}
