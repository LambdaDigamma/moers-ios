import SwiftUI

struct WasteCollectionSnippet: View {
    let collection: WasteCollectionEntity

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 4) {
                Text(collection.day).font(.headline)
                Text(collection.name)
            }
        } icon: {
            Image(systemName: "trash.fill").foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
    }
}

#Preview {
    WasteCollectionSnippet(collection: .init(date: .now, types: [.organic, .paper]))
}
