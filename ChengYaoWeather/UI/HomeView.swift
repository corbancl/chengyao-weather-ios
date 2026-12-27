import SwiftUI

// 首页：与安卓 Home.kt 逐卡对应（首屏 Hero / 预警条 / 降水 / 指标 / 逐时 / 逐日 / AQI / 生活指数 / 日出日落 / 页脚）

private let pagePad: CGFloat = 20

struct HomeScreen: View {
    @Environment(\.palette) private var c
    @ObservedObject var vm: AppViewModel
    var onOpenHourly: () -> Void = {}
    var onOpenDaily: () -> Void = {}
    var onOpenAqi: () -> Void = {}
    let onOpenAlert: (Alert) -> Void

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if let b = vm.bundle, let cur = b.current {
                        heroSection(b, cur)

                        // 首页最多展示 3 条预警，按发布时间由新到旧
                        let alerts = (b.alerts ?? []).sorted { lhs, rhs in
                            let l = lhs.epochStart ?? 0, r = rhs.epochStart ?? 0
                            return l != r ? l > r : (lhs.start ?? "") > (rhs.start ?? "")
                        }
                        if !alerts.isEmpty {
                            VStack(spacing: 8) {
                                let shown = Array(alerts.prefix(3))
                                ForEach(Array(shown.enumerated()), id: \.element.id) { i, a in
                                    // 「另有 N 条」只挂在最后一条上，避免三条重复
                                    AlertBarView(a: a, more: i == shown.count - 1 ? alerts.count - shown.count : 0)
                                        .onTapGesture { onOpenAlert(a) }
                                }
                            }
                            .padding(.horizontal, pagePad)
                            .offset(y: -10)
                        }

                        VStack(spacing: 12) {
                            if b.precip != nil { PrecipCardView(b: b) }
                            if b.current != nil { MetricsCardView(b: b) }
                            if !(b.hourly ?? []).isEmpty { HourlyCardView(b: b, onOpen: onOpenHourly) }
                            if !(b.daily?.list ?? []).isEmpty { DailyCardView(b: b, onOpen: onOpenDaily) }
                            if let aqi = b.aqi, (aqi.index ?? 0) > 0 { AqiCardView(b: b, onOpen: onOpenAqi) }
                            if !(b.indices ?? []).isEmpty { LifeCardView(b: b) }
                            AstroCardView(b: b)
                            footer
                        }
                        .padding(.horizontal, pagePad)
                        .padding(.top, (b.alerts ?? []).isEmpty ? 16 : 6)
                    } else {
                        ZStack {
                            // 占住首屏底色的空态区
                            LinearGradient(
                                colors: [heroTopColor, c.page],
                                startPoint: .top, endPoint: .bottom
                            )
                            .frame(height: 300)
                        }
                        .frame(height: max(geo.size.height, 420))
                        .overlay(
                            Text(vm.loading ? "正在获取最新天气数据…" : (vm.error ?? "下拉刷新以加载天气"))
                                .font(.system(size: 13))
                                .foregroundColor(c.ink2)
                        )
                    }
                }
                .padding(.bottom, 74)
            }
        }
        .background(c.page)
        .refreshable { vm.refresh(fresh: true) }
    }

    // MARK: - 首屏 Hero

    private var heroTopColor: Color {
        switch c.mode {
        case "rain": return Color(hex: 0x2C4A57)
        case "night": return Color(hex: 0x1B3345)
        default: return Color(hex: 0xFFFFFF)
        }
    }

    @ViewBuilder
    private func heroBrush() -> some View {
        switch c.mode {
        case "cloud":
            LinearGradient(colors: [Color(hex: 0xF7FAFB), Color(hex: 0xE2EBEE), Color(hex: 0xCEDCE2)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        case "rain":
            LinearGradient(colors: [Color(hex: 0x2C4A57), Color(hex: 0x1D343E), Color(hex: 0x16272F)],
                           startPoint: .top, endPoint: .bottom)
        case "night":
            RadialGradient(colors: [Color(hex: 0x1B3345), Color(hex: 0x0F1F2B), Color(hex: 0x0A1620)],
                           center: UnitPoint(x: 0.73, y: 0), startRadius: 0, endRadius: 900)
        default:
            RadialGradient(colors: [Color(hex: 0xFFFFFF), Color(hex: 0xEBF4F7), Color(hex: 0xD6E6EC)],
                           center: UnitPoint(x: 0.73, y: 0.05), startRadius: 0, endRadius: 830)
        }
    }

    private func heroSection(_ b: WeatherBundle, _ cur: Current) -> some View {
        let city = vm.cities.first { $0.key == vm.currentKey }
        let kind = glyphKind(cur.icon ?? 0, cur.isDay == true)
        return ZStack {
            heroBrush()
            HeroGlow(kind: kind)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Isobars(color: c.ink, alpha: c.iso)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            VStack(alignment: .leading, spacing: 0) {
                cityRow(b, cur, city)
                tempBlock(b, cur)
                if let headline = b.daily?.headline, !headline.isEmpty {
                    headlineRow(headline)
                }
            }
            .padding(.top, 10)
            .padding(.bottom, 24)
            .padding(.horizontal, pagePad)

            // 底部 26dp 渐隐，让首屏融进页面底色
            VStack(spacing: 0) {}
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    LinearGradient(colors: [c.page.opacity(0), c.page.opacity(0.9)],
                                   startPoint: .top, endPoint: .bottom)
                        .frame(height: 26)
                        .frame(maxHeight: .infinity, alignment: .bottom),
                    alignment: .bottom
                )
        }
        .frame(maxWidth: .infinity)
    }

    private func cityRow(_ b: WeatherBundle, _ cur: Current, _ city: City?) -> some View {
        HStack(spacing: 0) {
            Button { vm.locate() } label: {
                pinGlyph(c.ink3, 19)
                    .frame(width: 26, height: 26)
            }
            .buttonStyle(.plain)
            Spacer(minLength: 6)

            Button {
                vm.switchTab?(.cities)
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        Text(city?.name ?? b.location?.name ?? "当前城市")
                            .font(.system(size: 21, weight: .semibold))
                            .foregroundColor(c.ink)
                            .lineLimit(1)
                        chevronDown(c.ink3, 14)
                    }
                    Text(citySubtitle(b, cur, city))
                        .font(.system(size: 11))
                        .foregroundColor(c.ink3)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            ShareLink(item: shareText(b, city)) {
                shareGlyph(c.ink2, 18).frame(width: 32, height: 32)
            }
            .buttonStyle(.plain)

            Menu {
                Button("刷新天气") { vm.refresh(fresh: true) }
                Button("设置") { vm.switchTab?(.settings) }
            } label: {
                moreGlyph(c.ink2, 18).frame(width: 32, height: 32)
            }
        }
        .frame(minHeight: 42)
    }

    private func citySubtitle(_ b: WeatherBundle, _ cur: Current, _ city: City?) -> String {
        var s = ""
        let area = city?.adm1 ?? b.location?.adm1 ?? ""
        if !area.isEmpty && area != (city?.name ?? "") { s += area + " · " }
        s += hm(cur.time ?? "") + " 更新"
        return s
    }

    private func tempBlock(_ b: WeatherBundle, _ cur: Current) -> some View {
        HStack(alignment: .bottom, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 0) {
                    Text(tempNum(cur.temp ?? 0))
                        .font(.system(size: 112, weight: .light))
                        .foregroundColor(c.ink)
                        .kerning(-5)
                        .baselineOffset(-10)
                    Text("°")
                        .font(.system(size: 46, weight: .light))
                        .foregroundColor(c.ink2)
                        .padding(.top, 9)
                }
                Text(cur.text ?? "")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(c.ink)
                    .padding(.top, 8)
                Text(tempRangeText(b, cur))
                    .font(.system(size: 12))
                    .foregroundColor(c.ink2)
                    .padding(.top, 5)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            heroGlyph(cur.icon ?? 0, cur.isDay == true, 96)
                .padding(.bottom, 6)
        }
        .padding(.top, 18)
    }

    private func tempRangeText(_ b: WeatherBundle, _ cur: Current) -> String {
        let today = b.daily?.list?.first
        if let today {
            return "最高 \(deg(today.max ?? 0)) · 最低 \(deg(today.min ?? 0)) · 体感 \(deg1(cur.feel ?? 0))"
        }
        return "体感 \(deg1(cur.feel ?? 0))"
    }

    private func headlineRow(_ headline: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Rectangle().fill(c.line).frame(height: 1).padding(.top, 18)
            HStack(alignment: .top, spacing: 8) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(c.brand.opacity(0.8))
                    .frame(width: 3, height: 14)
                    .padding(.top, 2)
                Text(headline)
                    .font(.system(size: 13))
                    .foregroundColor(c.ink2)
                    .lineSpacing(8.5)
                Spacer(minLength: 0)
            }
            .padding(.top, 14)
        }
    }

    private func shareText(_ b: WeatherBundle, _ city: City?) -> String {
        guard let cur = b.current else { return "" }
        let today = b.daily?.list?.first
        let name = city?.name ?? b.location?.name ?? "天气"
        var s = "\(name) \(cur.text ?? "") \(deg(cur.temp ?? 0))"
        if let today { s += "（\(deg(today.min ?? 0)) ~ \(deg(today.max ?? 0))）" }
        s += "\n来自澄曜天气预报"
        return s
    }

    private var footer: some View {
        VStack(spacing: 0) {
            Text("数据来源 华风爱科 · 中国气象局")
                .font(.system(size: 10))
                .foregroundColor(c.ink3)
                .frame(maxWidth: .infinity)
            Text("澄曜天气预报 · 无广告 · 无追踪")
                .font(.system(size: 10))
                .foregroundColor(c.ink3)
                .frame(maxWidth: .infinity)
        }
        .padding(.top, 18)
        .padding(.bottom, 10)
    }
}

