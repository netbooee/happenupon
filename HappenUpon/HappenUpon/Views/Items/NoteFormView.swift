import SwiftUI
import SwiftData
import PhotosUI
import UIKit

// MARK: - Rich Text Controller

/// Holds a weak reference to the underlying UITextView and exposes
/// formatting actions that can be triggered from the SwiftUI toolbar.
@Observable
final class RichTextController {
    weak var textView: UITextView?
    var wordCount: Int = 0

    // MARK: Public actions

    func toggleBold()          { toggleTrait(.traitBold) }
    func toggleItalic()        { toggleTrait(.traitItalic) }
    func toggleUnderline()     { toggleStyle(key: .underlineStyle) }
    func toggleStrikethrough() { toggleStyle(key: .strikethroughStyle) }

    func toggleBullet() {
        guard let tv = textView else { return }
        let nsText = tv.attributedText.string as NSString
        let sel    = tv.selectedRange
        let paraRange = nsText.paragraphRange(for: sel)
        let mutable   = NSMutableAttributedString(attributedString: tv.attributedText)

        // Detect whether every paragraph in the selection is already bulleted
        var allBulleted = true
        nsText.enumerateSubstrings(in: paraRange, options: .byParagraphs) { sub, _, _, _ in
            if !(sub ?? "").hasPrefix("• ") { allBulleted = false }
        }

        var delta = 0
        if allBulleted {
            // Remove "• " from the start of each paragraph
            nsText.enumerateSubstrings(in: paraRange, options: .byParagraphs) { _, subRange, _, _ in
                let start = subRange.location - delta
                let chars  = (mutable.string as NSString).substring(with: NSRange(location: start, length: min(2, mutable.length - start)))
                if chars == "• " {
                    mutable.deleteCharacters(in: NSRange(location: start, length: 2))
                    delta += 2
                }
            }
            // Reset paragraph indent
            let adjustedLen = max(0, paraRange.length - delta)
            if adjustedLen > 0 {
                mutable.addAttribute(.paragraphStyle,
                    value: NSMutableParagraphStyle(),
                    range: NSRange(location: paraRange.location,
                                   length: min(adjustedLen, mutable.length - paraRange.location)))
            }
        } else {
            // Add "• " to the start of each paragraph
            let baseFont = tv.font ?? UIFont.systemFont(ofSize: 15)
            nsText.enumerateSubstrings(in: paraRange, options: .byParagraphs) { _, subRange, _, _ in
                let insertPos = subRange.location + delta
                let bullet = NSAttributedString(string: "• ", attributes: [.font: baseFont])
                mutable.insert(bullet, at: insertPos)
                delta += 2
            }
            // Indent continuation lines of each bullet
            let paraStyle = NSMutableParagraphStyle()
            paraStyle.headIndent          = 16
            paraStyle.firstLineHeadIndent = 0
            let newLen = paraRange.length + delta
            let styleRange = NSRange(location: paraRange.location,
                                     length: min(newLen, mutable.length - paraRange.location))
            if styleRange.length > 0 {
                mutable.addAttribute(.paragraphStyle, value: paraStyle, range: styleRange)
            }
        }

        tv.attributedText = mutable
        tv.selectedRange  = NSRange(location: min(sel.location, mutable.length), length: 0)
        tv.delegate?.textViewDidChange?(tv)
    }

    // MARK: Word count

    func updateWordCount(_ tv: UITextView) {
        let words = tv.attributedText.string
            .split { $0.isWhitespace || $0.isNewline }
            .filter { !$0.isEmpty }
        DispatchQueue.main.async { self.wordCount = words.count }
    }

    // MARK: Private helpers

