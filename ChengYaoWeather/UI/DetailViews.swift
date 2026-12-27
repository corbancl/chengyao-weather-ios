import SwiftUI

// 详情页 ×4：逐小时 / 10 日 / 空气质量 / 预警详情（与安卓 Detail.kt 逐屏对应）

private let padH: CGFloat = 20

// MARK: - 逐小时

/// 24 / 72 小时切换：与设置页 Segmented 同一视觉
struct SpanToggle: View {
    @Environment(\.palette) private var c
    let value: Int
    let onChange: (Int) -> Void
    var body: some View {
        HStack(spacing: 2) {
            ForEach([(24, "24 小时"), (72, "72 小时")], id: \.0) { k, label in
                let on = k == value
                Text(label)
                    .font(.system(size: 11, weight: on ? .medium : .regular))
                    .foregroundColor(on ? c.ink : c.ink3)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 6).fill(on ? c.card : .clear))
                    .contentShape(Rectangle())
                    .onTapGesture { onChange(k) }
            }
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 8).fill(c.card2))
    }
}

struct BlockTitle: View {
    @Environment(\.palette) private var c
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(.system(size: 10.5)).foregroundColor(c.ink3).kerning(1.05)
    }
}

/// 过去 24 小时实况曲线（横轴按 epoch 定位，缺测不挤压）
struct HistoryCard: View {
    @Environment(\.palette) private var c
    let points: [HistPoint]

    var body: some View {
        if points.count >= 3 {
            CardBox {
                BlockTitle("过去 24 小时 · 实况")
                let lo = points.compactMap { $0.temp }.min() ?? 0
                let hi = points.compactMap { $0.temp }.max() ?? 0
                let range = max(hi - lo, 1.0)
                Canvas { ctx, sz in
                    let w = sz.width, h = sz.height
                    let padY: CGFloat = 8
                    let usable = h - padY * 2
                    let t0 = Double(points.first?.epoch ?? 0)
                    let t1 = Double(points.last?.epoch ?? 0)
                    let total = max(t1 - t0, 1)
                    var pts: [CGPoint] = []
                    for p in points {
                        pts.append(CGPoint(
                            x: CGFloat((Double(p.epoch ?? 0) - t0) / total) * w,
                            y: padY + CGFloat(1 - ((p.temp ?? 0) - lo) / range) * usable))
                    }
                    strokeLine(&ctx, pt(0, h), pt(w, h), c.line, 1)
                    var area = Path()
                    area.move(to: pt(pts[0].x, h))
                    for q in pts { area.addLine(to: q) }
                    area.addLine(to: pt(pts[pts.count - 1].x, h))
                    area.closeSubpath()
                    ctx.fill(area, with: .linearGradient(
                        Gradient(colors: [c.brand.opacity(0.20), c.brand.opacity(0.02)]),
                        startPoint: CGPoint(x: 0, y: padY), endPoint: CGPoint(x: 0, y: h)))
                    var line = Path()
                    line.move(to: pts[0])
                    for q in pts.dropFirst() { line.addLine(to: q) }
                    strokePath(&ctx, line, c.brand, 1.8)
                    fillCircle(&ctx, pts[pts.count - 1], 2.6, c.brand)
                }
                .frame(height: 92)
                HStack {
                    Text(hm(points.first?.time ?? "")).font(.system(size: 10)).foregroundColor(c.ink3)
                    Spacer(minLength: 0)
                    Text("最高 \(deg(hi)) · 最低 \(deg(lo))").font(.system(size: 10.5)).foregroundColor(c.ink3)
                    Spacer(minLength: 0)
                    Text(hm(points.last?.time ?? "")).font(.system(size: 10)).foregroundColor(c.ink3)
                }
                .padding(.top, 6)
            }
        }
    }
}

struct HourlyDetailScreen: View {
    @Environment(\.palette) private var c
    let b: WeatherBundle
    @State private var span = 24