// MARK: - 预警条

struct AlertBarView: View {
    @Environment(\.palette) private var c
    let a: Alert
    var more: Int = 0

    var body: some View {
        let p = levelPalette(a.level ?? "", c.isDark)
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 8)
                .fill(p.bg)
                .frame(width: 26, height: 26)
                .overlay(warnGlyph(p.fg, 15))
            VStack(alignment: .leading, spacing: 2) {
                Text(a.title?.isEmpty == false ? a.title! : "\((a.type ?? ""))\((a.levelName ?? ""))预警")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(p.fg)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(c.ink3)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            chevronRight(c.ink3, 13)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .background(RoundedRectangle(cornerRadius: 12).fill(c.card))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.fg.opacity(0.3), lineWidth: 1))
        .contentShape(Rectangle())
    }

    private var subtitle: String {
        var s = "生效中"
        if let first = a.areaNames?.first, !first.isEmpty { s += " · \(first)" }
        if let end = a.end, !end.isEmpty { s += " · 至 \(md(end)) \(hm(end))" }
        if more > 0 { s += " · 另有 \(more) 条" }
        return s
    }
}

// MARK: - 未来 2 小时降水

struct PrecipCardView: View {
    @Environment(\.palette) private var c
    let b: WeatherBundle

    var body: some View {
        if let p = b.precip {
        let win = precipWindow(p)
        let nearby = (p.ifPre == true) && win == nil
        CardBox {
            CardHead {

                CardTitle(bold: "未来 2 小时", rest: "降水")
            } right: {
                CardSub("\(hm(p.time ?? "") ) 发布")
            }
            HStack(alignment: .bottom, spacing: 8) {
                Text(statusText(p, nearby))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(c.ink)
                if p.ifPre == true {
                    Text((p.desc?.isEmpty == false) ? p.desc! : (nearby ? nearbyDesc(p) : "未来两小时有降水"))
                        .font(.system(size: 12))
                        .foregroundColor(c.ink3)
                        .lineLimit(2)
                        .padding(.bottom, 1)
                } else if let pop = p.pop {
                    Text("未来 2 小时降水概率 \(pop)%")
                        .font(.system(size: 12))
                        .foregroundColor(c.ink3)
                        .padding(.bottom, 1)
                }
                Spacer(minLength: 0)
            }
            if p.ifPre == true {
                let soon = win != nil && win!.start <= 60
                Text(precipTip(p, win))
                    .font(.system(size: 11.5))
                    .foregroundColor(soon ? c.rain : c.ink3)
                    .lineSpacing(6)
                    .padding(.top, 7)
            }
            PrecipChart(p: p)
                .frame(height: 56)
                .padding(.top, 10)
            HStack {
                ForEach(["现在", "30 分钟", "1 小时", "2 小时"], id: \.self) {
                    Text($0).font(.system(size: 10)).foregroundColor(c.ink3)
                }
                Spacer(minLength: 0)
            }
            .padding(.top, 4)
        }
        }
    }