    private func toggleTrait(_ trait: UIFontDescriptor.SymbolicTraits) {
        guard let tv = textView else { return }
        let range = tv.selectedRange

        if range.length == 0 {
            // No selection — toggle typingAttributes for the next character typed
            var attrs = tv.typingAttributes
            let font  = (attrs[.font] as? UIFont) ?? UIFont.systemFont(ofSize: 15)
            attrs[.font] = font.hasTrait(trait) ? font.removingTrait(trait) : font.addingTrait(trait)
            tv.typingAttributes = attrs
            return
        }

        let mutable = NSMutableAttributedString(attributedString: tv.attributedText)

        // Check whether ALL characters in range already carry the trait
        var allHave = true
        mutable.enumerateAttribute(.font, in: range, options: []) { val, _, _ in
            let f = (val as? UIFont) ?? UIFont.systemFont(ofSize: 15)
            if !f.hasTrait(trait) { allHave = false }
        }

        mutable.enumerateAttribute(.font, in: range, options: []) { val, subRange, _ in
            let f    = (val as? UIFont) ?? UIFont.systemFont(ofSize: 15)
            let newF = allHave ? f.removingTrait(trait) : f.addingTrait(trait)
            mutable.addAttribute(.font, value: newF, range: subRange)
        }

        tv.attributedText = mutable
        tv.selectedRange  = range
        tv.delegate?.textViewDidChange?(tv)
    }

    private func toggleStyle(key: NSAttributedString.Key) {
        guard let tv = textView else { return }
        let range = tv.selectedRange
        guard range.length > 0 else { return }

        let mutable = NSMutableAttributedString(attributedString: tv.attributedText)

        var allHave = true
        mutable.enumerateAttribute(key, in: range, options: []) { val, _, _ in
            if (val as? Int ?? 0) == 0 { allHave = false }
        }
        let newValue = allHave ? 0 : NSUnderlineStyle.single.rawValue
        mutable.addAttribute(key, value: newValue, range: range)

        tv.attributedText = mutable
        tv.selectedRange  = range
        tv.delegate?.textViewDidChange?(tv)
    }
}

// MARK: UIFont helpers

private extension UIFont {
    func hasTrait(_ trait: UIFontDescriptor.SymbolicTraits) -> Bool {
        fontDescriptor.symbolicTraits.contains(trait)
    }
    func addingTrait(_ trait: UIFontDescriptor.SymbolicTraits) -> UIFont {
        var traits = fontDescriptor.symbolicTraits
        traits.insert(trait)
        guard let d = fontDescriptor.withSymbolicTraits(traits) else { return self }
        return UIFont(descriptor: d, size: pointSize)
    }
    func removingTrait(_ trait: UIFontDescriptor.SymbolicTraits) -> UIFont {
        var traits = fontDescriptor.symbolicTraits
        traits.remove(trait)
        guard let d = fontDescriptor.withSymbolicTraits(traits) else { return self }
        return UIFont(descriptor: d, size: pointSize)
    }
}

// MARK: - Rich Text Editor (UIViewRepresentable)

struct RichTextEditor: UIViewRepresentable {
    @Binding var attributedText: NSAttributedString
    @Binding var editorHeight: CGFloat
    let controller: RichTextController
    /// Explicit pixel width passed from a GeometryReader in the parent.
    /// Drives UITextView frame directly so text wraps correctly before
    /// SwiftUI's layout pass has committed a non-zero frame.
    var containerWidth: CGFloat = 0

    private static let minHeight: CGFloat = 160
    private static let insets    = UIEdgeInsets(top: 12, left: 10, bottom: 12, right: 10)

    func makeUIView(context: Context) -> UITextView {
        let tv = UITextView()
        tv.delegate              = context.coordinator
        tv.font                  = UIFont.systemFont(ofSize: 15)
        tv.textColor             = UIColor.label
        tv.backgroundColor       = .clear
        tv.isScrollEnabled       = false
        tv.textContainerInset    = Self.insets
        tv.textContainer.lineFragmentPadding = 0
        // Allow SwiftUI to shrink the view horizontally
        tv.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        controller.textView = tv
        return tv
    }

