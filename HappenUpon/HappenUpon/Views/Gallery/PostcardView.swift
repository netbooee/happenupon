import SwiftUI

// MARK: - Style

enum PostcardStyle: String, CaseIterable {
    case bottomLeft  = "Bottom left"
    case bottomRight = "Bottom right"
    case topLeft     = "Top left"
}

// MARK: - Renderable card
//
// Works at any size — used both for the live in-app preview
// and as the ImageRenderer source for the final shared image.

struct PostcardCardView: View {
    let image:      UIImage
    let tripLabel:  String   // e.g. "🗾  JAPAN SUMMER ADVENTURE"
    let noteText:   String
    let style:      PostcardStyle
    /// 1.0 for the live preview; set to (renderWidth / previewWidth) when
    /// rendering for export so fonts and padding scale proportionally.
    var scale:        CGFloat = 1.0
    /// When false the HappenUpon badge is hidden (Pro-only feature).
    var showBranding: Bool    = true

    var body: some View {
        // The image IS the card — scaledToFit shows the full photo at its
        // natural aspect ratio. Everything else overlays directly on top.
        Image(uiImage: image)
            .resizable()
            .scaledToFit()
            // ── Gradient scrim ────────────────────────────────
            .overlay {
                LinearGradient(
                    stops: style == .topLeft ? [
                        .init(color: .black.opacity(0.75), location: 0.00),
                        .init(color: .clear,               location: 0.70)
                    ] : [
                        .init(color: .clear,               location: 0.30),
                        .init(color: .black.opacity(0.75), location: 1.00)
                    ],
                    startPoint: .top,
                    endPoint:   .bottom
                )
            }
            // ── Text block ────────────────────────────────────
            .overlay(alignment: textAlignment) {
                textBlock.padding(20 * scale)
            }
            // ── HappenUpon branding (top-right, hidden for Pro users who opt out) ────
            .overlay(alignment: .topTrailing) {
                if showBranding {
                    Text("HappenUpon")
                        .font(.system(size: 10 * scale, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9 * scale)
                        .padding(.vertical,   5 * scale)
                        .background(Color.black.opacity(0.35), in: Capsule())
                        .padding(14 * scale)
                }
            }
    }

    private var textAlignment: Alignment {
        switch style {
        case .bottomLeft:  .bottomLeading
        case .bottomRight: .bottomTrailing
        case .topLeft:     .topLeading
        }
    }

    private var stackAlignment: HorizontalAlignment {
        style == .bottomRight ? .trailing : .leading
    }

    private var multilineAlignment: TextAlignment {
        style == .bottomRight ? .trailing : .leading
    }

    private var textBlock: some View {
        VStack(alignment: stackAlignment, spacing: 5 * scale) {
            if !tripLabel.isEmpty {
                Text(tripLabel)
                    .font(.system(size: 11 * scale, weight: .bold))
                    .tracking(0.9)
                    .foregroundStyle(.white.opacity(0.72))
                    .multilineTextAlignment(multilineAlignment)
            }
            Text(noteText)
                .font(.system(size: 16 * scale, weight: .medium))
                .foregroundStyle(.white)
                .lineSpacing(3 * scale)
                .lineLimit(5)
                .multilineTextAlignment(multilineAlignment)
                .shadow(color: .black.opacity(0.45), radius: 3 * scale, y: 1 * scale)
        }
    }
}

// MARK: - Composer sheet

struct PostcardComposerView: View {
    @Environment(\.theme)      private var theme
    @Environment(\.dismiss)    private var dismiss
    @EnvironmentObject private var store: StoreService

    let item: ItineraryItem

    @State private var style:            PostcardStyle = .bottomLeft
    @State private var hideBranding:     Bool   = false   // Pro-only toggle
    @State private var cardImage:        UIImage?
    @State private var renderedImage:    UIImage?
    @State private var postcardText:     String = ""   // editable postcard message
    /// Captured from the live preview card so sharePostcard() doesn't need UIScreen.main.
    @State private var previewCardWidth: CGFloat = 340

    private let maxChars = 200