    private func statusText(_ pr: Precip, _ nearby: Bool) -> String {
        if nearby { return "附近有\((pr.type?.isEmpty == false) ? pr.type! : "降水")" }
        if pr.ifPre == true { return (pr.type?.isEmpty == false) ? pr.type! : "有降水" }
        return "无降水"
    }
}

struct PrecipChart: View {
    @Environment(\.palette) private var c
    let p: Precip

    var body: some View {
        Canvas { ctx, sz in
            let w = sz.width, h = sz.height
            let grid = c.ink.opacity(0.12)
            for f in [0.18, 0.45, 0.73] {
                strokeLine(&ctx, pt(0, h * f), pt(w, h * f), grid, 1)
            }
            let base = h * 0.88
            let series = p.series ?? []
            if p.ifPre == true && !series.isEmpty {
                let peak = max(series.max() ?? 0, 0.6)
                let step = w / CGFloat(series.count)
                let barW = max(step - 6, 2)
                for (i, v) in series.enumerated() {
                    let bh = max(CGFloat(v / peak) * h * 0.545, 0.5)
                    let rect = CGRect(x: CGFloat(i) * step + 3, y: base - bh, width: barW, height: bh)
                    ctx.fill(Path(roundedRect: rect, cornerRadius: 2),
                             with: .color(c.rain.opacity(v > 0 ? 0.55 : 0.14)))
                }
                var line = Path()
                for (i, v) in series.enumerated() {
                    let bh = max(CGFloat(v / peak) * h * 0.545, 0.5)
                    let q = pt(CGFloat(i) * step + step / 2, base - bh)
                    if i == 0 { line.move(to: q) } else { line.addLine(to: q) }
                }
                strokePath(&ctx, line, c.rain.opacity(0.85), 1.6)
            } else {
                var line = Path()
                line.move(to: pt(0, base))
                line.addCurve(to: pt(w * 0.56, base),
                              control1: pt(w * 0.19, base - 2), control2: pt(w * 0.37, base + 2))
                line.addCurve(to: pt(w, base),
                              control1: pt(w * 0.75, base - 2), control2: pt(w * 0.9, base))
                strokePath(&ctx, line, c.brand.opacity(0.9), 2)
                fillCircle(&ctx, pt(0, base), 3, c.brand)
            }
        }
    }
}

