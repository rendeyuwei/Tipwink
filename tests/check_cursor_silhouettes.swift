// swiftc Sources/CursorTheme.swift tests/check_cursor_silhouettes.swift -o /tmp/check-cursor-silhouettes && /tmp/check-cursor-silhouettes
import AppKit

@main
enum CheckCursorSilhouettes {
    // Count pixels with at least half coverage so antialiasing has a consistent threshold.
    static func visibleBounds(_ bitmap: CGImage) -> CGRect {
        precondition(bitmap.bitsPerPixel == 32 && bitmap.alphaInfo == .premultipliedLast)
        let data = bitmap.dataProvider!.data!
        defer { withExtendedLifetime(data) {} }
        let bytes = CFDataGetBytePtr(data)!
        var minX = bitmap.width, minY = bitmap.height, maxX = -1, maxY = -1
        for y in 0..<bitmap.height {
            for x in 0..<bitmap.width where bytes[y * bitmap.bytesPerRow + x * 4 + 3] >= 128 {
                minX = min(minX, x)
                minY = min(minY, y)
                maxX = max(maxX, x)
                maxY = max(maxY, y)
            }
        }
        precondition(maxX >= minX && maxY >= minY, "Empty artwork")
        return CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
    }

    static func main() {
        let density = 8
        for theme in CursorTheme.allCases {
            let styles: [PaperCatStyle] = theme == .paperCat ? PaperCatStyle.allCases : [.classic]
            let breeds: [PaperCatBreed] = theme == .paperCat ? PaperCatBreed.allCases : [.orangeTabby]
            for style in styles {
                for breed in breeds {
                    for percent in stride(from: 50, through: 150, by: 5) {
                        let scale = Double(percent) / 100
                        let settings = ThemeSettings(theme: theme, scale: scale, paperCatStyle: style, paperCatBreed: breed)
                        for role in CursorRole.allCases {
                            let image = CursorArtwork.bitmap(settings, role: role, pixelsPerPoint: density)!
                            let bounds = visibleBounds(image)
                            let description = "\(theme)/\(style)/\(breed)/\(role) at \(percent)%: \(bounds)"
                            let expectedPixels = 28 * scale * Double(density)
                            precondition(abs(max(bounds.width, bounds.height) - expectedPixels) <= 2, description)
                            precondition(bounds.minX > 0 && bounds.minY > 0 &&
                                         bounds.maxX < CGFloat(image.width) && bounds.maxY < CGFloat(image.height), description)
                            if theme == .paperCat {
                                let blink = CursorArtwork.bitmap(settings, role: role, expression: .blink, pixelsPerPoint: density)!
                                precondition(visibleBounds(blink) == bounds, description)
                            }
                        }
                    }
                }
            }
        }
        print("All cursor silhouettes fit the same visible size at every slider step.")
    }
}