    func updateUIView(_ uiView: UITextView, context: Context) {
        var needsLayout = false

        // Pin the frame width explicitly so the text container wraps correctly
        // even if SwiftUI hasn't committed its layout frame yet.
        if containerWidth > 0, abs(uiView.frame.size.width - containerWidth) > 1 {
            uiView.frame.size.width = containerWidth
            needsLayout = true
        }

        guard !context.coordinator.isEditing else {
            if needsLayout { refreshHeight(uiView) }
            return
        }

        if uiView.attributedText != attributedText {
            uiView.attributedText = attributedText
            needsLayout = true
        }

        if needsLayout {
            uiView.layoutIfNeeded()
            refreshHeight(uiView)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    private func refreshHeight(_ tv: UITextView) {
        // containerWidth is always provided by the GeometryReader wrapper in NoteFormView.
        // Fall back to the text view's own frame width if somehow called before layout.
        // UIScreen.main is deprecated on iOS 26 — avoid it entirely.
        let w    = containerWidth > 0 ? containerWidth : max(tv.frame.width, 320)
        let size = tv.sizeThatFits(CGSize(width: w, height: .infinity))
        let newH = max(size.height, Self.minHeight)
        if abs(newH - editorHeight) > 1 {
            DispatchQueue.main.async { editorHeight = newH }
        }
    }

    // MARK: Coordinator

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: RichTextEditor
        var isEditing = false

        init(_ p: RichTextEditor) { parent = p }

        func textViewDidBeginEditing(_ textView: UITextView) { isEditing = true }
        func textViewDidEndEditing(_ textView: UITextView)   { isEditing = false }

        func textViewDidChange(_ textView: UITextView) {
            parent.attributedText = textView.attributedText
            parent.controller.updateWordCount(textView)
            parent.refreshHeight(textView)
        }
    }
}

// MARK: - NoteFormView

struct NoteFormView: View {
    let day:    TripDay
    let onSave: () -> Void
    var editingItem: ItineraryItem? = nil

    @Environment(\.modelContext) private var modelContext
    @Environment(\.theme)        private var theme
    @EnvironmentObject           private var store: StoreService

    @State private var rtc = RichTextController()

    // Common
    @State private var title: String
    @State private var hasTime: Bool
    @State private var time: Date

    // Rich text
    @State private var attributedText: NSAttributedString
    @State private var editorHeight: CGFloat = 160

    // Photo
    @State private var photoItem: PhotosPickerItem?
    @State private var noteImage: UIImage?
    @State private var existingPhotoFilename: String?

    // Location
    @State private var locationName:    String
    @State private var locationAddress: String
    @State private var showingLocationSearch = false

    // Paywall
    @State private var showingPaywall = false
    @State private var showingDeleteConfirm = false

    // MARK: Init

    init(day: TripDay, onSave: @escaping () -> Void, editingItem: ItineraryItem? = nil) {
        self.day        = day
        self.onSave     = onSave
        self.editingItem = editingItem

        let noon = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: day.date) ?? day.date

        _title   = State(initialValue: editingItem?.title ?? "")
        _hasTime = State(initialValue: editingItem?.time != nil)
        _time    = State(initialValue: editingItem?.time ?? noon)
        _existingPhotoFilename = State(initialValue: editingItem?.details["notePhotoFilename"])
        _locationName    = State(initialValue: editingItem?.details["locationName"] ?? "")
        _locationAddress = State(initialValue: editingItem?.details["locationAddress"] ?? "")

        // attributedText is loaded in .task after layout so UITextView has
        // a real frame width and text wraps correctly from the start.
        _attributedText = State(initialValue: NSAttributedString())
    }

    // MARK: Computed

    private var isEditing: Bool { editingItem != nil }
    private var isValid:   Bool {
        !attributedText.string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        !title.trimmingCharacters(in: .whitespaces).isEmpty
    }

    // MARK: Body