    // ── Derived text ──────────────────────────────────────────

    private var tripLabel: String {
        guard let trip = item.day?.trip else { return "" }
        return "\(trip.emoji)  \(trip.name)".uppercased()
    }

    /// Default text seeded into the postcard editor on first open.
    private var seedText: String {
        if let content = item.details["content"], !content.isEmpty { return content }
        return item.title
    }

    // ── Body ─────────────────────────────────────────────────

    var body: some View {
        NavigationStack {
            ZStack {
                theme.bg.ignoresSafeArea()

                // Scrollable content + pinned share button
                VStack(spacing: 0) {

                    ScrollView {
                        VStack(spacing: 20) {

                            // Live preview — card sizes itself to the
                            // photo's natural aspect ratio, full photo visible.
                            if let img = cardImage {
                                PostcardCardView(
                                    image:        img,
                                    tripLabel:    tripLabel,
                                    noteText:     postcardText,
                                    style:        style,
                                    showBranding: !hideBranding
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 20))
                                .shadow(color: .black.opacity(0.18), radius: 20, y: 10)
                                .padding(.horizontal, 24)
                                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: {
                                    previewCardWidth = $0
                                }
                            } else {
                                RoundedRectangle(cornerRadius: 20)
                                    .fill(theme.surfaceAlt)
                                    .aspectRatio(4/3, contentMode: .fit)
                                    .overlay(ProgressView())
                                    .padding(.horizontal, 24)
                            }

                            // Style picker
                            HStack(spacing: 10) {
                                ForEach(PostcardStyle.allCases, id: \.self) { s in
                                    Button { withAnimation(.spring(duration: 0.2)) { style = s } } label: {
                                        Text(s.rawValue)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(style == s ? .white : theme.ink2)
                                            .padding(.horizontal, 18)
                                            .padding(.vertical, 9)
                                            .background(
                                                style == s ? theme.accent : theme.surface,
                                                in: Capsule()
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            // Branding toggle — removal is a Pro feature
                            HStack(spacing: 10) {
                                Image(systemName: store.isPro ? "checkmark.seal.fill" : "lock.fill")
                                    .font(.system(size: 13))
                                    .foregroundStyle(store.isPro ? theme.accent : theme.ink3)
                                Text("Remove HappenUpon badge")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(store.isPro ? theme.ink : theme.ink3)
                                Spacer()
                                if store.isPro {
                                    Toggle("", isOn: $hideBranding)
                                        .tint(theme.accent)
                                        .labelsHidden()
                                } else {
                                    Text("PRO")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 3)
                                        .background(theme.accent.opacity(0.75), in: Capsule())
                                }
                            }
                            .padding(.horizontal, 24)

                            // Postcard message editor
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text("Postcard message")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(theme.ink3)
                                    Spacer()
                                    Text("\(postcardText.count)/\(maxChars)")
                                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                                        .foregroundStyle(postcardText.count > maxChars ? .red : theme.ink3)
                                }
                                Text("Feel free to edit or replace this text — your original note stays untouched.")
                                    .font(.system(size: 11))
                                    .foregroundStyle(theme.ink3)
                                    .fixedSize(horizontal: false, vertical: true)

                                TextEditor(text: $postcardText)
                                    .font(.system(size: 14))
                                    .foregroundStyle(theme.ink)
                                    .scrollContentBackground(.hidden)
                                    .frame(minHeight: 90, maxHeight: 130)
                                    .padding(10)
                                    .background(theme.surface, in: RoundedRectangle(cornerRadius: 12))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .strokeBorder(theme.divider, lineWidth: 0.5)
                                    )
                                    .onChange(of: postcardText) { _, new in
                                        if new.count > maxChars {
                                            postcardText = String(new.prefix(maxChars))
                                        }
                                    }
                            }
                            .padding(.horizontal, 24)
                            .padding(.bottom, 8)
                        }
                        .padding(.top, 20)
                    }

                    // Share button — compact, pinned to bottom
                    Divider()
                    HStack {
                        Spacer()
                        Button { sharePostcard() } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "square.and.arrow.up")
                                    .font(.system(size: 13, weight: .semibold))
                                Text("Share Postcard")
                                    .font(.system(size: 14, weight: .semibold))
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 9)
                            .background(
                                cardImage == nil ? theme.accent.opacity(0.45) : theme.accent,
                                in: Capsule()
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(cardImage == nil)
                        Spacer()
                    }
                    .padding(.vertical, 10)
                    .background(theme.bg)
                }
            }
            .navigationTitle("Send Postcard")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(theme.ink2)
                }
            }
            // Seed the editable text from the note (once)
            .onAppear {
                if postcardText.isEmpty { postcardText = seedText }
            }
            // Load photo asynchronously — normalize orientation so size
            // always reflects display dimensions regardless of EXIF rotation.
            .task(id: item.id) {
                guard let filename = item.details["photoFilename"], !filename.isEmpty else { return }
                let data = await Task.detached(priority: .userInitiated) {
                    PhotoStore.loadData(filename)
                }.value
                if let d = data {
                    cardImage = UIImage(data: d)
                }
            }
            // Share sheet is presented imperatively in sharePostcard() to avoid
            // SwiftUI's sheet-within-sheet presentation issues on iOS 17+.
        }
    }

    // ── Render + share ────────────────────────────────────────

    @MainActor
    private func sharePostcard() {
        guard let img = cardImage else { return }

        // `UIImage.size` reflects the raw pixel buffer; EXIF-rotated images
        // (orientation .left/.right) have width/height swapped vs. display.
        // Use the display-correct dimensions for the render frame.
        let isRotated = [UIImage.Orientation.left, .right,
                         .leftMirrored, .rightMirrored].contains(img.imageOrientation)
        let displayW  = isRotated ? img.size.height : img.size.width
        let displayH  = isRotated ? img.size.width  : img.size.height

        let renderWidth: CGFloat  = 1080
        let renderHeight: CGFloat = renderWidth * (displayH / displayW)

        // Scale fonts/padding proportionally so the rendered export matches
        // the live preview. previewCardWidth is captured from the live card
        // via onGeometryChange — no UIScreen.main needed.
        let fontScale = previewCardWidth > 0 ? renderWidth / previewCardWidth : 3.0

        // ImageRenderer doesn't honour EXIF orientation — bake the rotation
        // into pixels so the output image always appears correctly oriented.
        let renderImg = img.normalizedOrientation

        let card = PostcardCardView(
            image:        renderImg,
            tripLabel:    tripLabel,
            noteText:     postcardText,
            style:        style,
            scale:        fontScale,
            showBranding: !hideBranding
        )
        .frame(width: renderWidth, height: renderHeight)

        let renderer = ImageRenderer(content: card)
        renderer.scale = 2.0          // 2160 × 1620 output — sharp on all displays

        guard let output = renderer.uiImage else { return }
        renderedImage = output

        // Present the share sheet via UIKit. SwiftUI's .sheet doesn't reliably
        // present from within another sheet on iOS 17+ — using UIKit directly
        // bypasses that constraint entirely.
        let activityVC = UIActivityViewController(
            activityItems: [output, "Enjoy this postcard from the HappenUpon app! 🌍"],
            applicationActivities: nil
        )

        guard let scene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive }),
              let rootVC = scene.keyWindow?.rootViewController
        else { return }

        // Walk to the top-most presented controller so we present from the
        // foreground sheet, not the root.
        var topVC: UIViewController = rootVC
        while let presented = topVC.presentedViewController {
            topVC = presented
        }

        // iPad needs a popover anchor for activity sheets.
        if let popover = activityVC.popoverPresentationController {
            popover.sourceView = topVC.view
            popover.sourceRect = CGRect(x: topVC.view.bounds.midX,
                                         y: topVC.view.bounds.midY,
                                         width: 0, height: 0)
            popover.permittedArrowDirections = []
        }

        topVC.present(activityVC, animated: true)
    }
}

// MARK: - UIActivityViewController wrapper

// MARK: - UIActivityViewController wrapper

struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
