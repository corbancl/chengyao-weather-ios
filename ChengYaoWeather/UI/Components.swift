import SwiftUI

// 通用组件：与安卓 Common.kt / Settings.kt / Detail.kt / App.kt 的组件同构。
// 字号/间距逐项对照 Compose 的 sp/dp 值。

// MARK: - 卡片

/// 与预览 .card 同构：16 圆角、1pt 描边、极轻投影
struct CardBox<Content: View>: View {
    @Environment(\.palette) private var c
    var padding: CGFloat = 16
    var bottomPad: CGFloat?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, padding)
        .padding(.horizontal, padding)
        .padding(.bottom, bottomPad ?? padding)
        .background(RoundedRectangle(cornerRadius: 16).fill(c.card))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(c.line, lineWidth: 1))
        .shadow(color: Color(argb: 0x140F2027), radius: 8, x: 0, y: 4)
    }
}

/// 卡片头：左标题 + 右副标题/入口，底部 12dp
struct CardHead<Right: View, Left: View>: View {
    var right: Right?
    var bottom: CGFloat = 12
    @ViewBuilder var left: Left

    init(bottom: CGFloat = 12,
         @ViewBuilder left: () -> Left,
         @ViewBuilder right: () -> Right = { EmptyView() }) {
        self.bottom = bottom
        self.left = left()
        self.right = right()
    }

    var body: some View {
        HStack(alignment: .center) {
            left
            Spacer(minLength: 0)
            right
        }
        .padding(.bottom, bottom)
    }
}

/// 预览 .card-t：12sp / 600 / 字距 .06em，前半加粗用墨色，后半用次级墨色
struct CardTitle: View {
    @Environment(\.palette) private var c
    let bold: String
    var rest: String = ""
    init(_ bold: String, _ rest: String = "") { self.bold = bold; self.rest = rest }
    var body: some View {
        HStack(spacing: 4) {
            Text(bold).font(.system(size: 12, weight: .semibold)).foregroundColor(c.ink)
                .kerning(0.72)
            if !rest.isEmpty {
                Text(rest).font(.system(size: 12, weight: .semibold)).foregroundColor(c.ink2)
                    .kerning(0.72)
            }
        }
    }
}

struct CardSub: View {
    @Environment(\.palette) private var c
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(.system(size: 11)).foregroundColor(c.ink3)
    }
}

struct CardMore: View {
    @Environment(\.palette) private var c
    let text: String
    let action: () -> Void
    init(_ text: String, action: @escaping () -> Void) { self.text = text; self.action = action }
    var body: some View {
        Button(action: action) {
            HStack(spacing: 2) {
                Text(text).font(.system(size: 11)).foregroundColor(c.brand)
                chevronRight(c.brand, 11)
            }
            .padding(.leading, 8)
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 分组 / 分隔

/// 城市页/设置页的分组小标签：10.5sp / 字距 .12em
struct SectionLabel: View {
    @Environment(\.palette) private var c
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(.system(size: 10.5)).foregroundColor(c.ink3)
            .kerning(1.26)
    }
}

struct Hairline: View {
    @Environment(\.palette) private var c
    var color: Color?
    var body: some View {
        Rectangle().fill(color ?? c.line).frame(height: 1)
    }
}

struct EmptyHint: View {
    @Environment(\.palette) private var c
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.system(size: 12))
            .foregroundColor(c.ink3)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28)
    }
}

struct ChipView: View {
    let text: String
    let color: Color
    let bg: Color
    var fontSize: CGFloat = 11
    var body: some View {
        Text(text)
            .font(.system(size: fontSize, weight: .medium))
            .foregroundColor(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(RoundedRectangle(cornerRadius: 6).fill(bg))
    }
}

/// 详情页骨架：预览 .page-head —— 24px/600 标题 + 11px 副标题，左右 20px
struct DetailScaffold<Content: View>: View {
    @Environment(\.palette) private var c
    @Environment(\.dismiss) private var dismiss
    let title: String
    var subtitle: String?
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    backRow
                    Text(title)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(c.ink)
                        .kerning(0.24)
                        .padding(.top, 4)
                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.system(size: 11))
                            .foregroundColor(c.ink3)
                            .padding(.top, 5)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 44) // 状态栏 + 自定义返回行（导航栏已隐藏）
                .padding(.horizontal, 20)
                .padding(.bottom, 14)

                VStack(alignment: .leading, spacing: 0) {
                    content
                    Spacer(minLength: 36)
                }
                .padding(.horizontal, 20)
            }
        }
        .background(c.page)
    }

    /// 返回行：预览 .alert-hero .back —— 14px 箭头 + 12px 文案
    private var backRow: some View {
        Button {
            dismiss()
        } label: {
            HStack(spacing: 4) {
                backGlyph(c.ink2, 14)
                Text("天气").font(.system(size: 12)).foregroundColor(c.ink2)
            }
            .padding(.vertical, 4)
            .padding(.trailing, 6)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 设置页组件

struct SettingsGroup<Content: View>: View {
    @Environment(\.palette) private var c
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: 0) { content }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(c.card)
                    .shadow(color: Color(argb: 0x140F2027), radius: 8, x: 0, y: 4)
            )
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(c.line, lineWidth: 1).padding(.horizontal, 20))
    }
}