    var body: some View {
        let all = (span == 72 ? ((b.hourly72?.isEmpty == false) ? b.hourly72! : (b.hourly ?? [])) : (b.hourly ?? []))
        return DetailScaffold(title: "逐小时预报", subtitle: "\(all.count) 个时次 · 逐小时更新") {
            if (b.hourly ?? []).isEmpty {
                CardBox { EmptyHint("暂无逐小时数据") }
            } else {
                HistoryCard(points: b.history ?? [])
                VStack(spacing: 0) {}
                    .frame(height: 12)
                HStack {
                    BlockTitle("逐时明细")
                    Spacer(minLength: 0)
                    SpanToggle(value: span) { span = $0 }
                }
                .padding(.bottom, 8)
                hourlyTable(all)
                VStack(spacing: 0) {}
                    .frame(height: 12)
                CardBox {
                    BlockTitle("读法")
                    Text(readHint)
                        .font(.system(size: 12))
                        .foregroundColor(c.ink2)
                        .lineSpacing(8)
                        .padding(.top, 8)
                }
            }
        }
    }

    private var readHint: String {
        let base = "时间为整点时刻（24 小时制）；天气图标区分白天与夜晚，太阳为白天、月亮为夜间。降水为该小时出现可测降水的概率，0% 表示预报无降水。"
        if ShowUnits.windMode == "level" {
            return base + "末列为风向与该小时蒲福风级 0–12 级。"
        }
        return base + "末列上行为该小时风速（\(windUnitLabel())），下行为风向与蒲福风级 0–12 级（由风速换算）。"
    }

    private func hourlyTable(_ list: [Hourly]) -> some View {
        CardBox(padding: 0) {
            VStack(spacing: 0) {
                // 列标题：各列定宽，剩余空间均分成列间距
                HStack {
                    Text("时间").frame(width: 40, alignment: .leading)
                    HStack(spacing: 0) {
                        Spacer().frame(width: 24)
                        Text("天气").frame(maxWidth: .infinity)
                    }
                    Text("降水").frame(width: 34, alignment: .trailing)
                    Text("温度").frame(width: 40, alignment: .trailing)
                    Text("风").frame(width: 48, alignment: .trailing)
                }
                .font(.system(size: 10))
                .foregroundColor(c.ink3)
                .kerning(0.6)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                Hairline()
                ForEach(Array(list.enumerated()), id: \.offset) { i, h in
                    HStack {
                        Text(i == 0 ? "现在" : hm(h.time ?? ""))
                            .font(.system(size: 12, weight: i == 0 ? .semibold : .regular))
                            .foregroundColor(i == 0 ? c.ink : c.ink2)
                            .frame(width: 40, alignment: .leading)
                            .lineLimit(1)
                        HStack(spacing: 0) {
                            weatherGlyph(h.icon ?? 0, h.day == true, 22, c.ink, accent: c.brand)
                                .frame(width: 24, alignment: .leading)
                            Text(h.text ?? "")
                                .font(.system(size: 11.5))
                                .foregroundColor(c.ink2)
                                .lineLimit(1)
                                .frame(maxWidth: .infinity)
                        }
                        Text("\(h.pop ?? 0)%")
                            .font(.system(size: 11))
                            .foregroundColor((h.pop ?? 0) > 0 ? c.rain : c.ink3)
                            .frame(width: 34, alignment: .trailing)
                        Text(deg(h.temp ?? 0))
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundColor(c.ink)
                            .frame(width: 40, alignment: .trailing)
                        VStack(alignment: .trailing, spacing: 1) {
                            Text(windValue(h.wind ?? 0) + windUnitLabel())
                                .font(.system(size: 10))
                                .foregroundColor(c.ink3)
                                .lineLimit(1)
                            Text(windSub(h))
                                .font(.system(size: 9.5))
                                .foregroundColor(c.ink3)
                                .lineLimit(1)
                        }
                        .frame(width: 48, alignment: .trailing)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    if i < list.count - 1 {
                        Hairline().padding(.horizontal, 16)
                    }
                }
            }
        }
    }

    private func windSub(_ h: Hourly) -> String {
        var s = h.dir ?? ""
        if ShowUnits.windMode != "level" {
            if !s.isEmpty { s += " " }
            s += "\(windLevel(h.wind ?? 0))级"
        }
        return s
    }
}

// MARK: - 10 日

struct DailyDetailScreen: View {
    @Environment(\.palette) private var c
    let b: WeatherBundle

