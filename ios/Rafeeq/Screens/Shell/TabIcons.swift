import SwiftUI

/// The tab icons as the system bar takes them: SF Symbols as they are, the app's own icon
/// font's glyphs drawn into template images.
@MainActor
enum TabIcons {
    private struct Key: Hashable { let icon: TabIcon; let large: Bool }
    private static var cache: [Key: UIImage] = [:]

    /// [large]: the icons-only bar's, a little bigger, with no names under them.
    static func image(_ icon: TabIcon, large: Bool) -> Image {
        if case .symbol(let name) = icon { return Image(systemName: name) }
        if let image = cache[Key(icon: icon, large: large)] { return Image(uiImage: image) }
        let renderer = ImageRenderer(content: TabIconView(icon: icon, color: .black, size: large ? 29 : 25))
        renderer.scale = 3
        let image = (renderer.uiImage ?? UIImage()).withRenderingMode(.alwaysTemplate)
        cache[Key(icon: icon, large: large)] = image
        return Image(uiImage: image)
    }
}