// MARK: - 关键指标

struct MetricsCardView: View {
    @Environment(\.palette) private var c
    let b: WeatherBundle

    var body: some View {
        if let cur = b.current {
        let uvToday = b.daily?.list?.first?.uv
        let uvValue = (cur.uv ?? 0) > 0 ? f0(cur.uv ?? 0) : ((uvToday?.value).map(String.init) ?? f0(cur.uv ?? 0))
        let uvCat = (cur.uv ?? 0) > 0 ? (cur.uvText ?? "") : (uvToday?.cat ?? cur.uvText ?? "")
        let uvHint = ((uvToday?.value ?? 0) < 3 && (cur.uv ?? 0) < 3) ? "无需防晒" : "注意防晒"
        CardBox(padding: 0, bottomPad: 0) {
            HStack(spacing: 0) {
                metricCol("feel", "体感", deg1(cur.feel ?? 0), nil, "风冷 \(deg1(cur.windChill ?? 0))", first: true)
                metricCol("hum", "湿度", f0(cur.humidity ?? 0), "%", "露点 \(deg1(cur.dewPoint ?? 0))")
                metricCol("wind", "风向", windValue(cur.windSpeed ?? 0), windUnitLabel(), windSub(cur))
                metricCol("uv", "紫外线", uvValue, uvCat, uvHint)
            }
            .padding(.vertical, 13)
        }
        }
    }

    private func windSub(_ cur: Current) -> String {
        var s = cur.windDir ?? ""
        if ShowUnits.windMode != "level" && (cur.windLevel ?? 0) > 0 { s += " · \(cur.windLevel ?? 0) 级" }
        return s
    }

    private func metricCol(_ kind: String, _ label: String, _ value: String,
                           _ unit: String?, _ sub: String, first: Bool = false) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                metricGlyph(kind, c.ink3, 11)
                Text(label).font(.system(size: 10.5)).foregroundColor(c.ink3)
            }
            HStack(alignment: .bottom, spacing: 0) {
                Text(value).font(.system(size: 18, weight: .semibold)).foregroundColor(c.ink)
                if let unit, !unit.isEmpty {
                    Text(unit).font(.system(size: 10)).foregroundColor(c.ink3)
                        .padding(.leading, 2).padding(.bottom, 2)
                }
            }
            .padding(.top, 6)
            Text(sub)
                .font(.system(size: 10))
                .foregroundColor(c.ink3)
                .lineLimit(1)
                .padding(.top, 3)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 10)
        .overlay(
            // 非首列的竖分隔线
            Rectangle()
                .fill(c.line)
                .frame(width: 1)
                .opacity(first ? 0 : 1)
                .padding(.vertical, 16),
            alignment: .leading
        )
    }
}

// MARK: - 24 小时

struct HourlyCardView: View {
    @Environment(\.palette) private var c
    let b: WeatherBundle
    var onOpen: () -> Void = {}

