import SwiftUI

// 主题：与安卓 ui/theme/Theme.kt 完全同源——四套配色（clear/cloud/rain/night）取自 preview/style.css。
// 视觉语言：气象观测台，不套用任何现成设计系统的默认色板。

struct Palette {
    let brand: Color
    let brandSoft: Color
    let ink: Color
    let ink2: Color
    let ink3: Color
    let line: Color
    let lineStrong: Color
    let page: Color
    let card: Color
    let card2: Color
    let hot: Color
    let cold: Color
    let rain: Color
    let good: Color
    let isDark: Bool
    let mode: String
    /// 等压线底纹透明度：晴 .10 / 阴 .10 / 雨 .05 / 夜 .045
    let iso: Double
}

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

extension Palette {

    static func palette(mode: String) -> Palette {
        switch mode {
        case "night": return night
        case "rain": return rain
        case "cloud": return cloud
        default: return clear
        }
    }

    static let clear = Palette(
        brand: Color(hex: 0x0E7C86), brandSoft: Color(argb: 0x1A0E7C86),
        ink: Color(hex: 0x0F2027), ink2: Color(hex: 0x46606B), ink3: Color(hex: 0x7E949D),
        line: Color(argb: 0x1A0F2027), lineStrong: Color(argb: 0x290F2027),
        page: Color(hex: 0xE7EEF1), card: Color(hex: 0xFFFFFF), card2: Color(hex: 0xF4F8F9),
        hot: Color(hex: 0xE9983C), cold: Color(hex: 0x4E86BC), rain: Color(hex: 0x3E7BB8),
        good: Color(hex: 0x3FA96B), isDark: false, mode: "clear", iso: 0.10)

    static let cloud = Palette(
        brand: Color(hex: 0x0E7C86), brandSoft: Color(argb: 0x1A0E7C86),
        ink: Color(hex: 0x0F2027), ink2: Color(hex: 0x46606B), ink3: Color(hex: 0x7E949D),
        line: Color(argb: 0x1A0F2027), lineStrong: Color(argb: 0x290F2027),
        page: Color(hex: 0xE7EEF1), card: Color(hex: 0xFFFFFF), card2: Color(hex: 0xF4F8F9),
        hot: Color(hex: 0xE9983C), cold: Color(hex: 0x4E86BC), rain: Color(hex: 0x3E7BB8),
        good: Color(hex: 0x3FA96B), isDark: false, mode: "cloud", iso: 0.10)

    static let rain = Palette(
        brand: Color(hex: 0x6FC7CE), brandSoft: Color(argb: 0x246FC7CE),
        ink: Color(hex: 0xF2F7F9), ink2: Color(hex: 0xC2D4DC), ink3: Color(hex: 0x8CA5B0),
        line: Color(argb: 0x1FF2F7F9), lineStrong: Color(argb: 0x33F2F7F9),
        page: Color(hex: 0x16272F), card: Color(hex: 0x1D333D), card2: Color(hex: 0x172B34),
        hot: Color(hex: 0xF0A955), cold: Color(hex: 0x7FB0DC), rain: Color(hex: 0x7FB0DC),
        good: Color(hex: 0x57C084), isDark: true, mode: "rain", iso: 0.05)

    static let night = Palette(
        brand: Color(hex: 0x58C6D0), brandSoft: Color(argb: 0x2458C6D0),
        ink: Color(hex: 0xE9F2F5), ink2: Color(hex: 0xA7BDC7), ink3: Color(hex: 0x7A929D),
        line: Color(argb: 0x1CE9F2F5), lineStrong: Color(argb: 0x2EE9F2F5),
        page: Color(hex: 0x0A1620), card: Color(hex: 0x142530), card2: Color(hex: 0x0F1D26),
        hot: Color(hex: 0xF0A955), cold: Color(hex: 0x7FB0DC), rain: Color(hex: 0x7FB0DC),
        good: Color(hex: 0x57C084), isDark: true, mode: "night", iso: 0.045)
}

/// 预警级别配色：浅色取深调（保证对比度），深色取亮调
struct LevelPalette {
    let fg: Color
    let bg: Color
    let tint: Color
}

func levelPalette(_ level: String, _ dark: Bool) -> LevelPalette {
    switch level.lowercased() {
    case "red":
        return dark
            ? LevelPalette(fg: Color(hex: 0xF08A8A), bg: Color(argb: 0x29F08A8A), tint: Color(argb: 0x42B05E5E))
            : LevelPalette(fg: Color(hex: 0xC03A3A), bg: Color(argb: 0x1AC03A3A), tint: Color(argb: 0x6BEBA0A0))
    case "orange":
        return dark
            ? LevelPalette(fg: Color(hex: 0xF5996A), bg: Color(argb: 0x29F5996A), tint: Color(argb: 0x42C07A4E))
            : LevelPalette(fg: Color(hex: 0xB94E22), bg: Color(argb: 0x1CB94E22), tint: Color(argb: 0x70F0B08A))
    case "yellow":
        return dark
            ? LevelPalette(fg: Color(hex: 0xE8C25A), bg: Color(argb: 0x29E8C25A), tint: Color(argb: 0x42B99B45))
            : LevelPalette(fg: Color(hex: 0x8A6410), bg: Color(argb: 0x1F8A6410), tint: Color(argb: 0x75E9CA79))
    default:
        return dark
            ? LevelPalette(fg: Color(hex: 0x8CC0EE), bg: Color(argb: 0x298CC0EE), tint: Color(argb: 0x426E9BC8))
            : LevelPalette(fg: Color(hex: 0x2F6DA8), bg: Color(argb: 0x1A2F6DA8), tint: Color(argb: 0x75A9C7E2))
    }
}

/// 温度配色：高温偏暖、低温偏冷，0° 附近用中性墨色
func tempColor(_ temp: Double, _ c: Palette) -> Color {
    if temp >= 28 { return c.hot }
    if temp <= -8 { return c.cold }
    return c.ink
}

func aqiColor(_ index: Int, _ good: Color, _ warn: Color, _ bad: Color, _ worse: Color) -> Color {
    if index <= 50 { return good }
    if index <= 100 { return warn }
    if index <= 150 { return bad }
    return worse
}

// ---------------- 环境注入（对齐安卓 wc()） ----------------

private struct PaletteKey: EnvironmentKey {
    static let defaultValue: Palette = .clear
}

extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

/// 根容器：按模式取色板并注入环境，同时把系统深浅色钉到与色板一致
struct ThemeRoot<Content: View>: View {
    let mode: String
    @ViewBuilder var content: (Palette) -> Content

    var body: some View {
        let p = Palette.palette(mode: mode)
        content(p)
            .environment(\.palette, p)
            .preferredColorScheme(p.isDark ? .dark : .light)
    }
}
