import SwiftUI
import MapKit

struct PlaceSearchSheet: View {
    let prompt: String           // e.g. "Search restaurants"
    let onSelect: (PlaceResult) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @StateObject private var service = PlaceSearchService()

    var body: some View {
        NavigationStack {
            List {
                if service.query.trimmingCharacters(in: .whitespaces).isEmpty {
                    // Empty state hint
                    ContentUnavailableView(
                        "Search Apple Maps",
                        systemImage: "map",
                        description: Text("Type a name, address, or category")
                    )
                    .listRowBackground(Color.clear)
                } else if service.completions.isEmpty {
                    ContentUnavailableView.search(text: service.query)
                        .listRowBackground(Color.clear)
                } else {
                    ForEach(service.completions, id: \.self) { completion in
                        Button {
                            Task {
                                if let place = await service.resolve(completion) {
                                    onSelect(place)
                                    dismiss()
                                }
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(completion.title)
                                    .font(.subheadline)
                                    .foregroundStyle(theme.ink)
                                if !completion.subtitle.isEmpty {
                                    Text(completion.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(theme.ink2)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                        .disabled(service.isLoadingDetail)
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(theme.bg)
            .searchable(text: $service.query, placement: .navigationBarDrawer(displayMode: .always), prompt: prompt)
            .navigationTitle("Search Places")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                if service.isLoadingDetail {
                    ToolbarItem(placement: .confirmationAction) {
                        ProgressView()
                    }
                }
            }
        }
    }
}