    var body: some View {
        let list = b.hourly ?? []
        let lo = list.compactMap { $0.temp }.min() ?? 0
        let hi = list.compactMap { $0.temp }.max() ?? 0
        CardBox(padding: 0) {
            VStack(alignment: .leading, spacing: 0) {
                CardHead {

                    CardTitle(bold: "24 小时", rest: "预报")
                } right: {
                    CardMore("温度趋势", action: onOpen)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 0) {
                        ForEach(Array(list.enumerated()), id: \.offset) { idx, h in
                            hourlyCol(idx, h, lo, hi)
                                .frame(width: 58)
                        }
                    }
                    .padding(.horizontal, 16)
                    .contentShape(Rectangle())
                    .onTapGesture { onOpen() }
                }
                .padding(.top, 2)
            }
            .padding(.bottom, 16)
        }
    }

    private func hourlyCol(_ idx: Int, _ h: Hourly, _ lo: Double, _ hi: Double) -> some View {
        let frac = (hi - lo) > 0.1 ? CGFloat((h.temp ?? 0) - lo) / CGFloat(hi - lo) : 0.5
        let barH: CGFloat = 8 + frac * 26
        let barColor: Color = (h.temp ?? 0) <= -5 ? Color(hex: 0x4E86BC)
            : ((h.temp ?? 0) <= 1 ? Color(hex: 0x7FA8C4) : Color(hex: 0xE9983C))
        return VStack(spacing: 0) {
            Text(idx == 0 ? "现在" : hm(h.time ?? ""))
                .font(.system(size: 10.5, weight: idx == 0 ? .semibold : .regular))
                .foregroundColor(idx == 0 ? c.brand : c.ink3)
                .kerning(0.21)
            weatherGlyph(h.icon ?? 0, h.day == true, 28, c.ink, accent: c.brand)
                .frame(height: 30)
                .padding(.top, 7)
                .padding(.bottom, 6)
            Text(deg(h.temp ?? 0))
                .font(.system(size: 14.5, weight: .semibold))
                .foregroundColor(c.ink)
            RoundedRectangle(cornerRadius: 2)
                .fill(barColor.opacity(0.8))
                .frame(width: 3, height: barH)
                .padding(.top, 7)
            Text("\(h.pop ?? 0)%")
                .font(.system(size: 9.5))
                .foregroundColor((h.pop ?? 0) > 0 ? c.rain : .clear)
                .padding(.top, 5)
        }
    }
}

// MARK: - 10 日

struct DailyCardView: View {
    @Environment(\.palette) private var c
    let b: WeatherBundle
    var onOpen: () -> Void = {}

    var body: some View {
        let days = b.daily?.list ?? []
        let lo = days.compactMap { $0.min }.min() ?? 0
        let hi = days.compactMap { $0.max }.max() ?? 0
        return CardBox {
            CardHead {

                CardTitle(bold: "10 日", rest: "预报")
            } right: {
                CardSub("降水概率 · 温度区间")
            }
            scaleRow(lo, hi)
            VStack(spacing: 0) {
                ForEach(Array(days.enumerated()), id: \.offset) { idx, d in
                    if idx > 0 { Hairline() }
                    dayRow(idx, d, lo, hi)
                        .contentShape(Rectangle())
                        .onTapGesture { onOpen() }
                }
            }
        }
    }

    /// 刻度行与每一行条带共用同一横轴
    private func scaleRow(_ lo: Double, _ hi: Double) -> some View {
        GeometryReader { geo in
            let trackW = max(geo.size.width - 50 - 30 - 62 - 30, 40)
            let dLo = Units.shared.temp(lo)
            let dHi = Units.shared.temp(hi)
            let zero = Units.shared.temp(0)
            let frac = (dHi - dLo) > 0.1 ? CGFloat((zero - dLo) / (dHi - dLo)) : -1.0
            return HStack(spacing: 0) {
                Text(ShowUnits.tempC ? "温度 ℃" : "温度 ℉")
                    .font(.system(size: 9))
                    .foregroundColor(c.ink3)
                    .frame(width: 50, alignment: .leading)
                Spacer(minLength: 10)
                ZStack(alignment: .topLeading) {
                    // 刻度短线：两端与 0° 处
                    Canvas { ctx, sz in
                        let ty0 = sz.height - 2, ty1 = sz.height
                        var xs: [CGFloat] = [0, sz.width]
                        if frac > 0.02 && frac < 0.98 { xs.append(sz.width * frac) }
                        for x in xs {
                            strokeLine(&ctx, pt(x, ty0), pt(x, ty1), c.ink.opacity(0.18), 1)
                        }
                    }
                    .frame(width: trackW, height: 12)
                    Text("\(f0(dLo))°").font(.system(size: 9)).foregroundColor(c.ink3)
                    Text("\(f0(dHi))°").font(.system(size: 9)).foregroundColor(c.ink3)
                        .frame(width: trackW, alignment: .trailing)
                    if frac > 0.02 && frac < 0.98 {
                        Text("\(f0(zero))°").font(.system(size: 9)).foregroundColor(c.ink3)
                            .offset(x: trackW * frac - 5)
                    }
                }
                .frame(width: trackW, height: 12)
                Spacer(minLength: 10)
                Spacer().frame(width: 62)
            }
        }
        .frame(height: 12)
        .padding(.bottom, 3)
    }

