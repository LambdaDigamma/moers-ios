//
//  ContentPicture.swift
//  moers festival
//

import NukeUI
import SwiftUI

/// A picture from the festival API at its own aspect ratio, with rounded corners. While it
/// loads, or when it cannot load, the area stays quiet.
struct ContentPicture: View {

    let image: ContentImage
    var showsCredits = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            LazyImage(url: image.url) { state in
                if let loaded = state.image {
                    loaded.resizable().scaledToFit()
                } else {
                    Color.secondary.opacity(0.1)
                }
            }
            .aspectRatio(image.aspectRatio ?? 4 / 3, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .accessibilityLabel(image.alt ?? "")
            .accessibilityHidden(image.alt == nil)

            if showsCredits, let credits = image.credits {
                Text("© \(credits)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

}
