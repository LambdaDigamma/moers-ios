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

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize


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
                    ContentVideoPlayer(video: video)
                        .id(video.url)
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
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(dynamicTypeSize))
        let rendered = RichTextRenderer(traits: traits).attributedString(for: text)
        return (try? AttributedString(rendered, including: \.uiKit)) ?? AttributedString(rendered.string)
    }

}

/// Keeps one player per video for as long as the block is shown; a different video at the
/// same place gets its own view (`.id(video.url)`) and so its own player.
private struct ContentVideoPlayer: View {

    let video: ContentVideo
    @State private var player: AVPlayer?

    var body: some View {
        VideoPlayer(player: player)
            .aspectRatio(video.aspectRatio ?? 16 / 9, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .onAppear { player = player ?? AVPlayer(url: video.url) }
            .onDisappear { player?.pause() }
    }

}