    private func dayRow(_ idx: Int, _ d: DayForecast, _ lo: Double, _ hi: Double) -> some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Text(idx == 0 ? "今天" : weekdayOf(d.date ?? ""))
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(c.ink)
                Text(md(d.date ?? ""))
                    .font(.system(size: 10))
                    .foregroundColor(c.ink3)
                    .padding(.top, 1)
            }
            .frame(width: 50, alignment: .leading)
            Spacer(minLength: 10)
            weatherGlyph(d.dayIcon ?? 0, true, 26, c.ink, accent: c.brand)
                .frame(width: 30)
            Spacer(minLength: 10)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 0) {
                    Text(d.dayText ?? "")
                        .font(.system(size: 10.5))
                        .foregroundColor(c.ink2)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    if (d.pop ?? 0) > 0 {
                        Text("\(d.pop ?? 0)%")
                            .font(.system(size: 10.5))
                            .foregroundColor(c.rain)
                    }
                }
                DayBar(min: d.min ?? 0, max: d.max ?? 0, lo: lo, hi: hi,
                       track: c.line)
                    .frame(height: 5)
            }
            Spacer(minLength: 10)
            HStack(spacing: 6) {
                Text(deg(d.min ?? 0)).font(.system(size: 12.5)).foregroundColor(c.ink3)
                Text(deg(d.max ?? 0)).font(.system(size: 12.5, weight: .semibold)).foregroundColor(c.ink)
            }
            .frame(width: 62, alignment: .trailing)
        }
        .frame(height: 50)
        .padding(.vertical, 0)
    }
}

// MARK: - 空气质量

struct AqiCardView: View {
    @Environment(\.palette) private var c
    let b: WeatherBundle
    var onOpen: () -> Void = {}

    var body: some View {
        if let aqi = b.aqi, (aqi.index ?? 0) > 0 {
        let (level, desc) = aqiLevel(aqi.index ?? 0)
        let col = aqiColor(aqi.index ?? 0, c.good, Color(hex: 0xD9A32B), Color(hex: 0xE2803C), Color(hex: 0xD6554F))
        CardBox {
            CardHead {

                CardTitle(bold: "空气质量")
            } right: {
                CardSub("\(hm(aqi.time ?? "")) 更新 · 生态环境部")
            }
            .contentShape(Rectangle())
            .onTapGesture { onOpen() }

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
            Text(desc)
                .font(.system(size: 11.5))
                .foregroundColor(c.ink3)
                .lineSpacing(6.9)
                .padding(.top, 8)
            AqiScale(index: aqi.index ?? 0)
                .padding(.top, 14)
            VStack(spacing: 0) {}
                .frame(height: 1)
                .frame(maxWidth: .infinity)
                .background(c.line)
                .padding(.top, 14)
            HStack(spacing: 8) {
                pollutant("PM2.5", aqi.pm25 ?? 0)
                pollutant("PM10", aqi.pm10 ?? 0)
                pollutant("O₃", aqi.o3 ?? 0)
            }
            .padding(.top, 13)
            HStack(spacing: 8) {
                pollutant("NO₂", aqi.no2 ?? 0)
                pollutant("SO₂", aqi.so2 ?? 0)
                pollutant("CO", aqi.co ?? 0, unit: "mg/m³")
            }
            .padding(.top, 9)
        }
        }
    }

