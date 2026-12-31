//
//  RubbishAccessoryRectangle.swift
//  Moers
//
//  Created by Lennart Fischer on 08.06.22.
//  Copyright © 2022 Lennart Fischer. All rights reserved.
//

import RubbishFeature
import SwiftUI
import WidgetKit

struct RubbishAccessoryRectangle: View {
    let day: String
    let bins: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label(day, systemImage: "trash")
                .font(.headline)
                .lineLimit(1)
            Text(bins)
                .font(.subheadline)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Next collection", as: .accessoryRectangular) {
    RubbishWidget()
} timeline: {
    RubbishCollectionEntry(date: .now, rubbishPickupItems: RubbishPickupItem.placeholder)
    RubbishCollectionEntry(date: .now, rubbishPickupItems: [])
}
