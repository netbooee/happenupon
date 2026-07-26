import UIKit

enum PhotoStore {

    private static var documentsURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    // MARK: - Inline path helper (nonisolated-safe, no UIKit)

    /// Returns the full file URL for a given filename — safe to call from any actor.
    nonisolated private static func fileURL(for filename: String) -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent(filename)
    }

    // MARK: - API

    /// Saves a UIImage as JPEG and returns the generated filename.
    static func save(_ image: UIImage) -> String? {
        let filename = UUID().uuidString + ".jpg"
        guard let data = image.jpegData(compressionQuality: 0.82) else { return nil }
        let url = documentsURL.appendingPathComponent(filename)
        do {
            try data.write(to: url, options: .atomic)
            return filename
        } catch {
            print("PhotoStore: failed to write \(filename): \(error)")
            return nil
        }
    }

    /// Loads a previously saved image by filename.
    /// Must be called on the main actor (UIImage is @MainActor in iOS 26).
    static func load(_ filename: String) -> UIImage? {
        guard let data = loadData(filename) else { return nil }
        return UIImage(data: data)
    }

    /// Loads raw JPEG data for a filename — safe to call from any actor / Task.detached.
    /// After awaiting this, create UIImage on the main actor: `UIImage(data: data)`.
    nonisolated static func loadData(_ filename: String) -> Data? {
        let url = fileURL(for: filename)
        return try? Data(contentsOf: url)
    }

    /// Deletes a previously saved image by filename.
    nonisolated static func delete(_ filename: String) {
        let url = fileURL(for: filename)
        try? FileManager.default.removeItem(at: url)
    }
}

// MARK: - UIImage orientation normalization

extension UIImage {
    /// Returns a copy with EXIF rotation baked into the pixels (.up orientation).
    /// iPhone landscape photos are often stored as portrait pixels + a rotation tag —
    /// this ensures size.width/height always match what is displayed on screen.
    var normalizedOrientation: UIImage {
        guard imageOrientation != .up else { return self }
        UIGraphicsBeginImageContextWithOptions(size, false, scale)
        defer { UIGraphicsEndImageContext() }
        draw(in: CGRect(origin: .zero, size: size))
        return UIGraphicsGetImageFromCurrentImageContext() ?? self
    }

    /// Returns a copy scaled down so its longest edge ≤ maxDimension.
    /// If the image is already within bounds it is returned unchanged.
    /// EXIF orientation is baked in so the output is always .up.
    func heroSized(maxDimension: CGFloat) -> UIImage {
        // Bake orientation first so width/height are display-correct.
        let src = self.normalizedOrientation
        let longest = max(src.size.width, src.size.height)
        guard longest > maxDimension else { return src }
        let scale = maxDimension / longest
        let newSize = CGSize(width: (src.size.width * scale).rounded(),
                             height: (src.size.height * scale).rounded())
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            src.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}
