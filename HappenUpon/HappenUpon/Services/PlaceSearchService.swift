import MapKit
import Combine

// MARK: - Result model

struct PlaceResult {
    let name: String
    let address: String
    let coordinate: CLLocationCoordinate2D
}

// MARK: - Search service

final class PlaceSearchService: NSObject, ObservableObject, MKLocalSearchCompleterDelegate {

    @Published var query: String = "" {
        didSet { completer.queryFragment = query }
    }
    @Published var completions: [MKLocalSearchCompletion] = []
    @Published var isLoadingDetail = false

    private let completer = MKLocalSearchCompleter()

    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = [.pointOfInterest, .address]
    }

    // MARK: MKLocalSearchCompleterDelegate

    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        completions = completer.results
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        completions = []
    }

    // MARK: Detail fetch

    func resolve(_ completion: MKLocalSearchCompletion) async -> PlaceResult? {
        await MainActor.run { isLoadingDetail = true }
        defer { Task { await MainActor.run { self.isLoadingDetail = false } } }

        let request = MKLocalSearch.Request(completion: completion)
        guard let response = try? await MKLocalSearch(request: request).start(),
              let item = response.mapItems.first else {
            // Fall back to what the completer already gave us
            return PlaceResult(
                name: completion.title,
                address: completion.subtitle,
                coordinate: CLLocationCoordinate2D()
            )
        }

        let name = item.name ?? completion.title

        // Build address from the subtitle (already formatted by MapKit) combined
        // with the title if the subtitle is just a city/region.
        // This avoids the iOS 26 MKAddress / placemark type changes entirely.
        let address: String
        let sub = completion.subtitle.trimmingCharacters(in: .whitespaces)
        if sub.isEmpty {
            address = completion.title
        } else {
            address = sub
        }

        let coordinate = item.location.coordinate
        return PlaceResult(name: name, address: address, coordinate: coordinate)
    }
}
