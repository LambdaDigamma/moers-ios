//
//  ContentBlocksView.swift
//  moers festival
//

import AVKit
import NukeUI
import SwiftUI

/// A body as SwiftUI views, one per block: the event detail's counterpart of the news article
/// cells. Text uses the same renderer as news articles.
struct ContentBlocksView: View {

    let blocks: [ContentBlock]


    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                view(for: block)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private func view(for block: ContentBlock) -> some View {
        switch block {
            case .text(let text):
                Text(attributedText(text))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            case .image(let image, let caption):
                VStack(alignment: .leading, spacing: 6) {
                    picture(image)
                    if let caption {
                        Text(caption).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            case .gallery(let images):
                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        ForEach(Array(images.enumerated()), id: \.offset) { _, image in
                            picture(image).frame(height: 220)
                        }
                    }
                }
                .scrollIndicators(.hidden)
            case .video(let video, let caption):
                VStack(alignment: .leading, spacing: 6) {
                    VideoPlayer(player: AVPlayer(url: video.url))
                        .aspectRatio(video.aspectRatio ?? 16 / 9, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    if let caption {
                        Text(caption).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            case .quote(let text, let source):
                VStack(alignment: .leading, spacing: 4) {
                    Text(text).font(.title3.italic())
                    if let source {
                        Text("— \(source)").font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .padding(.leading, 12)
                .overlay(alignment: .leading) { Rectangle().fill(.tint).frame(width: 3) }
            case .link(let link):
                Link(destination: link.url) {
                    Label(link.title, systemImage: "arrow.up.right.square")
                }
        }
    }

    private func picture(_ image: ContentImage) -> some View {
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
    }

    private func attributedText(_ text: RichText) -> AttributedString {
        let rendered = RichTextRenderer(traits: UITraitCollection.current).attributedString(for: text)
        return (try? AttributedString(rendered, including: \.uiKit)) ?? AttributedString(rendered.string)
    }

}
