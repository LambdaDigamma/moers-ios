import SwiftUI

public struct AppUpdateSheetView: View {
    private let presentation: AppUpdatePresentation
    private let copy: AppUpdateCopy
    private let onUpdate: (URL) -> Void
    private let onClose: () -> Void

    @Environment(\.dismiss) private var dismiss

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
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if presentation.allowsDismissal {
                        closeButton
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .padding(.bottom, 12)
                    }

                    statusIcon
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.bottom, 38)

                    headerSection
                    versionBadge
                        .padding(.top, 18)

                    actionSection
                        .padding(.top, 34)

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 24)
                .padding(.top, presentation.allowsDismissal ? 18 : 68)
                .padding(.bottom, 28)
                .frame(maxWidth: 460, minHeight: proxy.size.height, alignment: .top)
                .frame(maxWidth: .infinity)
            }
        }
    }

    @ViewBuilder
    private var closeButton: some View {
        Button {
            onClose()
            dismiss()
        } label: {
            Image(systemName: "xmark")
                .font(.body.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(width: 38, height: 38)
                .background(.regularMaterial, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(copy.closeButtonTitle))
    }

    private var statusIcon: some View {
        Image(systemName: "arrow.down")
            .font(.system(size: 32, weight: .bold))
            .foregroundStyle(.black)
            .frame(width: 60, height: 60)
            .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
            .accessibilityHidden(true)
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 10) {
                Text(sheetTitle)
                    .font(.title.weight(.bold))
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(sheetSubtitle)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(sheetBody)
                .font(.body)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private var versionBadge: some View {
        if let version = presentation.version {
            Text("Version \(version)", bundle: .module)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.quaternary, in: Capsule())
        }
    }

    private var actionSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            updateButton

            if presentation.allowsDismissal == false {
                Text(copy.sheetRequiredFooter)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder
    private var updateButton: some View {
        if #available(iOS 26.0, macOS 26.0, watchOS 26.0, tvOS 26.0, *) {
            Button {
                onUpdate(presentation.storeURL)
            } label: {
                updateButtonLabel
                    .foregroundStyle(.black)
            }
            .buttonStyle(.glassProminent)
            .tint(.accentColor)
        } else {
            Button {
                onUpdate(presentation.storeURL)
            } label: {
                updateButtonLabel
                    .foregroundStyle(.black)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.accentColor))
            }
            .buttonStyle(.plain)
        }
    }

    private var updateButtonLabel: some View {
        Text(updateButtonTitle)
            .font(.headline.weight(.semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
    }

    private var sheetTitle: String {
        presentation.allowsDismissal ? copy.sheetTitle : copy.requiredSheetTitle
    }

    private var sheetSubtitle: String {
        presentation.allowsDismissal ? copy.sheetSubtitle : copy.requiredSheetSubtitle
    }

    private var sheetBody: String {
        presentation.allowsDismissal ? copy.sheetBody : copy.requiredSheetBody
    }

    private var updateButtonTitle: String {
        presentation.allowsDismissal ? copy.updateButtonTitle : copy.requiredUpdateButtonTitle
    }
}
