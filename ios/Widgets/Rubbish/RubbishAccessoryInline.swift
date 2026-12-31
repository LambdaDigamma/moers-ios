//
//  RubbishAccessoryInline.swift
//  Moers
//
//  Created by Lennart Fischer on 08.06.22.
//  Copyright © 2022 Lennart Fischer. All rights reserved.
//

import RubbishFeature
import SwiftUI
import WidgetKit

struct RubbishAccessoryInline: View {
    let day: String
    let bins: String

    var body: some View {
        Label("\(day) · \(bins)", systemImage: "trash")
    }
}

#Preview("Next collection", as: .accessoryInline) {
    RubbishWidget()
} timeline: {
    RubbishCollectionEntry(date: .now, rubbishPickupItems: RubbishPickupItem.placeholder)
    RubbishCollectionEntry(date: .now, rubbishPickupItems: [])
}
