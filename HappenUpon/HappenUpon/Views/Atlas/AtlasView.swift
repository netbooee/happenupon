import SwiftUI

struct AtlasView: View {
    @Environment(\.theme) private var theme
    @State private var selectedTab = 0

    private let tabs = ["Bucket List", "States", "Airport Game"]

    var body: some View {
        NavigationStack {
            ZStack {
                theme.bg.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Segmented picker
                    Picker("", selection: $selectedTab) {
                        ForEach(tabs.indices, id: \.self) { i in
                            Text(tabs[i]).tag(i)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 12)

                    // Tab content
                    Group {
                        switch selectedTab {
                        case 0: BucketListView()
                        case 1: StateTrackerView()
                        default: AirportMatchView()
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .navigationTitle("Atlas")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}
