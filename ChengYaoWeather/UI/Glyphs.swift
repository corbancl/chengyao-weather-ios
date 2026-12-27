import SwiftUI

// 图标库：全部自绘（24×24 线稿坐标与安卓 Glyphs.kt / Icons.kt 同源），不用 SF Symbols。
// 首屏大号天气图（HeroGlyph）承担氛围，列表小号走线稿保证克制——与安卓两套语言一致。

// MARK: - 通用绘制助手

func strokeLine(_ ctx: inout GraphicsContext, _ from: CGPoint, _ to: CGPoint,
                        _ color: Color, _ width: CGFloat, dash: [CGFloat]? = nil) {
    var p = Path()
    p.move(to: from)
    p.addLine(to: to)
    var style = StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
    if let dash { style.dash = dash }
    ctx.stroke(p, with: .color(color), style: style)
}

func strokePath(_ ctx: inout GraphicsContext, _ p: Path, _ color: Color, _ width: CGFloat,
                        cap: CGLineCap = .round) {
    ctx.stroke(p, with: .color(color),
               style: StrokeStyle(lineWidth: width, lineCap: cap, lineJoin: .round))
}

func fillCircle(_ ctx: inout GraphicsContext, _ c: CGPoint, _ r: CGFloat, _ color: Color) {
    ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(color))
}

func strokeCircle(_ ctx: inout GraphicsContext, _ c: CGPoint, _ r: CGFloat, _ color: Color, _ width: CGFloat) {
    ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
               with: .color(color), style: StrokeStyle(lineWidth: width))
}

func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

/// 月牙：外圆 C1/r1 减去偏移圆 C2/r2 —— 两段圆弧采样拼接（避免 winding 歧义）
private func crescentPath(center c: CGPoint, r1: CGFloat, off: CGPoint, r2: CGFloat) -> Path {
    let d = sqrt(off.x * off.x + off.y * off.y)
    guard d > 0.001 else { return Path() }
    let ax = off.x / d, ay = off.y / d
    let px = -ay, py = ax
    let x = (d * d + r1 * r1 - r2 * r2) / (2 * d)
    let h2 = r1 * r1 - x * x
    guard h2 > 0.001 else { return Path() }
    let h = sqrt(h2)
    let a = atan2(ay, ax)
    let phi = atan2(h, x)          // 交点相对 C1 的半张角
    let psi = atan2(h, d - x)      // 交点相对 C2 的半张角
    let steps = 48
    var p = Path()
    var first = true
    // 外弧：C1 上从 (a+phi) 到 (a+2π−phi)，远侧经过 a+π
    for i in 0...steps {
        let t = Double(i) / Double(steps)
        let ang = a + phi + t * (2 * Double.pi - 2 * phi)
        let q = pt(c.x + CGFloat(cos(ang)) * r1, c.y + CGFloat(sin(ang)) * r1)
        if first { p.move(to: q); first = false } else { p.addLine(to: q) }
    }
    // 内弧：C2 上从 (a+π+psi) 到 (a+π−psi)，近侧经过 a
    for i in 0...steps {
        let t = Double(i) / Double(steps)
        let ang = a + Double.pi + psi + t * (2 * Double.pi - 2 * psi)
        let q = pt(c.x + off.x + CGFloat(cos(ang)) * r2, c.y + off.y + CGFloat(sin(ang)) * r2)
        p.addLine(to: q)
    }
    p.closeSubpath()
    return p
}

/// 通用小图标容器：24 单位坐标，u = size/24
private func glyphCanvas(_ size: CGFloat, draw: @escaping (inout GraphicsContext, CGFloat) -> Void) -> some View {
    Canvas { ctx, sz in
        draw(&ctx, Swift.min(sz.width, sz.height) / 24)
    }
    .frame(width: size, height: size)
}

// MARK: - 首屏小图标（与安卓 Glyphs.kt 同坐标）

func pinGlyph(_ color: Color, _ size: CGFloat = 19) -> some View {
    glyphCanvas(size) { ctx, u in
        let w: CGFloat = 1.7 * u
        strokeCircle(&ctx, pt(12 * u, 12 * u), 3.4 * u, color, w)
        strokeLine(&ctx, pt(12 * u, 2.5 * u), pt(12 * u, 5.5 * u), color, w)
        strokeLine(&ctx, pt(12 * u, 18.5 * u), pt(12 * u, 21.5 * u), color, w)
        strokeLine(&ctx, pt(2.5 * u, 12 * u), pt(5.5 * u, 12 * u), color, w)
        strokeLine(&ctx, pt(18.5 * u, 12 * u), pt(21.5 * u, 12 * u), color, w)
    }
}

func shareGlyph(_ color: Color, _ size: CGFloat = 18) -> some View {
    glyphCanvas(size) { ctx, u in
        let w: CGFloat = 1.7 * u
        strokeLine(&ctx, pt(12 * u, 15 * u), pt(12 * u, 3.5 * u), color, w)
        strokePath(&ctx, Path { p in
            p.move(to: pt(8 * u, 7 * u)); p.addLine(to: pt(12 * u, 3.5 * u)); p.addLine(to: pt(16 * u, 7 * u))
        }, color, w)
        strokePath(&ctx, Path { p in
            p.move(to: pt(5 * u, 13 * u))
            p.addLine(to: pt(5 * u, 19.5 * u))
            p.addLine(to: pt(19 * u, 19.5 * u))
            p.addLine(to: pt(19 * u, 13 * u))
        }, color, w)
    }
}

