import SwiftUI

/// Loads and displays an image from a file URL with fallback placeholder
struct MysteryImage: View {
    let url: URL?
    let placeholderIcon: String
    let placeholderText: String?

    init(url: URL?, placeholderIcon: String = "photo", placeholderText: String? = nil) {
        self.url = url
        self.placeholderIcon = placeholderIcon
        self.placeholderText = placeholderText
    }

    var body: some View {
        if let url = url, let nsImage = loadImage(from: url) {
            #if os(macOS)
            Image(nsImage: nsImage)
                .resizable()
                .aspectRatio(contentMode: .fit)
            #else
            Image(uiImage: nsImage)
                .resizable()
                .aspectRatio(contentMode: .fit)
            #endif
        } else {
            placeholderView
        }
    }

    private var placeholderView: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.secondaryBackground)

            VStack(spacing: 8) {
                Image(systemName: placeholderIcon)
                    .font(.system(size: 32))
                    .foregroundColor(.secondary)

                if let text = placeholderText {
                    Text(text)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 8)
                }
            }
        }
    }

    #if os(macOS)
    private func loadImage(from url: URL) -> NSImage? {
        NSImage(contentsOf: url)
    }
    #else
    private func loadImage(from url: URL) -> UIImage? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }
    #endif
}

/// Character portrait image with circular clipping
struct CharacterPortrait: View {
    let url: URL?
    let name: String
    let size: CGFloat
    let accentColor: Color

    init(url: URL?, name: String, size: CGFloat = 60, accentColor: Color = .accentColor) {
        self.url = url
        self.name = name
        self.size = size
        self.accentColor = accentColor
    }

    var body: some View {
        if let url = url, let image = loadImage(from: url) {
            #if os(macOS)
            Image(nsImage: image)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: size, height: size)
                .clipShape(Circle())
                .background(Circle().fill(Color.black.opacity(0.3)))
            #else
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: size, height: size)
                .clipShape(Circle())
                .background(Circle().fill(Color.black.opacity(0.3)))
            #endif
        } else {
            // Fallback to initial
            ZStack {
                Circle()
                    .fill(accentColor.opacity(0.2))
                    .frame(width: size, height: size)

                Text(name.prefix(1))
                    .font(.system(size: size * 0.4, weight: .semibold))
                    .foregroundColor(accentColor)
            }
        }
    }

    #if os(macOS)
    private func loadImage(from url: URL) -> NSImage? {
        NSImage(contentsOf: url)
    }
    #else
    private func loadImage(from url: URL) -> UIImage? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }
    #endif
}
