import SwiftUI

extension Color {
    /// 0xAARRGGBB
    init(argb: UInt32) {
        self.init(.sRGB,
                  red: Double((argb >> 16) & 0xFF) / 255.0,
                  green: Double((argb >> 8) & 0xFF) / 255.0,
                  blue: Double(argb & 0xFF) / 255.0,
                  opacity: Double((argb >> 24) & 0xFF) / 255.0)
    }

    init(hex: UInt32) {
        self.init(argb: 0xFF000000 | hex)
    }
}
