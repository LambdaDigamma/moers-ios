import SwiftUI

/// The host supplies the surrounding material and the content margins.
struct CityEntityCard<Detail: View>: View {
    let title: String
    let icon: String
    let color: Color
    @ViewBuilder var detail: Detail

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label {
                Text(title)
                    .font(.headline)
                    .lineLimit(3)
            } icon: {
                Image(systemName: icon)
                    .foregroundStyle(color)
                    .accessibilityHidden(true)
            }

            detail
                .font(.subheadline)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Parking") {
    CityEntityCard(title: "Kastell", icon: "parkingsign.circle.fill", color: .blue) {
        Text("Free spaces: \(76)").bold()
        LabeledContent("Last Updated", value: Date.now.formatted(date: .abbreviated, time: .shortened))
    }
    .padding()
}