struct SettingRow<Trailing: View>: View {
    @Environment(\.palette) private var c
    let glyph: AnyView
    let title: String
    let sub: String
    var onClick: (() -> Void)? = nil
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 7)
                .fill(c.brandSoft)
                .frame(width: 26, height: 26)
                .overlay(glyph)
            Spacer(minLength: 12)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13, weight: .medium)).foregroundColor(c.ink)
                Text(sub)
                    .font(.system(size: 10.5))
                    .foregroundColor(c.ink3)
                    .lineSpacing(2)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 8)
            trailing
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 13)
        .contentShape(Rectangle())
        .onTapGesture { onClick?() }
    }
}

/// 预览 .switch：40×23 轨道 + 19pt 白色滑块
struct MiniSwitch: View {
    @Environment(\.palette) private var c
    let checked: Bool
    let onChange: (Bool) -> Void

    var body: some View {
        ZStack(alignment: .leading) {
            Capsule()
                .fill(checked ? c.brand : c.lineStrong)
                .frame(width: 40, height: 23)
            Circle()
                .fill(Color.white)
                .frame(width: 19, height: 19)
                .shadow(color: .black.opacity(0.2), radius: 2, x: 0, y: 1)
                .offset(x: checked ? 17 : 0, y: 2)
        }
        .frame(width: 40, height: 23)
        .contentShape(Rectangle())
        .onTapGesture { onChange(!checked) }
    }
}

/// 8dp 槽 + 6dp 块的分段选择
struct Segmented: View {
    @Environment(\.palette) private var c
    let options: [(String, String)]
    let value: String
    let onPick: (String) -> Void

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.1) { label, key in
                let on = key == value
                Text(label)
                    .font(.system(size: 11, weight: on ? .medium : .regular))
                    .foregroundColor(on ? c.ink : c.ink3)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 6).fill(on ? c.card : .clear))
                    .contentShape(Rectangle())
                    .onTapGesture { onPick(key) }
            }
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 8).fill(c.card2))
    }
}

// MARK: - 底栏（与预览 .tabbar 同构：68pt、卡片底 93%、顶部 1pt 分隔线）

enum MainTab: Int {
    case weather, cities, settings
}

struct TabBarView: View {
    @Environment(\.palette) private var c
    let selection: MainTab
    let onSelect: (MainTab) -> Void

    var body: some View {
        VStack(spacing: 0) {
            Hairline()
            HStack {
                tabItem("天气", .weather, tabCloudGlyph(c.isActive(selection, .weather), 19))
                tabItem("城市", .cities, listGlyph(c.isActive(selection, .cities), 19))
                tabItem("设置", .settings, gearGlyph(c.isActive(selection, .settings), 19))
            }
            .frame(height: 68)
            .background(c.card.opacity(0.93))
            .padding(.top, 0)
        }
        .background(c.card.opacity(0.93).ignoresSafeArea(edges: .bottom))
    }

    private func tabItem(_ label: String, _ tab: MainTab, _ icon: some View) -> some View {
        let active = selection == tab
        let color = active ? c.brand : c.ink3
        return Button {
            onSelect(tab)
        } label: {
            VStack(spacing: 3) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(active ? c.brandSoft : .clear)
                        .frame(width: 40, height: 24)
                    icon
                }
                Text(label)
                    .font(.system(size: 10, weight: active ? .medium : .regular))
                    .foregroundColor(color)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 2)
        }
        .buttonStyle(.plain)
    }
}

private extension Palette {
    func isActive(_ a: MainTab, _ b: MainTab) -> Color { a == b ? brand : ink3 }
}