    var body: some View {
        let days = b.daily?.list ?? []
        let updated = b.current?.time.map { hm($0) } ?? ""
        return DetailScaffold(title: "10 日预报", subtitle: b.daily?.headline) {
            if days.isEmpty {
                CardBox { EmptyHint("暂无逐日数据") }
            } else {
                VStack(spacing: 12) {
                    ForEach(Array(days.enumerated()), id: \.offset) { idx, d in
                        DayCardView(d: d, isToday: idx == 0, updated: updated)
                    }
                }
            }
        }
    }
}

struct DayCardView: View {
    @Environment(\.palette) private var c
    let d: DayForecast
    let isToday: Bool
    let updated: String

    var body: some View {
        CardBox {
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(isToday ? "今天" : weekdayOf(d.date ?? ""))
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundColor(c.ink)
                    Text(md(d.date ?? ""))
                        .font(.system(size: 10))
                        .foregroundColor(c.ink3)
                        .padding(.top, 2)
                }
                Spacer(minLength: 0)
                weatherGlyph(d.dayIcon ?? 0, true, 26, c.ink, accent: c.brand)
                Spacer(minLength: 12)
                Text(deg(d.min ?? 0)).font(.system(size: 12.5)).foregroundColor(c.ink3)
                Spacer(minLength: 6)
                Text(deg(d.max ?? 0)).font(.system(size: 14, weight: .semibold)).foregroundColor(c.ink)
            }
            HStack(spacing: 6) {
                ChipView(text: d.dayText ?? "", color: c.ink2, bg: c.card2, fontSize: 10.5)
                if (d.pop ?? 0) > 0 {
                    ChipView(text: "降水 \(d.pop ?? 0)%", color: c.rain, bg: c.rain.opacity(0.12), fontSize: 10.5)
                }
                if (d.windLevel ?? 0) > 0 {
                    ChipView(text: "\(d.windDir ?? "") \(d.windLevel ?? 0) 级", color: c.ink2, bg: c.card2, fontSize: 10.5)
                }
            }
            .padding(.top, 10)
            Hairline().padding(.top, 12)
            HStack {
                tinyCol("日出", hmOrEmpty(d.sunrise ?? ""))
                tinyCol("日落", hmOrEmpty(d.sunset ?? ""))
                tinyCol("体感", "\(tempNum(d.feelMin ?? 0))~\(deg(d.feelMax ?? 0))")
                tinyCol("夜间", (d.nightText?.isEmpty == false) ? d.nightText! : "—")
                tinyCol("日照", "\(Int((d.hoursSun ?? 0).rounded()))h")
            }
            .padding(.top, 10)
            if d.aqi != nil || d.uv != nil {
                HStack(spacing: 6) {
                    if let a = d.aqi { ChipView(text: "空气 \(a.cat ?? "")", color: c.ink2, bg: c.card2, fontSize: 10.5) }
                    if let u = d.uv { ChipView(text: "紫外线 \(u.cat ?? "")", color: c.ink2, bg: c.card2, fontSize: 10.5) }
                }
                .padding(.top, 10)
            }
            if let pub = d.pubName, !pub.isEmpty {
                Text(updated.isEmpty ? pub : "\(pub) · \(updated) 更新")
                    .font(.system(size: 9.5))
                    .foregroundColor(c.ink3)
                    .padding(.top, 9)
            }
        }
    }

    private func tinyCol(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.system(size: 9.5)).foregroundColor(c.ink3)
            Text(value).font(.system(size: 12)).foregroundColor(c.ink2).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - 空气质量