func moreGlyph(_ color: Color, _ size: CGFloat = 18) -> some View {
    glyphCanvas(size) { ctx, u in
        for x in [5.5, 12.0, 18.5] { fillCircle(&ctx, pt(CGFloat(x) * u, 12 * u), 1.6 * u, color) }
    }
}

func chevronDown(_ color: Color, _ size: CGFloat = 14) -> some View {
    glyphCanvas(size) { ctx, u in
        strokePath(&ctx, Path { p in
            p.move(to: pt(7 * u, 10 * u)); p.addLine(to: pt(12 * u, 15 * u)); p.addLine(to: pt(17 * u, 10 * u))
        }, color, 2 * u)
    }
}

func chevronRight(_ color: Color, _ size: CGFloat = 11) -> some View {
    glyphCanvas(size) { ctx, u in
        strokePath(&ctx, Path { p in
            p.move(to: pt(9 * u, 5 * u)); p.addLine(to: pt(16 * u, 12 * u)); p.addLine(to: pt(9 * u, 19 * u))
        }, color, 2.4 * u)
    }
}

func backGlyph(_ color: Color, _ size: CGFloat = 22) -> some View {
    Canvas { ctx, sz in
        let s = Swift.min(sz.width, sz.height)
        let w = s * 0.085
        strokeLine(&ctx, pt(s * 0.64, s * 0.18), pt(s * 0.30, s * 0.5), color, w)
        strokeLine(&ctx, pt(s * 0.30, s * 0.5), pt(s * 0.64, s * 0.82), color, w)
    }
    .frame(width: size, height: size)
}

/// 指标带的小图标：体感 / 湿度 / 风 / 紫外线
func metricGlyph(_ kind: String, _ color: Color, _ size: CGFloat = 11) -> some View {
    glyphCanvas(size) { ctx, u in
        let w: CGFloat = 2 * u
        switch kind {
        case "feel":
            strokeLine(&ctx, pt(12 * u, 4.5 * u), pt(12 * u, 14.5 * u), color, w)
            strokeCircle(&ctx, pt(12 * u, 17 * u), 3.6 * u, color, w)
        case "hum":
            strokePath(&ctx, Path { p in
                p.move(to: pt(12 * u, 3 * u))
                p.addCurve(to: pt(18 * u, 13.6 * u), control1: pt(14.6 * u, 7.4 * u), control2: pt(18 * u, 10.6 * u))
                p.addCurve(to: pt(12 * u, 19.6 * u), control1: pt(18 * u, 17 * u), control2: pt(15.3 * u, 19.6 * u))
                p.addCurve(to: pt(6 * u, 13.6 * u), control1: pt(8.7 * u, 19.6 * u), control2: pt(6 * u, 17 * u))
                p.addCurve(to: pt(12 * u, 3 * u), control1: pt(6 * u, 10.6 * u), control2: pt(9.4 * u, 7.4 * u))
                p.closeSubpath()
            }, color, w)
        case "wind":
            strokePath(&ctx, Path { p in
                p.move(to: pt(3 * u, 8 * u)); p.addLine(to: pt(14 * u, 8 * u))
                p.addCurve(to: pt(14.2 * u, 4 * u), control1: pt(17.4 * u, 8 * u), control2: pt(17.4 * u, 4 * u))
                p.addCurve(to: pt(12 * u, 5.6 * u), control1: pt(12.8 * u, 4 * u), control2: pt(12.2 * u, 5 * u))
            }, color, w)
            strokePath(&ctx, Path { p in
                p.move(to: pt(3 * u, 12 * u)); p.addLine(to: pt(17 * u, 12 * u))
                p.addCurve(to: pt(17 * u, 16.4 * u), control1: pt(20.4 * u, 12 * u), control2: pt(20.4 * u, 16.4 * u))
            }, color, w)
            strokeLine(&ctx, pt(3 * u, 16 * u), pt(10 * u, 16 * u), color, w)
        default:
            strokeCircle(&ctx, pt(12 * u, 12 * u), 4.2 * u, color, w)
            for i in 0..<8 {
                let a = Double(i) * .pi / 4
                strokeLine(&ctx,
                           pt(12 * u + CGFloat(cos(a)) * 6.2 * u, 12 * u + CGFloat(sin(a)) * 6.2 * u),
                           pt(12 * u + CGFloat(cos(a)) * 9.4 * u, 12 * u + CGFloat(sin(a)) * 9.4 * u),
                           color, w)
            }
        }
    }
}

