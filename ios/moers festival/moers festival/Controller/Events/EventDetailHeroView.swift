import SwiftUI
import UIKit

/// Extends only the artwork. Credits, text, and controls stay in the safe area.
struct EventDetailHeroView: View {
    let image: ContentImage
    let contentWidth: CGFloat
    let viewportHeight: CGFloat

    private var height: CGFloat {
        let width = CGFloat(max(image.width ?? 16, 1))
        let height = CGFloat(max(image.height ?? 9, 1))
        return min(contentWidth * height / width, viewportHeight * 0.65, 520)
    }

    var body: some View {
        GeometryReader { geometry in
            let pull = max(geometry.frame(in: .named("EventDetail.Scroll")).minY, 0)
            let artworkHeight = geometry.size.height + pull

            extendedArtwork(height: artworkHeight)
                .frame(height: artworkHeight)
                .offset(y: -pull)
        }
        .frame(height: height)
    }

    @ViewBuilder private func extendedArtwork(height: CGFloat) -> some View {
        if #available(iOS 26, tvOS 26, *) {
            artwork(height: height).backgroundExtensionEffect()
        } else {
            artwork(height: height)
        }
    }

    private func artwork(height: CGFloat) -> some View {
        EventDetailArtworkView(image: image, height: height)
            .accessibilityIdentifier("EventDetail.HeaderImage")
    }
}

#Preview {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("festival-header-preview.png")
    let image = UIGraphicsImageRenderer(size: CGSize(width: 320, height: 180)).image { context in
        UIColor.systemIndigo.setFill()
        context.fill(CGRect(x: 0, y: 0, width: 320, height: 180))
        UIColor.systemPink.setFill()
        context.fill(CGRect(x: 160, y: 0, width: 160, height: 180))
    }
    let savedImage = try? image.pngData()?.write(to: url)
    GeometryReader { geometry in
        ScrollView {
            EventDetailHeroView(
                image: ContentImage(url: url, width: savedImage != nil ? 320 : nil, height: 180, alt: "Event artwork"),
                contentWidth: geometry.size.width,
                viewportHeight: geometry.size.height
            )
        }
        .coordinateSpace(name: "EventDetail.Scroll")
        .scrollBounceBehavior(.always, axes: .vertical)
    }
}