struct AqiDetailScreen: View {
    @Environment(\.palette) private var c
    let b: WeatherBundle

    var body: some View {
        let aqi = b.aqi
        return DetailScaffold(title: "空气质量",
                              subtitle: aqi.map { "\(hm($0.time ?? "")) 观测 · \($0.source ?? "")" }) {
            if let aqi, (aqi.index ?? 0) > 0 {
                CardBox {
                    BlockTitle("AQI")
                    let (level, desc) = aqiLevel(aqi.index ?? 0)
                    let col = aqiColor(aqi.index ?? 0, c.good, Color(hex: 0xD9A32B), Color(hex: 0xE2803C), Color(hex: 0xD6554F))
                    HStack(alignment: .bottom, spacing: 12) {
                        Text("\(aqi.index ?? 0)")
                            .font(.system(size: 46, weight: .light))
                            .foregroundColor(c.ink)
                            .kerning(-1.4)
                        Text(level)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(col)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(RoundedRectangle(cornerRadius: 6).fill(col.opacity(0.14)))
                            .padding(.bottom, 4)
                        Spacer(minLength: 0)
                    }
                    .padding(.top, 10)
                    Text(desc)
                        .font(.system(size: 11.5))
                        .foregroundColor(c.ink3)
                        .lineSpacing(6.9)
                        .padding(.top, 8)
                    AqiScale(index: aqi.index ?? 0)
                        .padding(.top, 14)
                }
                VStack(spacing: 0) {}
                    .frame(height: 12)
                CardBox {
                    BlockTitle("污染物浓度")
                    HStack(spacing: 8) {
                        polItem("PM2.5", aqi.pm25 ?? 0)
                        polItem("PM10", aqi.pm10 ?? 0)
                        polItem("O₃", aqi.o3 ?? 0)
                    }
                    .padding(.top, 12)
                    HStack(spacing: 8) {
                        polItem("NO₂", aqi.no2 ?? 0)
                        polItem("SO₂", aqi.so2 ?? 0)
                        polItem("CO", aqi.co ?? 0, unit: "mg/m³")
                    }
                    .padding(.top, 11)
                }
                VStack(spacing: 0) {}
                    .frame(height: 12)
                Text("AQI 分级依据《环境空气质量指数（AQI）技术规定》HJ 633-2012。数据来源 \(aqi.source ?? "")。")
                    .font(.system(size: 10))
                    .foregroundColor(c.ink3)
                    .lineSpacing(6)
            } else {
                CardBox { EmptyHint("暂无空气质量数据") }
            }
        }
    }

    private func polItem(_ name: String, _ v: Double, unit: String = "μg/m³") -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name).font(.system(size: 10)).foregroundColor(c.ink3)
            HStack(alignment: .bottom, spacing: 0) {
                Text(numText(v)).font(.system(size: 13, weight: .semibold)).foregroundColor(c.ink)
                Text(unit).font(.system(size: 9)).foregroundColor(c.ink3)
                    .padding(.leading, 1).padding(.bottom, 1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - 预警详情

/// 发布机构只在正文里，形如「山东省气象台于12月23日16时00分发布…」
func agencyOf(_ text: String) -> String {
    // 允许「XX气象台/气象局/预警中心」后跟可选「于」与日期
    let pattern = "([\\u4e00-\\u9fa5]{2,28}?(?:气象台|气象局|预警中心))(?:于)?\\s*(?:20\\d{2}年)?\\d{1,2}月\\d{1,2}日"
    guard let re = try? NSRegularExpression(pattern: pattern) else { return "气象部门" }
    let ns = text as NSString
    guard let m = re.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)),
          m.range(at: 1).location != NSNotFound else { return "气象部门" }
    return ns.substring(with: m.range(at: 1))
}