/// 设置页：主题（昼夜对半）
func themeGlyph(_ color: Color, _ size: CGFloat = 16) -> some View {
    glyphCanvas(size) { ctx, u in
        let w: CGFloat = 1.7 * u
        strokeCircle(&ctx, pt(12 * u, 12 * u), 9 * u, color, w)
        var half = Path()
        half.move(to: pt(12 * u, 12 * u))
        half.addArc(center: pt(12 * u, 12 * u), radius: 9 * u,
                    startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
        half.closeSubpath()
        ctx.fill(half, with: .color(color))
    }
}

/// 设置页：数据（圆柱）
func dataGlyph(_ color: Color, _ size: CGFloat = 16) -> some View {
    glyphCanvas(size) { ctx, u in
        let w: CGFloat = 1.7 * u
        ctx.stroke(Path(ellipseIn: CGRect(x: 4 * u, y: 3.4 * u, width: 16 * u, height: 5.4 * u)),
                   with: .color(color), style: StrokeStyle(lineWidth: w))
        strokePath(&ctx, Path { p in
            p.move(to: pt(4 * u, 6.1 * u)); p.addLine(to: pt(4 * u, 17.9 * u))
            p.addCurve(to: pt(20 * u, 17.9 * u), control1: pt(4 * u, 21 * u), control2: pt(20 * u, 21 * u))
            p.addLine(to: pt(20 * u, 6.1 * u))
        }, color, w)
        strokePath(&ctx, Path { p in
            p.move(to: pt(4 * u, 12 * u))
            p.addCurve(to: pt(20 * u, 12 * u), control1: pt(4 * u, 15 * u), control2: pt(20 * u, 15 * u))
        }, color, w)
    }
}

/// 设置页：信息
func infoGlyph(_ color: Color, _ size: CGFloat = 16) -> some View {
    glyphCanvas(size) { ctx, u in
        let w: CGFloat = 1.7 * u
        strokeCircle(&ctx, pt(12 * u, 12 * u), 8.6 * u, color, w)
        fillCircle(&ctx, pt(12 * u, 7.6 * u), 1.1 * u, color)
        strokeLine(&ctx, pt(12 * u, 11 * u), pt(12 * u, 16.6 * u), color, w)
    }
}

/// 设置页：清缓存（刷子）
func broomGlyph(_ color: Color, _ size: CGFloat = 16) -> some View {
    glyphCanvas(size) { ctx, u in
        let w: CGFloat = 1.7 * u
        strokePath(&ctx, Path { p in
            p.move(to: pt(13.4 * u, 3.4 * u)); p.addLine(to: pt(8 * u, 8.8 * u))
            p.addLine(to: pt(12.6 * u, 13.4 * u)); p.addLine(to: pt(18 * u, 8 * u)); p.closeSubpath()
        }, color, w)
        strokePath(&ctx, Path { p in
            p.move(to: pt(8.6 * u, 9.4 * u)); p.addLine(to: pt(3.6 * u, 14.4 * u))
            p.addLine(to: pt(9.6 * u, 20.4 * u)); p.addLine(to: pt(14.6 * u, 15.4 * u))
        }, color, w)
        strokeLine(&ctx, pt(4.4 * u, 18.6 * u), pt(9.4 * u, 18.6 * u), color, w)
    }
}

/// 搜索放大镜
func searchGlyph(_ color: Color, _ size: CGFloat = 15) -> some View {
    glyphCanvas(size) { ctx, u in
        let w: CGFloat = 1.8 * u
        strokeCircle(&ctx, pt(11 * u, 11 * u), 6.4 * u, color, w)
        strokeLine(&ctx, pt(16 * u, 16 * u), pt(20.2 * u, 20.2 * u), color, w)
    }
}

/// 预警三角
func warnGlyph(_ color: Color, _ size: CGFloat = 15) -> some View {
    glyphCanvas(size) { ctx, u in
        let w: CGFloat = 1.9 * u
        strokePath(&ctx, Path { p in
            p.move(to: pt(12 * u, 3.2 * u)); p.addLine(to: pt(21.6 * u, 19.6 * u))
            p.addLine(to: pt(2.4 * u, 19.6 * u)); p.closeSubpath()
        }, color, w)
        strokeLine(&ctx, pt(12 * u, 9 * u), pt(12 * u, 14 * u), color, w)
        fillCircle(&ctx, pt(12 * u, 17 * u), 1.2 * u, color)
    }
}

/// 每日提醒（时钟）
func clockGlyph(_ color: Color, _ size: CGFloat = 15) -> some View {
    glyphCanvas(size) { ctx, u in
        let w: CGFloat = 1.7 * u
        strokeCircle(&ctx, pt(12 * u, 12 * u), 8.6 * u, color, w)
        strokeLine(&ctx, pt(12 * u, 12 * u), pt(12 * u, 7.4 * u), color, w)
        strokeLine(&ctx, pt(12 * u, 12 * u), pt(15.4 * u, 13.6 * u), color, w)
    }
}

/// Bark（铃铛）
func bellGlyph(_ color: Color, _ size: CGFloat = 16) -> some View {
    glyphCanvas(size) { ctx, u in
        let w: CGFloat = 1.7 * u
        strokePath(&ctx, Path { p in
            p.move(to: pt(6 * u, 10 * u))
            p.addCurve(to: pt(12 * u, 3.6 * u), control1: pt(6 * u, 6.4 * u), control2: pt(8.6 * u, 3.6 * u))
            p.addCurve(to: pt(18 * u, 10 * u), control1: pt(15.4 * u, 3.6 * u), control2: pt(18 * u, 6.4 * u))
            p.addCurve(to: pt(20 * u, 16.6 * u), control1: pt(18 * u, 12.4 * u), control2: pt(19.4 * u, 14.6 * u))
            p.addLine(to: pt(4 * u, 16.6 * u))
            p.addCurve(to: pt(12 * u, 10 * u), control1: pt(4.6 * u, 14.6 * u), control2: pt(6 * u, 12.4 * u))
            p.closeSubpath()
        }, color, w)
        strokeLine(&ctx, pt(10 * u, 19.4 * u), pt(14 * u, 19.4 * u), color, w)
    }
}

/// 设置页品牌块：澄曜 logo（环 + 波 + 日点）
func brandGlyph(_ color: Color, _ size: CGFloat = 22) -> some View {
    glyphCanvas(size) { ctx, u in
        let w: CGFloat = 1.5 * u
        strokeCircle(&ctx, pt(12 * u, 12 * u), 9 * u, color.opacity(0.55), w)
        strokePath(&ctx, Path { p in
            p.move(to: pt(3.4 * u, 14.2 * u))
            p.addCurve(to: pt(12 * u, 9.8 * u), control1: pt(7 * u, 12.8 * u), control2: pt(9.2 * u, 9.8 * u))
            p.addCurve(to: pt(20.6 * u, 14.2 * u), control1: pt(14.8 * u, 9.8 * u), control2: pt(17.8 * u, 12.8 * u))
        }, color.opacity(0.9), w)
        fillCircle(&ctx, pt(15.6 * u, 7.4 * u), 1.9 * u, color)
    }
}

/// 预警详情：发布机构（房屋）
func agencyGlyph(_ color: Color, _ size: CGFloat = 12) -> some View {
    glyphCanvas(size) { ctx, u in
        let w: CGFloat = 1.9 * u
        strokePath(&ctx, Path { p in
            p.move(to: pt(4 * u, 21 * u)); p.addLine(to: pt(4 * u, 9 * u)); p.addLine(to: pt(12 * u, 4 * u))
            p.addLine(to: pt(20 * u, 9 * u)); p.addLine(to: pt(20 * u, 21 * u))
        }, color, w)
        strokePath(&ctx, Path { p in
            p.move(to: pt(9 * u, 21 * u)); p.addLine(to: pt(9 * u, 15 * u))
            p.addLine(to: pt(15 * u, 15 * u)); p.addLine(to: pt(15 * u, 21 * u))
        }, color, w)
    }
}

/// 底栏天气云图标
func tabCloudGlyph(_ color: Color, _ size: CGFloat = 20) -> some View {
    glyphCanvas(size) { ctx, u in
        strokePath(&ctx, Path { p in
            p.move(to: pt(6.5 * u, 17 * u))
            p.addCurve(to: pt(6.4 * u, 12.2 * u), control1: pt(3.4 * u, 17 * u), control2: pt(3.2 * u, 12.6 * u))
            p.addCurve(to: pt(13.8 * u, 9.6 * u), control1: pt(6.6 * u, 8.4 * u), control2: pt(11.4 * u, 6.6 * u))
            p.addCurve(to: pt(18.8 * u, 13.6 * u), control1: pt(16.8 * u, 8.8 * u), control2: pt(19.6 * u, 11 * u))
            p.addCurve(to: pt(17.8 * u, 17 * u), control1: pt(21 * u, 14.4 * u), control2: pt(20.4 * u, 17 * u))
            p.closeSubpath()
        }, color, 1.7 * u)
    }
}

/// 列表图标：城市管理入口
func listGlyph(_ color: Color, _ size: CGFloat = 20) -> some View {
    Canvas { ctx, sz in
        let s = Swift.min(sz.width, sz.height)
        let w = s * 0.075
        for i in 0...2 {
            let y = s * (0.28 + Double(i) * 0.22)
            strokeLine(&ctx, pt(s * 0.30, CGFloat(y)), pt(s * 0.82, CGFloat(y)), color, w)
            fillCircle(&ctx, pt(s * 0.18, CGFloat(y)), w * 0.85, color)
        }
    }
    .frame(width: size, height: size)
}

/// 齿轮图标：设置入口
func gearGlyph(_ color: Color, _ size: CGFloat = 20) -> some View {
    Canvas { ctx, sz in
        let s = Swift.min(sz.width, sz.height)
        let c = pt(s / 2, s / 2)
        let w = s * 0.075
        for i in 0..<8 {
            let a = Double(i) * .pi / 4
            strokeLine(&ctx,
                       pt(c.x + CGFloat(cos(a)) * s * 0.26, c.y + CGFloat(sin(a)) * s * 0.26),
                       pt(c.x + CGFloat(cos(a)) * s * 0.40, c.y + CGFloat(sin(a)) * s * 0.40),
                       color, w * 1.5)
        }
        strokeCircle(&ctx, c, s * 0.26, color, w)
        strokeCircle(&ctx, c, s * 0.09, color, w)
    }
    .frame(width: size, height: size)
}

/// 生活指数图标：按 groupId 给线稿图形
func idxGlyph(_ id: Int, _ color: Color, _ size: CGFloat = 17) -> some View {
    glyphCanvas(size) { ctx, u in
        let w: CGFloat = 1.7 * u
        switch id {
        case 100: // 晨练：小人
            strokeCircle(&ctx, pt(14.5 * u, 4.8 * u), 1.9 * u, color, w)
            strokeLine(&ctx, pt(13.6 * u, 7.6 * u), pt(10.6 * u, 13 * u), color, w)
            strokeLine(&ctx, pt(13.6 * u, 7.6 * u), pt(16.4 * u, 10.4 * u), color, w)
            strokeLine(&ctx, pt(10.6 * u, 13 * u), pt(7 * u, 16.6 * u), color, w)
            strokeLine(&ctx, pt(10.6 * u, 13 * u), pt(15 * u, 16.6 * u), color, w)
            strokeLine(&ctx, pt(12.8 * u, 9.6 * u), pt(8.6 * u, 9.6 * u), color, w)
        case 101: // 穿衣：T 恤
            strokePath(&ctx, Path { p in
                p.move(to: pt(8.4 * u, 4.6 * u)); p.addLine(to: pt(12 * u, 3 * u)); p.addLine(to: pt(15.6 * u, 4.6 * u))
                p.addLine(to: pt(20 * u, 7.4 * u)); p.addLine(to: pt(18 * u, 10.8 * u)); p.addLine(to: pt(16 * u, 9.8 * u))
                p.addLine(to: pt(16 * u, 20 * u)); p.addLine(to: pt(8 * u, 20 * u)); p.addLine(to: pt(8 * u, 9.8 * u))
                p.addLine(to: pt(6 * u, 10.8 * u)); p.addLine(to: pt(4 * u, 7.4 * u)); p.closeSubpath()
            }, color, w)
        case 102: // 感冒：胶囊
            ctx.stroke(Path(roundedRect: CGRect(x: 4.5 * u, y: 9 * u, width: 15 * u, height: 6 * u), cornerRadius: 3 * u),
                       with: .color(color), style: StrokeStyle(lineWidth: w))
            strokeLine(&ctx, pt(12 * u, 9 * u), pt(12 * u, 15 * u), color, w)
        case 103: // 舒适：笑脸
            strokeCircle(&ctx, pt(12 * u, 12 * u), 8.4 * u, color, w)
            fillCircle(&ctx, pt(9 * u, 10 * u), 1.1 * u, color)
            fillCircle(&ctx, pt(15 * u, 10 * u), 1.1 * u, color)
            strokePath(&ctx, quadPath(from: pt(8.6 * u, 14 * u), ctrl: pt(12 * u, 17.4 * u), to: pt(15.4 * u, 14 * u)), color, w)
        case 104: // 洗车
            strokePath(&ctx, Path { p in
                p.move(to: pt(4 * u, 15 * u)); p.addLine(to: pt(4 * u, 11 * u)); p.addLine(to: pt(6.4 * u, 6.6 * u))
                p.addLine(to: pt(17.6 * u, 6.6 * u)); p.addLine(to: pt(20 * u, 11 * u)); p.addLine(to: pt(20 * u, 15 * u)); p.closeSubpath()
            }, color, w)
            strokeLine(&ctx, pt(4 * u, 11 * u), pt(20 * u, 11 * u), color, w)
            strokeCircle(&ctx, pt(7.4 * u, 17 * u), 2.2 * u, color, w)
            strokeCircle(&ctx, pt(16.6 * u, 17 * u), 2.2 * u, color, w)
        case 106: // 防晒：遮阳伞
            strokePath(&ctx, Path { p in
                p.move(to: pt(3.4 * u, 12 * u))
                p.addCurve(to: pt(20.6 * u, 12 * u), control1: pt(3.4 * u, 6.6 * u), control2: pt(20.6 * u, 6.6 * u))
                p.closeSubpath()
            }, color, w)
            strokeLine(&ctx, pt(12 * u, 12 * u), pt(12 * u, 19 * u), color, w)
            strokePath(&ctx, quadPath(from: pt(12 * u, 19 * u), ctrl: pt(12 * u, 21.4 * u), to: pt(14 * u, 21.4 * u)), color, w)
        case 125: // 运动：哑铃
            strokeLine(&ctx, pt(8 * u, 12 * u), pt(16 * u, 12 * u), color, w)
            ctx.stroke(Path(roundedRect: CGRect(x: 3.6 * u, y: 7.4 * u, width: 3.2 * u, height: 9.2 * u), cornerRadius: 1.4 * u),
                       with: .color(color), style: StrokeStyle(lineWidth: w))
            ctx.stroke(Path(roundedRect: CGRect(x: 17.2 * u, y: 7.4 * u, width: 3.2 * u, height: 9.2 * u), cornerRadius: 1.4 * u),
                       with: .color(color), style: StrokeStyle(lineWidth: w))
        default: // 127 过敏：花
            strokeCircle(&ctx, pt(12 * u, 12 * u), 2.6 * u, color, w)
            for i in 0..<4 {
                let a = Double(i) * .pi / 2
                strokeCircle(&ctx, pt(12 * u + CGFloat(cos(a)) * 5.6 * u, 12 * u + CGFloat(sin(a)) * 5.6 * u), 2.6 * u, color, w)
            }
        }
    }
}

private func quadPath(from: CGPoint, ctrl: CGPoint, to: CGPoint) -> Path {
    Path { p in
        p.move(to: from)
        p.addQuadCurve(to: to, control: ctrl)
    }
}

// MARK: - 天气图形（线稿版，与安卓 Icons.kt drawGlyph 同坐标）

private func cloudPath(_ s: CGFloat, _ c: CGPoint) -> Path {
    Path { p in
        p.move(to: pt(c.x - s * 0.30, c.y + s * 0.14))
        p.addCurve(to: pt(c.x - s * 0.12, c.y - s * 0.10),
                   control1: pt(c.x - s * 0.38, c.y - s * 0.02), control2: pt(c.x - s * 0.22, c.y - s * 0.14))
        p.addCurve(to: pt(c.x + s * 0.20, c.y - s * 0.08),
                   control1: pt(c.x - s * 0.08, c.y - s * 0.26), control2: pt(c.x + s * 0.16, c.y - s * 0.26))
        p.addCurve(to: pt(c.x + s * 0.22, c.y + s * 0.16),
                   control1: pt(c.x + s * 0.34, c.y - s * 0.06), control2: pt(c.x + s * 0.36, c.y + s * 0.14))
        p.addLine(to: pt(c.x - s * 0.26, c.y + s * 0.16))
        p.closeSubpath()
    }
}

private func drawCloud(_ ctx: inout GraphicsContext, _ color: Color, _ s: CGFloat, _ c: CGPoint,
                       _ sw: CGFloat, fill: Bool) {
    let path = cloudPath(s, c)
    if fill {
        ctx.fill(path, with: .color(color.opacity(0.16)))
        strokePath(&ctx, path, color, sw)
    } else {
        strokePath(&ctx, path, color, sw)
    }
}

func weatherGlyph(_ icon: Int, _ isDay: Bool, _ size: CGFloat, _ ink: Color, accent: Color? = nil) -> some View {
    let acc = accent ?? ink
    return Canvas { ctx, sz in
        let s = Swift.min(sz.width, sz.height)
        let c = pt(sz.width / 2, sz.height / 2)
        let sw = s * 0.055
        switch glyphKind(icon, isDay) {
        case .sun:
            fillCircle(&ctx, c, s * 0.19, acc)
            for i in 0..<8 {
                let a = Double(i) * .pi / 4
                strokeLine(&ctx,
                           pt(c.x + CGFloat(cos(a)) * s * 0.28, c.y + CGFloat(sin(a)) * s * 0.28),
                           pt(c.x + CGFloat(cos(a)) * s * 0.40, c.y + CGFloat(sin(a)) * s * 0.40),
                           ink, sw)
            }
        case .moon:
            let moon = crescentPath(center: c, r1: s * 0.26, off: pt(s * 0.13, -s * 0.11), r2: s * 0.23)
            ctx.fill(moon, with: .color(acc))
        case .cloud:
            fillCircle(&ctx, pt(c.x + s * 0.16, c.y - s * 0.20), s * 0.14, acc)
            drawCloud(&ctx, ink, s, c, sw, fill: false)
        case .overcast:
            drawCloud(&ctx, ink.opacity(0.55), s, pt(c.x - s * 0.06, c.y - s * 0.08), sw, fill: true)
            drawCloud(&ctx, ink, s, pt(c.x + s * 0.04, c.y + s * 0.04), sw, fill: true)
        case .rain:
            drawCloud(&ctx, ink, s, pt(c.x, c.y - s * 0.10), sw, fill: true)
            for i in 0...2 {
                let x = c.x + CGFloat(i - 1) * s * 0.18
                strokeLine(&ctx, pt(x, c.y + s * 0.16), pt(x - s * 0.05, c.y + s * 0.34), acc, sw)
            }
        case .snow:
            drawCloud(&ctx, ink, s, pt(c.x, c.y - s * 0.10), sw, fill: true)
            for i in 0...2 {
                let q = pt(c.x + CGFloat(i - 1) * s * 0.18, c.y + s * 0.26)
                strokeLine(&ctx, pt(q.x - s * 0.06, q.y), pt(q.x + s * 0.06, q.y), acc, sw)
                strokeLine(&ctx, pt(q.x, q.y - s * 0.06), pt(q.x, q.y + s * 0.06), acc, sw)
            }
        case .thunder:
            drawCloud(&ctx, ink, s, pt(c.x, c.y - s * 0.12), sw, fill: true)
            let bolt = Path { p in
                p.move(to: pt(c.x + s * 0.04, c.y + s * 0.08))
                p.addLine(to: pt(c.x - s * 0.06, c.y + s * 0.26))
                p.addLine(to: pt(c.x + s * 0.03, c.y + s * 0.26))
                p.addLine(to: pt(c.x - s * 0.03, c.y + s * 0.40))
                p.addLine(to: pt(c.x + s * 0.12, c.y + s * 0.20))
                p.addLine(to: pt(c.x + s * 0.03, c.y + s * 0.20))
                p.closeSubpath()
            }
            ctx.fill(bolt, with: .color(acc))
        case .fog:
            for i in 0...2 {
                let y = c.y + CGFloat(i - 1) * s * 0.16
                let half = s * (0.30 - CGFloat(i) * 0.02)
                strokeLine(&ctx, pt(c.x - half, y), pt(c.x + half, y), ink, sw)
            }
        case .wind:
            for i in 0...2 {
                let y = c.y + CGFloat(i - 1) * s * 0.16
                let path = Path { p in
                    p.move(to: pt(c.x - s * 0.30, y))
                    p.addCurve(to: pt(c.x + s * 0.28, y - s * 0.04),
                               control1: pt(c.x - s * 0.05, y - s * 0.10), control2: pt(c.x + s * 0.22, y + s * 0.06))
                }
                strokePath(&ctx, path, ink, sw)
            }
        }
    }
    .frame(width: size, height: size)
}

// MARK: - 等压线底纹 / 温度区间条

/// 等压线底纹：观测台语义，替代阴影
struct Isobars: View {
    let color: Color
    let alpha: Double
    var body: some View {
        Canvas { ctx, sz in
            let h = sz.height, w = sz.width
            for i in 0..<7 {
                let baseY = h * (0.12 + Double(i) * 0.13)
                let amp = h * (0.035 + Double(i % 3) * 0.012)
                var p = Path()
                p.move(to: pt(-w * 0.1, CGFloat(baseY)))
                var x = -w * 0.1
                var flip = 1.0
                while x < w * 1.1 {
                    let nx = x + w * 0.22
                    p.addCurve(
                        to: pt(CGFloat(nx), CGFloat(baseY)),
                        control1: pt(CGFloat(x + w * 0.11), CGFloat(baseY - amp * flip)),
                        control2: pt(CGFloat(nx - w * 0.11), CGFloat(baseY + amp * flip))
                    )
                    x = nx
                    flip = -flip
                }
                ctx.stroke(p, with: .color(color.opacity(alpha)),
                           style: StrokeStyle(lineWidth: 1, lineCap: .round, lineJoin: .round))
            }
        }
    }
}

/// 温度区间条：整条按全局冷暖渐变裁切，条内颜色即真实温度对应的色
struct DayBar: View {
    let min: Double
    let max: Double
    let lo: Double
    let hi: Double
    let track: Color
    var body: some View {
        Canvas { ctx, sz in
            let r = sz.height / 2
            ctx.fill(Path(roundedRect: CGRect(x: 0, y: 0, width: sz.width, height: sz.height), cornerRadius: r),
                     with: .color(track))
            let span = (hi - lo) > 0.1 ? (hi - lo) : 1.0
            let left = Swift.min(Swift.max((min - lo) / span, 0), 1) * sz.width
            // 最短条至少占横轴 9%，保证极窄温差也看得见
            let width = Swift.max((max - min) / span * sz.width, sz.width * 0.09)
            let grad = Gradient(colors: [
                Color(hex: 0x4E86BC), Color(hex: 0x8FB6CB), Color(hex: 0xE9A94F)
            ])
            let w = Swift.min(width, sz.width - left)
            ctx.fill(Path(roundedRect: CGRect(x: left, y: 0, width: Swift.max(w, 0), height: sz.height), cornerRadius: r),
                     with: .linearGradient(grad, startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: 1, y: 0)))
        }
    }
}

