import SwiftUI
import MapKit

/// A non-interactive map preview card with a name/subtitle label and a
/// "Directions" button overlaid on the bottom edge.
/// Show this whenever a location has been searched and has a valid coordinate.
struct MapPreviewCard: View {
    @Environment(\.theme) private var theme
    let coordinate: CLLocationCoordinate2D
    let name: String
    var subtitle: String = ""

    /// Returns false for the default (0, 0) coordinate that means "not set".
    static func isValid(_ coord: CLLocationCoordinate2D) -> Bool {
        coord.latitude != 0 || coord.longitude != 0
    }

    private var region: MKCoordinateRegion {
        MKCoordinateRegion(
            center: coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.008, longitudeDelta: 0.008)
        )
    }

    private var mapLabel: String {
        subtitle.isEmpty ? name : "\(name) · \(subtitle)"
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            // Static map — touches pass through to the overlay below
            Map(position: .constant(MapCameraPosition.region(region))) {
                Marker(name, coordinate: coordinate)
                    .tint(.red)
            }
            .mapControlVisibility(.hidden)
            .allowsHitTesting(false)
            .frame(height: 160)

            // Bottom overlay row
            HStack(alignment: .center, spacing: 8) {
                // Location label pill
                Text(mapLabel)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(theme.ink)
                    .lineLimit(1)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))

                Spacer(minLength: 0)

                // Directions button
                Button { openDirections() } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "map")
                            .font(.system(size: 11, weight: .medium))
                        Text("Directions")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(theme.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                }
            }
            .padding(10)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.black.opacity(0.06), lineWidth: 0.5))
        .padding(.horizontal, 16)
    }

    private func openDirections() {
        // iOS 26: MKPlacemark(coordinate:) and MKMapItem(placemark:) are deprecated.
        // Use MKMapItem(location:address:) instead.
        let location  = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        let item      = MKMapItem(location: location, address: nil)
        item.name     = name
        item.openInMaps(launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault
        ])
    }
}