/// 生效区间文案：start/end 都可能缺失，缺哪端就不显示哪端
func alertRange(_ a: Alert) -> String {
    let s = (a.start?.isEmpty == false) ? "\(md(a.start!)) \(hm(a.start!))" : ""
    let e = (a.end?.isEmpty == false) ? "\(md(a.end!)) \(hm(a.end!))" : ""
    if !s.isEmpty && !e.isEmpty { return "\(s) 至 \(e)" }
    if !s.isEmpty { return "\(s) 起" }
    if !e.isEmpty { return "至 \(e)" }
    return ""
}

/// 受影响区域名称；旧接口把正文塞在 areas 里，用长度兜底过滤
func alertAreaNames(_ a: Alert) -> [String] {
    let names = (a.areaNames ?? []).filter { !$0.isEmpty }
    if !names.isEmpty { return names }
    return (a.areas ?? []).filter { !$0.isEmpty && $0.count <= 12 }
}

/// 预警正文：新接口给 text，旧数据回退 areas 第一条
func alertBody(_ a: Alert) -> String {
    if let t = a.text, !t.isEmpty { return t }
    return (a.areas ?? []).first { !$0.isEmpty } ?? ""
}

/// 影响区域正文：排除与预警正文重复的那条
func alertAreas(_ a: Alert) -> [String] {
    let body = alertBody(a)
    return (a.areas ?? []).filter { !$0.isEmpty && $0 != body }
}

func alertTitle(_ a: Alert) -> String {
    a.title?.isEmpty == false ? a.title! : "\((a.type ?? ""))\((a.levelName ?? ""))预警"
}

struct AlertDetailScreen: View {
    @Environment(\.palette) private var c
    let initial: Alert
    let siblings: [Alert]
    @State private var selId: String = ""