    private func pollutant(_ name: String, _ v: Double, unit: String = "μg/m³") -> some View {
        VStack(alignment: .leading, spacing: 0) {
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

struct AqiScale: View {
    @Environment(\.palette) private var c
    let index: Int
    var body: some View {
        VStack(spacing: 7) {
            GeometryReader { geo in
                let pct = CGFloat(min(max(index, 0), 300)) / 300.0
                let segs: [Color] = [Color(hex: 0x3FA96B), Color(hex: 0xD9B23A), Color(hex: 0xE2803C),
                                     Color(hex: 0xD6554F), Color(hex: 0x9B5AA6), Color(hex: 0x7B4A3A)]
                return ZStack {
                    // 六段色带
                    HStack(spacing: 2) {
                        ForEach(0..<6, id: \.self) { i in
                            RoundedRectangle(cornerRadius: 1.5)
                                .fill(segs[i].opacity(0.85))
                                .frame(height: 6)
                        }
                    }
                    .frame(height: 6)
                    // 指针
                    HStack(spacing: 0) {
                        Rectangle().fill(c.ink).frame(width: 2, height: 16)
                        ZStack {
                            Circle().fill(c.ink).frame(width: 6, height: 6)
                                .offset(x: 2, y: -3)
                        }
                    }
                    .frame(width: geo.size.width * pct, alignment: .trailing)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: 16)
            HStack {
                Text("0 优"); Text("50 良"); Text("100 轻度"); Text("150 中度"); Text("200"); Text("300+")
            }
            .font(.system(size: 9))
            .foregroundColor(c.ink3)
        }
    }
}

// MARK: - 生活指数

struct LifeCardView: View {
    @Environment(\.palette) private var c
    let b: WeatherBundle
    @State private var openId: Int?

    var body: some View {
        let items = (b.indices ?? []).prefix(8)
        return CardBox {
            CardHead {

                CardTitle(bold: "生活指数")
            } right: {
                CardSub("点开看建议")
            }
            ForEach(Array(chunk(items, 4).enumerated()), id: \.offset) { _, row in
                HStack(spacing: 4) {
                    ForEach(row, id: \.id) { it in
                        idxCell(it)
                    }
                    ForEach(0..<max(0, 4 - row.count), id: \.self) { _ in
                        Spacer(minLength: 0)
                    }
                }
            }
        }
        .sheet(isPresented: Binding(get: { openId != nil }, set: { if !$0 { openId = nil } })) {
            LifeSheet(items: Array((b.indices ?? []).prefix(8)), focusId: openId ?? 0,
                      onFocus: { openId = $0 })
                .presentationDetents([.medium, .large])
        }
    }

    private func idxCell(_ it: LifeIndex) -> some View {
        VStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 9)
                .fill(c.brandSoft)
                .frame(width: 30, height: 30)
                .overlay(idxGlyph(it.id ?? 0, c.brand, 17))
            Text((it.name ?? "").replacingOccurrences(of: "指数", with: ""))
                .font(.system(size: 10.5))
                .foregroundColor(c.ink2)
            Text(it.category ?? "")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(c.ink)
                .kerning(0.12)
                .lineLimit(1)
        }
        .padding(.horizontal, 4)
        .padding(.top, 9)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { openId = it.id }
    }

    private func chunk(_ list: ArraySlice<LifeIndex>, _ n: Int) -> [[LifeIndex]] {
        let arr = Array(list)
        guard !arr.isEmpty else { return [] }
        var out: [[LifeIndex]] = []
        var i = 0
        while i < arr.count {
            let e = min(i + n, arr.count)
            out.append(Array(arr[i..<e]))
            i = e
        }
        return out
    }
}

/// 生活指数详情：接口只给等级词，建议文案由 lifeHint 本地解读
struct LifeSheet: View {
    @Environment(\.palette) private var c
    @Environment(\.dismiss) private var dismiss
    let items: [LifeIndex]
    let focusId: Int
    let onFocus: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("生活指数").font(.system(size: 16, weight: .semibold)).foregroundColor(c.ink)
                Spacer()
                Button { dismiss() } label: { Image(systemName: "xmark").font(.system(size: 12)).foregroundColor(c.ink3) }
            }
            Text("等级来自中国气象局公共气象服务中心 · 每日 07:00 更新")
                .font(.system(size: 10.5))
                .foregroundColor(c.ink3)
                .padding(.top, 4)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { i, it in
                        let on = it.id == focusId
                        row(it, on: on)
                            .padding(.top, i == 0 ? 14 : 0)
                        if i < items.count - 1 {
                            Hairline().padding(.leading, 41)
                        }
                    }
                    Text("建议文案为本应用内置解读，仅供参考；具体安排请结合当地实况。")
                        .font(.system(size: 10))
                        .foregroundColor(c.ink3)
                        .padding(.top, 10)
                        .padding(.bottom, 12)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 8)
        .background(c.card)
    }

    private func row(_ it: LifeIndex, on: Bool) -> some View {
        HStack(spacing: 11) {
            RoundedRectangle(cornerRadius: 9)
                .fill(c.card2)
                .frame(width: 30, height: 30)
                .overlay(idxGlyph(it.id ?? 0, on ? c.brand : c.ink2, 17))
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(it.name ?? "").font(.system(size: 13, weight: .medium)).foregroundColor(c.ink)
                    Text(it.category ?? "")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(on ? c.brand : c.ink2)
                }
                let hint = lifeHint(it.id ?? 0, it.category ?? "")
                if !hint.isEmpty {
                    Text(hint).font(.system(size: 11)).foregroundColor(c.ink3).lineSpacing(5.5)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 11)
        .background(RoundedRectangle(cornerRadius: 12).fill(on ? c.brandSoft : .clear))
        .contentShape(Rectangle())
        .onTapGesture { onFocus(it.id ?? 0) }
    }
}

