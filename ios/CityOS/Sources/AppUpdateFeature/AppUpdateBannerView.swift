import SwiftUI

public struct AppUpdateBannerView: View {
    private let presentation: AppUpdatePresentation
    private let copy: AppUpdateCopy
    private let onUpdate: (URL) -> Void
    private let onClose: () -> Void

    public init(
        presentation: AppUpdatePresentation,
        copy: AppUpdateCopy = AppUpdateCopy(),
        onUpdate: @escaping (URL) -> Void,
        onClose: @escaping () -> Void
    ) {
        self.presentation = presentation
        self.copy = copy
        self.onUpdate = onUpdate
        self.onClose = onClose
    }

    public var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "arrow.down.app.fill")
                .font(.headline)
                .foregroundColor(.accentColor)
                .frame(width: 32, height: 32)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(copy.bannerTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.primary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)

                Text(copy.bannerMessage)
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                onUpdate(presentation.storeURL)
            } label: {
                Text(copy.updateButtonTitle)
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .foregroundColor(.black)
                    .background(Capsule().fill(Color.accentColor))
            }
            .buttonStyle(.plain)

            Button {
                onClose()
            } label: {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundColor(.secondary)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(copy.closeButtonTitle))
        }
        .padding(.leading, 12)
        .padding(.trailing, 10)
        .padding(.vertical, 10)
        .background(.regularMaterial, in: Capsule())
        .overlay {
            Capsule()
                .strokeBorder(Color.primary.opacity(0.08))
        }
        .shadow(color: Color.black.opacity(0.18), radius: 12, x: 0, y: 6)
    }
}