    var body: some View {
        // 同城多条预警：按发布时间由新到旧，最新的一条排在最上面
        let all = (siblings.contains { $0.id == initial.id } ? siblings : [initial] + siblings)
            .sorted { lhs, rhs in
                let l = lhs.epochStart ?? 0, r = rhs.epochStart ?? 0
                return l != r ? l > r : (lhs.start ?? "") > (rhs.start ?? "")
            }
        let cur = all.first { $0.id == selId } ?? initial
        let p = levelPalette(cur.level ?? "", c.isDark)
        return VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // .alert-hero：级别底色渐隐
                    VStack(alignment: .leading, spacing: 0) {
                        DetailScaffoldBackRow()
                        HStack(spacing: 6) {
                            warnGlyph(p.fg, 13)
                            Text("气象灾害预警 · \((cur.levelName?.isEmpty == false) ? cur.levelName! : (cur.level ?? ""))")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(p.fg)
                                .kerning(1.0)
                        }
                        .padding(.top, 10)
                        Text(cur.title ?? "")
                            .font(.system(size: 25, weight: .semibold))
                            .foregroundColor(c.ink)
                            .kerning(0.25)
                            .lineSpacing(7.5)
                            .padding(.top, 10)
                        VStack(alignment: .leading, spacing: 5) {
                            let range = alertRange(cur)
                            if !range.isEmpty { alertMeta("生效", range) }
                            let names = alertAreaNames(cur)
                            if !names.isEmpty { alertMeta("区域", names.joined(separator: "、")) }
                        }
                        .padding(.top, 12)
                        HStack(spacing: 6) {
                            agencyGlyph(c.ink3, 12)
                            Text("\((cur.source?.isEmpty == false) ? cur.source! : "国家预警信息发布中心") · \(agencyOf(cur.text ?? ""))")
                                .font(.system(size: 10.5))
                                .foregroundColor(c.ink3)
                        }
                        .padding(.top, 14)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 44)
                    .padding(.horizontal, padH)
                    .padding(.bottom, 20)
                    .background(
                        LinearGradient(colors: [p.tint, p.tint.opacity(0.5), .clear],
                                       startPoint: UnitPoint(x: 0, y: 0), endPoint: UnitPoint(x: 0, y: 1))
                            .opacity(0.82)
                    )

                    VStack(alignment: .leading, spacing: 0) {
                        let body = alertBody(cur)
                        if !body.isEmpty {
                            CardBox {
                                BlockTitle("预警内容")
                                Text(body)
                                    .font(.system(size: 13))
                                    .foregroundColor(c.ink2)
                                    .lineSpacing(11)
                                    .padding(.top, 8)
                            }
                        }
                        let extra = alertAreas(cur)
                        if !extra.isEmpty {
                            CardBox {
                                BlockTitle("影响区域")
                                VStack(alignment: .leading, spacing: 4) {
                                    ForEach(extra, id: \.self) {
                                        Text($0).font(.system(size: 12.5)).foregroundColor(c.ink2).lineSpacing(8.5)
                                    }
                                }
                                .padding(.top, 8)
                            }
                            .padding(.top, 12)
                        }
                        CardBox {
                            BlockTitle("防御指南")
                            VStack(alignment: .leading, spacing: 7) {
                                ForEach(Array(defenseGuide(cur.type ?? "", cur.title ?? "").enumerated()), id: \.offset) { i, line in
                                    HStack(alignment: .top, spacing: 0) {
                                        Text("\(i + 1)")
                                            .font(.system(size: 10.5, weight: .semibold))
                                            .foregroundColor(p.fg)
                                            .frame(width: 16, alignment: .leading)
                                        Text(line)
                                            .font(.system(size: 12.5))
                                            .foregroundColor(c.ink2)
                                            .lineSpacing(7.5)
                                        Spacer(minLength: 0)
                                    }
                                }
                            }
                            .padding(.top, 9)
                        }
                        .padding(.top, 12)
                        if all.count > 1 {
                            CardBox {
                                BlockTitle("同城其他预警（\(all.count)）")
                                VStack(alignment: .leading, spacing: 0) {
                                    ForEach(all, id: \.id) { item in
                                        let ip = levelPalette(item.level ?? "", c.isDark)
                                        HStack(spacing: 9) {
                                            Circle().fill(ip.fg).frame(width: 7, height: 7)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(alertTitle(item))
                                                    .font(.system(size: 12))
                                                    .foregroundColor(item.id == selId ? p.fg : c.ink2)
                                                    .lineLimit(1)
                                                if let st = item.start, !st.isEmpty {
                                                    Text("\(md(st)) \(hm(st)) 发布")
                                                        .font(.system(size: 9.5))
                                                        .foregroundColor(c.ink3)
                                                }
                                            }
                                            Spacer(minLength: 0)
                                            if item.id == selId {
                                                Text("查看中").font(.system(size: 9.5)).foregroundColor(c.ink3)
                                            }
                                        }
                                        .padding(.horizontal, 2)
                                        .padding(.vertical, 9)
                                        .contentShape(Rectangle())
                                        .onTapGesture { selId = item.id ?? "" }
                                    }
                                }
                                .padding(.top, 4)
                            }
                            .padding(.top, 12)
                        }
                        Text("预警内容由气象部门发布，本页原文展示，未作改写。")
                            .font(.system(size: 10))
                            .foregroundColor(c.ink3)
                            .padding(.top, 10)
                        Spacer(minLength: 36)
                    }
                    .padding(.horizontal, padH)
                }
            }
            .background(c.page)
        }
        .onAppear { if selId.isEmpty { selId = initial.id ?? "" } }
    }

    private func alertMeta(_ k: String, _ v: String) -> some View {
        HStack(spacing: 10) {
            Text(k).font(.system(size: 11)).foregroundColor(c.ink3).frame(width: 26, alignment: .leading)
            Text(v).font(.system(size: 11)).foregroundColor(c.ink2)
            Spacer(minLength: 0)
        }
    }
}

/// 预警详情页的自定义返回行（hero 区自定义布局，不走 DetailScaffold）
struct DetailScaffoldBackRow: View {
    @Environment(\.palette) private var c
    @Environment(\.dismiss) private var dismiss
    var body: some View {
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