// MARK: - 日出日落

struct AstroCardView: View {
    @Environment(\.palette) private var c
    let b: WeatherBundle

    var body: some View {
        if let d = b.daily?.list?.first,
           let rise0 = d.sunrise, let set0 = d.sunset,
           !rise0.isEmpty, !set0.isEmpty {
        let rise = hmOrEmpty(rise0)
        let set = hmOrEmpty(set0)
        let progress = sunProgress(rise, set)
        CardBox {
            CardHead {

                CardTitle(bold: "日出日落")
            } right: {
                if moonText(d) != nil { CardSub(moonText(d)!) }
            }
            AstroArc(progress: progress)
                .frame(height: 76)
            HStack(alignment: .center, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("日出").font(.system(size: 10)).foregroundColor(c.ink3)
                    Text(rise).font(.system(size: 13, weight: .semibold)).foregroundColor(c.ink)
                }
                Spacer(minLength: 0)
                VStack(spacing: 0) {
                    Text("日照").font(.system(size: 10)).foregroundColor(c.ink3)
                    let hs = d.hoursSun ?? 0
                    let hh = Int(hs)
                    let mm = Int((hs - Double(hh)) * 60 + 0.5)
                    Text("\(hh) 小时 \(mm) 分")
                        .font(.system(size: 11.5))
                        .foregroundColor(c.ink2)
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 0) {
                    Text("日落").font(.system(size: 10)).foregroundColor(c.ink3)
                    Text(set).font(.system(size: 13, weight: .semibold)).foregroundColor(c.ink)
                }
            }
            .padding(.top, 8)
        }
        }
    }

    private func moonText(_ d: DayForecast) -> String? {
        var s = ""
        if let ph = d.moonPhase, !ph.isEmpty { s += ph }
        if let age = d.moonAge, age > 0 {
            if !s.isEmpty { s += " · " }
            s += "月龄 \(age)"
        }
        return s.isEmpty ? nil : s
    }
}

/// 二次贝塞尔日弧：与安卓 AstroArc 同坐标
struct AstroArc: View {
    @Environment(\.palette) private var c
    let progress: Double

    var body: some View {
        Canvas { ctx, sz in
            let w = sz.width, h = sz.height
            let p0 = pt(w * 0.019, h * 0.92)
            let p2 = pt(w * 0.981, h * 0.92)
            let cp = pt(w * 0.5, -h * 0.32)

            func pointAt(_ t: Double) -> CGPoint {
                let mt = 1 - t
                return pt(
                    mt * mt * p0.x + 2 * mt * t * cp.x + t * t * p2.x,
                    mt * mt * p0.y + 2 * mt * t * cp.y + t * t * p2.y
                )
            }

            strokeLine(&ctx, p0, p2, c.ink.opacity(0.12), 1)
            var full = Path()
            full.move(to: p0)
            full.addQuadCurve(to: p2, control: cp)
            var dashStyle = StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round)
            dashStyle.dash = [3, 4]
            ctx.stroke(full, with: .color(c.ink.opacity(0.16)), style: dashStyle)

            var done = Path()
            done.move(to: p0)
            let steps = 40
            for i in 1...steps {
                done.addLine(to: pointAt(progress * Double(i) / Double(steps)))
            }
            strokePath(&ctx, done, c.hot.opacity(0.45), 1.6)

            let cur = pointAt(progress)
            fillCircle(&ctx, cur, 11, c.hot.opacity(0.14))
            fillCircle(&ctx, cur, 5, c.hot)
        }
    }
}
