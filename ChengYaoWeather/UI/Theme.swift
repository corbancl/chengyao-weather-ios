import SwiftUI

// 主题令牌：M1 基础版（浅/深两套），M2 按 preview/style.css 全量对齐并加天气场景换肤

struct Palette {
    let page: Color
    let card: Color
    let card2: Color
    let ink: Color
    let ink3: Color
    let line: Color
    let lineStrong: Color
    let brand: Color
    let brandSoft: Color
}

extension Palette {
    static func palette(scheme: ColorScheme) -> Palette {
        scheme == .dark
            ? Palette(
                page: Color(hex: 0x14171C), card: Color(hex: 0x1E2229), card2: Color(hex: 0x262B33),
                ink: Color(hex: 0xE8EAED), ink3: Color(hex: 0x8A9099),
                line: Color(hex: 0x2B303A), lineStrong: Color(hex: 0x3A4150),
                brand: Color(hex: 0x3E8FB0), brandSoft: Color(hex: 0x22323C))
            : Palette(
                page: Color(hex: 0xF2F4F6), card: Color(hex: 0xFFFFFF), card2: Color(hex: 0xEEF1F4),
                ink: Color(hex: 0x1C2A33), ink3: Color(hex: 0x8A94A0),
                line: Color(hex: 0xE3E8ED), lineStrong: Color(hex: 0xD2D9E0),
                brand: Color(hex: 0x2F7FA6), brandSoft: Color(hex: 0xE3EEF4))
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0
        )
    }
}

/// 全局主题环境（对齐安卓 wc()）
private struct PaletteKey: EnvironmentKey {
    static let defaultValue: Palette = .palette(scheme: .light)
}

extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

struct ThemedContent<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    @ViewBuilder var content: (Palette) -> Content

    var body: some View {
        let p = Palette.palette(scheme: scheme)
        content(p)
            .environment(\.palette, p)
    }
}
