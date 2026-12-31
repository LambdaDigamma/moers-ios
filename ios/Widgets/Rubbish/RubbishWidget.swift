//
//  RubbishWidget.swift
//  WidgetsExtension
//
//  Created by Lennart Fischer on 21.12.21.
//  Copyright © 2021 Lennart Fischer. All rights reserved.
//

import Core
import SwiftUI
import WidgetKit

struct RubbishWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetKinds.rubbish.rawValue, provider: RubbishCollectionProvider()) { entry in
            RubbishCollectionWrapperView(entry: entry)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName(WidgetStrings.RubbishCollection.widgetTitle)
        .description(WidgetStrings.RubbishCollection.widgetDescription)
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryInline, .accessoryRectangular])
    }
}
