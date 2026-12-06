import Nuke
import NukeUI
import SwiftUI

struct EventDetailArtworkView: View {
    let image: ContentImage
    let height: CGFloat

    var body: some View {
        LazyImage(url: image.url) { state in
            Group {
                if let image = state.image {
                    image
                        .resizable()
                        .scaledToFill()
                        .accessibilityLabel(self.image.alt ?? "")
                        .accessibilityHidden(self.image.alt == nil)
                } else if state.error != nil {
                    // A picture that cannot load (offline, server error) leaves a quiet area,
                    // not the error text.
                    Color(.secondarySystemBackground)
                        .accessibilityHidden(true)
                } else {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                }
            }
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .top)
            .clipped()
            .modifier(EventDetailImageTransition(height: height, isBlurEnabled: state.image != nil))
        }
        .pipeline(.shared)
    }
}