// MARK: - 首屏大号天气图形

private let heroSun = Color(hex: 0xF2A93B)
private let heroCloud = Color(hex: 0xAFC4CD)
private let heroCloudBack = Color(hex: 0x8FA6B1)
private let heroCloudSun = Color(hex: 0x96B1BD)
private let heroDrop = Color(hex: 0x5A9BD4)
private let heroMoonColor = Color(hex: 0xDDE8ED)

private func drawHeroCloud(_ ctx: inout GraphicsContext, _ color: Color, _ s: CGFloat, _ c: CGPoint) {
    let path = cloudPath(s, c)
    ctx.fill(path, with: .color(color))
    ctx.fill(path, with: .linearGradient(
        Gradient(colors: [Color(argb: 0x9EFFFFFF), Color(argb: 0x14FFFFFF)]),
        startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: 0, y: 1)))
}

func heroGlyph(_ icon: Int, _ isDay: Bool, _ size: CGFloat) -> some View {
    Canvas { ctx, sz in
        let s = Swift.min(sz.width, sz.height)
        let c = pt(sz.width / 2, sz.height / 2)
        switch glyphKind(icon, isDay) {
        case .sun:
            for i in 0..<8 {
                let a = Double(i) * .pi / 4
                strokeLine(&ctx,
                           pt(c.x + CGFloat(cos(a)) * s * 0.26, c.y + CGFloat(sin(a)) * s * 0.26),
                           pt(c.x + CGFloat(cos(a)) * s * 0.34, c.y + CGFloat(sin(a)) * s * 0.34),
                           heroSun.opacity(0.7), s * 0.032)
            }
            fillCircle(&ctx, c, s * 0.20, heroSun)
        case .moon:
            let moon = crescentPath(center: c, r1: s * 0.26, off: pt(s * 0.13, -s * 0.11), r2: s * 0.23)
            ctx.fill(moon, with: .color(heroMoonColor))
            let stars: [(Double, Double)] = [(-0.26, -0.24), (-0.16, -0.34), (-0.34, -0.06), (0.28, 0.30)]
            for (i, st) in stars.enumerated() {
                fillCircle(&ctx, pt(c.x + CGFloat(st.0) * s, c.y + CGFloat(st.1) * s),
                           s * (i == 1 ? 0.012 : 0.018), heroMoonColor.opacity(0.6))
            }
        case .cloud:
            for i in 0..<5 {
                let a = -Double.pi * 0.9 + Double(i) * .pi / 5
                strokeLine(&ctx,
                           pt(c.x + CGFloat(cos(a)) * s * 0.22, c.y + CGFloat(sin(a)) * s * 0.22 - s * 0.10),
                           pt(c.x + CGFloat(cos(a)) * s * 0.29, c.y + CGFloat(sin(a)) * s * 0.29 - s * 0.10),
                           heroSun.opacity(0.6), s * 0.028)
            }
            fillCircle(&ctx, pt(c.x - s * 0.02, c.y - s * 0.10), s * 0.17, heroSun)
            drawHeroCloud(&ctx, heroCloudSun, s * 0.92, pt(c.x + s * 0.04, c.y + s * 0.16))
        case .overcast:
            drawHeroCloud(&ctx, heroCloudBack.opacity(0.55), s * 0.78, pt(c.x - s * 0.10, c.y - s * 0.10))
            drawHeroCloud(&ctx, heroCloud, s * 0.94, pt(c.x + s * 0.02, c.y + s * 0.14))
        case .rain:
            drawHeroCloud(&ctx, heroCloud, s * 0.96, pt(c.x, c.y - s * 0.06))
            for i in 0...2 {
                let x = c.x + CGFloat(i - 1) * s * 0.18
                strokeLine(&ctx, pt(x, c.y + s * 0.20), pt(x - s * 0.05, c.y + s * 0.36), heroDrop, s * 0.032)
            }
        case .snow:
            drawHeroCloud(&ctx, heroCloud, s * 0.96, pt(c.x, c.y - s * 0.06))
            for i in 0...2 {
                let q = pt(c.x + CGFloat(i - 1) * s * 0.18, c.y + s * 0.30)
                strokeLine(&ctx, pt(q.x - s * 0.06, q.y), pt(q.x + s * 0.06, q.y), Color(hex: 0xE8F2F7), s * 0.026)
                strokeLine(&ctx, pt(q.x, q.y - s * 0.06), pt(q.x, q.y + s * 0.06), Color(hex: 0xE8F2F7), s * 0.026)
            }
        case .thunder:
            drawHeroCloud(&ctx, heroCloud, s * 0.96, pt(c.x, c.y - s * 0.08))
            let bolt = Path { p in
                p.move(to: pt(c.x + s * 0.05, c.y + s * 0.10))
                p.addLine(to: pt(c.x - s * 0.05, c.y + s * 0.28))
                p.addLine(to: pt(c.x + s * 0.03, c.y + s * 0.28))
                p.addLine(to: pt(c.x - s * 0.03, c.y + s * 0.42))
                p.addLine(to: pt(c.x + s * 0.12, c.y + s * 0.22))
                p.addLine(to: pt(c.x + s * 0.04, c.y + s * 0.22))
                p.closeSubpath()
            }
            ctx.fill(bolt, with: .color(heroSun))
        case .fog:
            drawHeroCloud(&ctx, heroCloud, s * 0.90, pt(c.x, c.y - s * 0.14))
            for i in 0...1 {
                let y = c.y + s * (0.18 + Double(i) * 0.13)
                let half = s * (0.26 - Double(i) * 0.05)
                strokeLine(&ctx, pt(c.x - half, y), pt(c.x + half, y), heroCloud.opacity(0.85), s * 0.030)
            }
        case .wind:
            for i in 0...2 {
                let y = c.y + CGFloat(i - 1) * s * 0.18
                let path = Path { p in
                    p.move(to: pt(c.x - s * 0.28, y))
                    p.addCurve(to: pt(c.x + s * 0.26, y - s * 0.05),
                               control1: pt(c.x - s * 0.04, y - s * 0.11), control2: pt(c.x + s * 0.22, y + s * 0.07))
                }
                strokePath(&ctx, path, heroCloud.opacity(0.9), s * 0.030)
            }
        }
    }
    .frame(width: size, height: size)
}

/// 晴天 / 多云的首屏暖光晕；阴雨与夜间关闭（与预览 .hero .glow 一致）
struct HeroGlow: View {
    let kind: GlyphKind
    var body: some View {
        if kind == .rain || kind == .snow || kind == .thunder || kind == .moon {
            Color.clear
        } else {
            Canvas { ctx, sz in
                let cx = sz.width * 0.78
                let cy = sz.height * 0.15
                let r = Swift.min(sz.width, sz.height) * 0.80
                let rect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                ctx.fill(Path(ellipseIn: rect), with: .radialGradient(
                    Gradient(colors: [Color(argb: 0x8CFFC46B), Color(argb: 0x00FFC46B)]),
                    center: CGPoint(x: cx, y: cy), startRadius: 0, endRadius: r))
            }
        }
    }
}
