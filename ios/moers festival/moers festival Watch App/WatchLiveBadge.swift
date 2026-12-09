import SwiftUI

struct WatchLiveBadge: View {

    var body: some View {
        Text("LIVE")
            .font(.system(size: 9, weight: .bold))
            .foregroundColor(.white)
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(Color.red)
            .cornerRadius(4)
    }
}