    var body: some View {
        ZStack {
            theme.bg.ignoresSafeArea()

            VStack(spacing: 0) {
                headerBar

                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        titleRow
                        timeSection
                        Divider()
                        contentSection
                        formattingBar
                        Divider().padding(.top, 4)
                        attachSection
                        deleteSection
                    }
                    .padding(.bottom, 48)
                }
            }
        }
        .presentationDragIndicator(.visible)
        .sheet(isPresented: $showingLocationSearch) {
            PlaceSearchSheet(prompt: "Tag a location") { result in
                locationName    = result.name
                locationAddress = result.address
                showingLocationSearch = false
            }
        }
        .sheet(isPresented: $showingPaywall) { PaywallView() }
        .confirmationDialog("Delete this note?", isPresented: $showingDeleteConfirm,
                            titleVisibility: .visible) {
            Button("Delete Note", role: .destructive) { deleteItem() }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This cannot be undone.")
        }
        .onChange(of: photoItem) { _, newItem in
            Task {
                guard let newItem,
                      let data  = try? await newItem.loadTransferable(type: Data.self),
                      let image = UIImage(data: data) else { return }
                await MainActor.run { noteImage = image }
            }
        }
        .task {
            // Load photo
            if let fn = existingPhotoFilename, noteImage == nil {
                noteImage = PhotoStore.load(fn)
            }
            // Load rich text content. Text wrapping is now driven by containerWidth
            // from GeometryReader, so no layout-timing delay is needed here.
            guard let item = editingItem else { return }
            if let b64  = item.details["contentData"],
               let data = Data(base64Encoded: b64),
               let obj  = try? NSKeyedUnarchiver.unarchivedObject(ofClass: NSAttributedString.self,
                                                                   from: data) {
                attributedText = obj
            } else if let plain = item.details["content"], !plain.isEmpty {
                attributedText = NSAttributedString(
                    string: plain,
                    attributes: [.font: UIFont.systemFont(ofSize: 15)]
                )
            }
        }
    }

    // MARK: - Header Bar

    private var headerBar: some View {
        ZStack {
            Text(isEditing ? "Edit Note" : "Add Note")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(theme.ink)

            HStack {
                Button("Cancel") { onSave() }
                    .font(.system(size: 16))
                    .foregroundStyle(theme.accent)
                Spacer()
                Button { save() } label: {
                    Text("Save")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 7)
                        .background(theme.accent.opacity(isValid ? 1 : 0.4), in: Capsule())
                }
                .disabled(!isValid)
            }
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 14)
        .background(theme.bg)
        .overlay(alignment: .bottom) { Divider() }
    }

    // MARK: - Title Row

    private var titleRow: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(theme.surfaceAlt)
                    .frame(width: 36, height: 36)
                Image(systemName: "doc.text")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(theme.ink2)
            }
            TextField("Title (optional)", text: $title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(theme.ink)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(theme.surface)
    }

    // MARK: - Time Section

    private var timeSection: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Anchor to a time")
                    .font(.system(size: 16))
                    .foregroundStyle(theme.ink)
                Spacer()
                Toggle("", isOn: $hasTime)
                    .labelsHidden()
                    .tint(theme.accent)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(theme.surface)

            if hasTime {
                Divider().padding(.leading, 16)
                DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(theme.surface)
            }
        }
    }

    // MARK: - Content Section

    private var contentSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            // CONTENT eyebrow + word count
            HStack {
                Text("CONTENT")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(theme.ink3)
                Spacer()
                Text("\(rtc.wordCount) word\(rtc.wordCount == 1 ? "" : "s")")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(theme.accent)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)

            // GeometryReader supplies the real pixel width to RichTextEditor so
            // the UITextView can wrap text correctly before SwiftUI sets its frame.
            GeometryReader { geo in
                RichTextEditor(attributedText: $attributedText,
                               editorHeight: $editorHeight,
                               controller: rtc,
                               containerWidth: geo.size.width)
                    .frame(width: geo.size.width, height: editorHeight)
            }
            .frame(height: editorHeight)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16)
                .strokeBorder(theme.divider, lineWidth: 0.5))
            .padding(.horizontal, 16)
        }
    }

    // MARK: - Formatting Bar

    private var formattingBar: some View {
        HStack(spacing: 2) {
            // Bold
            fmtButton(symbol: "bold") { rtc.toggleBold() }
            // Italic
            fmtButton(symbol: "italic") { rtc.toggleItalic() }
            // Underline
            fmtButton(symbol: "underline") { rtc.toggleUnderline() }
            // Strikethrough
            fmtButton(symbol: "strikethrough") { rtc.toggleStrikethrough() }

            Divider()
                .frame(height: 18)
                .padding(.horizontal, 4)

            // List
            Button { rtc.toggleBullet() } label: {
                HStack(spacing: 4) {
                    Image(systemName: "list.bullet")
                        .font(.system(size: 13))
                    Text("List")
                        .font(.system(size: 13))
                }
                .foregroundStyle(theme.ink2)
                .padding(.horizontal, 8)
                .padding(.vertical, 7)
            }

            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .background(theme.surface)
        .overlay(alignment: .top)    { Divider() }
        .overlay(alignment: .bottom) { Divider() }
    }

    private func fmtButton(symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(theme.ink2)
                .frame(width: 36, height: 36)
        }
    }

    // MARK: - Attach Section

    private var attachSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("ATTACH")
                .font(.system(size: 11, weight: .bold))
                .tracking(1.2)
                .foregroundStyle(theme.ink3)
                .padding(.horizontal, 16)
                .padding(.top, 16)

            VStack(spacing: 0) {
                // Photo row
                photoRow
                Divider().padding(.leading, 52)
                // Location row
                locationRow
            }
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16)
                .strokeBorder(theme.divider, lineWidth: 0.5))
            .padding(.horizontal, 16)
        }
    }

    @ViewBuilder
    private var photoRow: some View {
        if let img = noteImage {
            // Photo selected — show thumbnail + change/remove
            HStack(spacing: 12) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 36, height: 36)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                PhotosPicker(selection: $photoItem, matching: .images) {
                    Text("Change photo")
                        .font(.system(size: 15))
                        .foregroundStyle(theme.accent)
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    noteImage = nil
                    photoItem = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(theme.ink3)
                        .font(.system(size: 18))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        } else {
            PhotosPicker(selection: $photoItem, matching: .images) {
                HStack(spacing: 12) {
                    Image(systemName: "photo")
                        .font(.system(size: 15))
                        .foregroundStyle(theme.accent)
                        .frame(width: 20)
                    Text("Add photo from gallery")
                        .font(.system(size: 15))
                        .foregroundStyle(theme.accent)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .buttonStyle(.plain)
        }
    }

    private var locationRow: some View {
        Button { showingLocationSearch = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "mappin")
                    .font(.system(size: 15))
                    .foregroundStyle(theme.accent)
                    .frame(width: 20)

                if locationName.isEmpty {
                    Text("Tag a location")
                        .font(.system(size: 15))
                        .foregroundStyle(theme.accent)
                } else {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(locationName)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(theme.ink)
                        if !locationAddress.isEmpty {
                            Text(locationAddress)
                                .font(.system(size: 13))
                                .foregroundStyle(theme.ink3)
                        }
                    }
                }
                Spacer()
                if !locationName.isEmpty {
                    Button {
                        locationName    = ""
                        locationAddress = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(theme.ink3)
                            .font(.system(size: 18))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Delete

    @ViewBuilder
    private var deleteSection: some View {
        if isEditing {
            Button { showingDeleteConfirm = true } label: {
                HStack(spacing: 8) {
                    Image(systemName: "trash")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Delete Note")
                        .font(.system(size: 15, weight: .semibold))
                }
                .foregroundStyle(.red)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(Color.red.opacity(0.15), lineWidth: 1))
            }
            .padding(.horizontal, 16)
            .padding(.top, 24)
        }
    }

    private func deleteItem() {
        guard let item = editingItem else { return }
        // Clean up any attached photo
        if let fn = item.details["notePhotoFilename"] { PhotoStore.delete(fn) }
        modelContext.delete(item)
        onSave()
    }

    // MARK: - Save

    private func save() {
        let trimmed   = title.trimmingCharacters(in: .whitespaces)
        let itemTitle = trimmed.isEmpty ? "Note" : trimmed

        let item: ItineraryItem
        if let existing = editingItem {
            item = existing
        } else {
            let newItem = ItineraryItem(type: .note, title: itemTitle, time: hasTime ? time : nil)
            newItem.day = day
            day.items = (day.items ?? []) + [newItem]
            modelContext.insert(newItem)
            item = newItem
        }

        item.title = itemTitle
        item.time  = hasTime ? time : nil

        // Persist rich text as archived data (preserves bold/italic/underline/bullets)
        if let data = try? NSKeyedArchiver.archivedData(withRootObject: attributedText,
                                                         requiringSecureCoding: false) {
            item.details["contentData"] = data.base64EncodedString()
        }
        // Plain-text copy for search & timeline display fallback
        item.details["content"] = attributedText.string

        // Photo
        if photoItem != nil, let image = noteImage {
            if let old = existingPhotoFilename { PhotoStore.delete(old) }
            if let fn  = PhotoStore.save(image) { item.details["notePhotoFilename"] = fn }
        } else if noteImage == nil, let old = existingPhotoFilename {
            PhotoStore.delete(old)
            item.details.removeValue(forKey: "notePhotoFilename")
        }

        // Location
        if locationName.isEmpty {
            item.details.removeValue(forKey: "locationName")
            item.details.removeValue(forKey: "locationAddress")
        } else {
            item.details["locationName"]    = locationName
            item.details["locationAddress"] = locationAddress
        }

        onSave()
    }
}
