import UIKit

struct HeroPhotoService {
    /// Saves a UIImage as JPEG to the app's Documents/TripHeroes/ folder.
    /// Returns just the filename (e.g. "UUID.jpg") — NOT an absolute path.
    /// Storing only the filename keeps links stable across app re-installs
    /// and sandbox container path changes.
    /// Maximum pixel dimension (longest edge) stored for any hero image.
    /// Keeps file sizes reasonable and prevents oversized images from
    /// inflating SwiftUI layout — a 6000px photo from the photo library
    /// would otherwise report its scaled width back to the parent ZStack.
    private static let maxHeroDimension: CGFloat = 1200

    static func save(_ image: UIImage, for tripID: UUID) -> String? {
        let dir = heroesDirectory()
        let filename = "\(tripID.uuidString).jpg"
        let fileURL = dir.appendingPathComponent(filename)
        let resized = image.heroSized(maxDimension: maxHeroDimension)
        guard let data = resized.jpegData(compressionQuality: 0.80) else { return nil }
        do {
            try data.write(to: fileURL, options: .atomic)
            return filename          // ← filename only, path reconstructed at load time
        } catch {
            print("HeroPhotoService: save failed — \(error)")
            return nil
        }
    }

    /// Loads a hero photo by the stored value (filename or legacy absolute URL string).
    /// Must be called on the main actor (UIImage is @MainActor in iOS 26).
    static func load(_ stored: String) -> UIImage? {
        guard let data = loadData(stored) else { return nil }
        return UIImage(data: data)
    }

    /// Loads raw JPEG data — safe to call from any actor / Task.detached.
    /// Handles both new (filename-only) and legacy (absolute file:// URL) storage formats.
    /// After awaiting this, create UIImage on the main actor: `UIImage(data: data)`.
    nonisolated static func loadData(_ stored: String) -> Data? {
        guard !stored.isEmpty else { return nil }

        // Primary: treat stored value as a bare filename inside TripHeroes/
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let heroesDir = docs.appendingPathComponent("TripHeroes", isDirectory: true)
        let candidate = heroesDir.appendingPathComponent(
            (stored as NSString).lastPathComponent
        )
        if let data = try? Data(contentsOf: candidate) { return data }

        // Fallback: legacy data that stored the full file:// URL string
        if let url = URL(string: stored), url.isFileURL {
            return try? Data(contentsOf: url)
        }
        return nil
    }

    /// Deletes the hero photo for a trip (call when deleting the trip).
    nonisolated static func delete(for tripID: UUID) {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let fileURL = docs
            .appendingPathComponent("TripHeroes", isDirectory: true)
            .appendingPathComponent("\(tripID.uuidString).jpg")
        try? FileManager.default.removeItem(at: fileURL)
    }

    private static func heroesDirectory() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("TripHeroes", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }
}
