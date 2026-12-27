import WidgetKit
import SwiftUI

// 桌面小组件：与安卓五款布局对齐——
//   systemSmall（2×2 精简）/ systemMedium（4×2 横条）/ systemLarge（4×4 大卡）
//   accessoryRectangular / accessoryCircular / accessoryInline（锁屏）
// 数据：App Group 共享容器里的本地缓存（主应用刷新后即生效）；
//       缓存过期 30 分钟以上时小组件自己尝试拉一次（WidgetKit 预算内，尽力而为）。

// MARK: - 数据

struct CYEntry: TimelineEntry {
    let date: Date
    let city: City?
    let bundle: WeatherBundle?
}

struct CYProvider: TimelineProvider {

    private func makeEntry() async -> CYEntry {
        // 小组件进程独立于主应用：先同步单位偏好到纯逻辑层
        ShowUnits.tempC = Prefs.tempUnit() != "f"
        ShowUnits.windMode = Prefs.windUnit()

        // 免签安装没有 App Group 权限：读不到主应用的城市列表与缓存（两个独立沙盒）。
        // 落到默认城市，小组件在时间线刷新预算内自行拉天气，不依赖主应用写入。
        var cities = Prefs.cities()
        if cities.isEmpty {
            cities = [City(key: "101924", name: "北京", adm1: "北京市", lat: 39.919, lon: 116.413)]
        }
        let key = Prefs.currentKey()
        let city = cities.first { $0.key == key } ?? cities.first
        var bundle = city.flatMap { Repo.readCache($0.key) }
        // 无缓存或缓存超过 30 分钟：拉一次最新（失败静默用旧缓存）
        if let city, bundle == nil || (Repo.cacheAgeSeconds(city.key) > 1800) {
            let fresh = try? await Api.bundle(key: city.key, lat: city.lat, lon: city.lon)
            if let fresh {
                Repo.writeCachePublic(city.key, fresh)
                bundle = fresh
            }
        }
        return CYEntry(date: Date(), city: city, bundle: bundle)
    }

    func placeholder(in context: Context) -> CYEntry {
        CYEntry(date: Date(), city: nil, bundle: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (CYEntry) -> Void) {
        Task {
            let e = await makeEntry()
            completion(e)
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CYEntry>) -> Void) {
        Task {
            let e = await makeEntry()
            // 15 分钟后让系统再来取（系统会按预算节流，实际间隔以系统调度为准）
            let next = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date()
            completion(Timeline(entries: [e], policy: .after(next)))
        }
    }
}

// MARK: - Widget 声明

@main
struct CYWeatherWidgets: WidgetBundle {
    var body: some Widget {
        CYWeatherWidget()
    }
}

struct CYWeatherWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "CYWeatherWidget", provider: CYProvider()) { entry in
            CYWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("澄曜天气")
        .description("当前城市实况与未来三天预报")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge,
                            .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

// MARK: - 视图

/// 小组件色板：跟随 App 主题设置（auto=系统深浅色）+ 天气场景渐变
private struct WPal {
    var ink: Color
    var ink3: Color
    var chip: Color
    var grad: [Color]

    static func make(dark: Bool, kind: GlyphKind) -> WPal {
        if dark {
            let g: [Color]
            switch kind {
            case .rain, .thunder: g = [Color(hex: 0x1B2F3D), Color(hex: 0x0E1A23)]
            case .snow, .fog:     g = [Color(hex: 0x1C2C36), Color(hex: 0x0F1D26)]
            default:              g = [Color(hex: 0x16293A), Color(hex: 0x0F1D26)]
            }
            return WPal(ink: Color(hex: 0xE9F2F5), ink3: Color(hex: 0x8CA5B1),
                        chip: Color.white.opacity(0.10), grad: g)
        }
        let g: [Color]
        switch kind {
        case .rain, .thunder: g = [Color(hex: 0xBFD9E8), Color(hex: 0x9FC4D8)]
        case .snow, .fog:     g = [Color(hex: 0xE3ECF1), Color(hex: 0xCBDCE4)]
        case .moon:           g = [Color(hex: 0xD8E4EC), Color(hex: 0xBFD1DB)]
        default:              g = [Color(hex: 0xDCEFF8), Color(hex: 0xB9DBEC)]
        }
        return WPal(ink: Color(hex: 0x1E2B33), ink3: Color(hex: 0x5E7883),
                    chip: Color.black.opacity(0.07), grad: g)
    }
}

extension View {
    @ViewBuilder
    func widgetBackground(_ bg: LinearGradient) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            containerBackground(bg, for: .widget)
        } else {
            background(bg)
        }
    }
}

struct CYWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    let entry: CYEntry

    private var darkMode: Bool {
        switch Prefs.themeMode() {
        case "dark": return true
        case "light": return false
        default: return scheme == .dark
        }
    }
    private var pal: WPal { .make(dark: darkMode, kind: glyphKind(cur?.icon ?? 0, cur?.isDay == true)) }
    private var widgetInk: Color { pal.ink }
    private var widgetInk3: Color { pal.ink3 }
    private var widgetChipBg: Color { pal.chip }
    private var widgetGrad: LinearGradient {
        LinearGradient(colors: pal.grad, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    private var palAccent: Color { darkMode ? Color(hex: 0x58C6D0) : Color(hex: 0x2E9AB8) }

    private var updateTimeText: String? {
        guard let t = cur?.time,
              let r = t.range(of: "\\d{2}:\\d{2}", options: .regularExpression) else { return nil }
        return String(t[r])
    }

    /// 弹性降水一句话（对齐首页三态语义）
    private var precipLine: String? {
        guard let p = entry.bundle?.precip else { return nil }
        if p.ifPre == true {
            let t = (p.type?.isEmpty == false) ? p.type! : "降水"
            if let pop = p.pop, pop > 0 { return "未来两小时可能下\(t)（\(pop)%），记得带伞" }
            return "未来两小时\(t)概率较低"
        }
        return "未来两小时不会降水，放心出门吧"
    }

    private func chip(_ text: String) -> some View {
        Text(text).font(.system(size: 9.5)).foregroundColor(widgetInk)
            .padding(.horizontal, 7).padding(.vertical, 3)
            .background(Capsule().fill(widgetChipBg))
    }

    var body: some View {
        switch family {
        case .systemSmall: small
        case .systemMedium: medium
        case .systemLarge: large
        case .accessoryRectangular: accRect
        case .accessoryCircular: accCircle
        default: accInline
        }
    }

    private var cur: Current? { entry.bundle?.current }
    private var today: DayForecast? { entry.bundle?.daily?.list?.first }

    private func metricDeg(_ v: Double?) -> String { v.map { deg($0) } ?? "--" }
    private func metricHum(_ v: Double?) -> String { v.map { "\(Int($0))%" } ?? "--" }

    /// 风：风向 + 蒲福级（如「西南 2 级」），缺失返回 nil
    private var windText: String? {
        guard let cur else { return nil }
        let d = cur.windDir ?? ""
        if let l = cur.windLevel {
            return d.isEmpty ? "\(l)级" : "\(d) \(l)级"
        }
        return d.isEmpty ? nil : d
    }

    /// 未来 2 小时降水摘要（对齐首页降水卡三态语义）
    private var precipText: String? {
        guard let p = entry.bundle?.precip else { return nil }
        if p.ifPre == true {
            let t = (p.type?.isEmpty == false) ? p.type! : "降水"
            if let pop = p.pop { return "2小时\(t)·概率\(pop)%" }
            return "2小时有\(t)"
        }
        return "2小时无降水"
    }

    /// 指标小格（label 上 / value 下）
    private func mCell(_ label: String, _ value: String) -> some View {
        VStack(alignment: .trailing, spacing: 1) {
            Text(label).font(.system(size: 9)).foregroundColor(widgetInk3)
            Text(value).font(.system(size: 10.5, weight: .medium)).foregroundColor(widgetInk)
        }
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("澄曜天气").font(.system(size: 13, weight: .semibold)).foregroundColor(widgetInk)
            Text("--°").font(.system(size: 30, weight: .light)).foregroundColor(widgetInk)
            Text("打开应用获取天气").font(.system(size: 10)).foregroundColor(widgetInk3)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetBackground(widgetGrad)
        .widgetURL(URL(string: "cywweather://open"))
    }

    // 2×2 精简：城市 / 温度 / 现象 / 图标
    private var small: some View {
        Group {
            if entry.city == nil || cur == nil { empty } else {
                VStack(alignment: .leading, spacing: 0) {
                    Text(entry.city?.name ?? "")
                        .font(.system(size: 12, weight: .semibold)).foregroundColor(widgetInk)
                    HStack(alignment: .top, spacing: 0) {
                        Text(deg(cur?.temp ?? 0))
                            .font(.system(size: 34, weight: .light)).foregroundColor(widgetInk)
                        Spacer(minLength: 0)
                        weatherGlyph(cur?.icon ?? 0, cur?.isDay == true, 34, widgetInk, accent: palAccent)
                    }
                    Text(cur?.text ?? "")
                        .font(.system(size: 10.5)).foregroundColor(widgetInk3)
                    Text("体感 \(metricDeg(cur?.feel)) · 湿度 \(metricHum(cur?.humidity))")
                        .font(.system(size: 9.5)).foregroundColor(widgetInk3)
                    if let today {
                        Text("最高 \(deg(today.max ?? 0)) · 最低 \(deg(today.min ?? 0))")
                            .font(.system(size: 9.5)).foregroundColor(widgetInk3)
                    }
                    Spacer(minLength: 0)
                }
                .padding(12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .widgetBackground(widgetGrad)
                .widgetURL(URL(string: "cywweather://open"))
            }
        }
    }

    // 4×2 横条：城市胶囊+更新时间 / 大温度+未来四天 / AQI·风·湿度胶囊 / 降水一句话
    private var medium: some View {
        Group {
            if entry.city == nil || cur == nil { empty } else {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 6) {
                        Text(entry.city?.name ?? "")
                            .font(.system(size: 10.5, weight: .semibold)).foregroundColor(widgetInk)
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Capsule().fill(widgetChipBg))
                        Spacer(minLength: 0)
                        if let t = updateTimeText {
                            Text("更新时间 \(t)").font(.system(size: 9.5)).foregroundColor(widgetInk3)
                        }
                    }
                    HStack(alignment: .top, spacing: 0) {
                        Text(deg(cur?.temp ?? 0))
                            .font(.system(size: 42, weight: .light)).foregroundColor(widgetInk)
                        weatherGlyph(cur?.icon ?? 0, cur?.isDay == true, 32, widgetInk, accent: palAccent)
                            .padding(.leading, 8)
                            .padding(.top, 4)
                        Spacer(minLength: 0)
                        VStack(alignment: .trailing, spacing: 5) {
                            let days = entry.bundle?.daily?.list ?? []
                            let fallbacks = ["明天", "后天", "大后天"]
                            ForEach(0..<min(4, days.count), id: \.self) { i in
                                let d = days[i]
                                let label = i == 0 ? "今天"
                                    : (weekdayOf(d.date ?? "").isEmpty ? fallbacks[i - 1] : weekdayOf(d.date ?? ""))
                                HStack(spacing: 6) {
                                    Text(label).font(.system(size: 10)).foregroundColor(widgetInk3)
                                        .frame(width: 26, alignment: .trailing)
                                    weatherGlyph(d.dayIcon ?? 0, true, 15, widgetInk, accent: palAccent)
                                    Text("\(deg(d.max ?? 0)) \(deg(d.min ?? 0))")
                                        .font(.system(size: 10)).foregroundColor(widgetInk)
                                        .frame(width: 62, alignment: .trailing)
                                }
                            }
                        }
                    }
                    HStack(spacing: 6) {
                        if let aq = entry.bundle?.aqi, (aq.index ?? 0) > 0 {
                            chip("AQI \(aqiLevel(aq.index ?? 0).0)")
                        }
                        if let w = windText { chip(w) }
                        chip("湿度 \(metricHum(cur?.humidity))")
                    }
                    if let pt = precipLine {
                        Text(pt).font(.system(size: 10.5, weight: .medium)).foregroundColor(widgetInk)
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .widgetBackground(widgetGrad)
                .widgetURL(URL(string: "cywweather://open"))
            }
        }
    }

    private func dayRow(_ idx: Int, _ d: DayForecast?, label: String) -> some View {
        Group {
            if let d {
                HStack(spacing: 6) {
                    Text(label).font(.system(size: 10)).foregroundColor(widgetInk3)
                    weatherGlyph(d.dayIcon ?? 0, true, 16, widgetInk, accent: palAccent)
                    Text("\(deg(d.min ?? 0)) ~ \(deg(d.max ?? 0))")
                        .font(.system(size: 10.5)).foregroundColor(widgetInk)
                }
            }
        }
    }

    // 4×4 大卡：实况 + 高低 + 未来三天
    private var large: some View {
        Group {
            if entry.city == nil || cur == nil { empty } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text(entry.city?.name ?? "")
                        .font(.system(size: 13, weight: .semibold)).foregroundColor(widgetInk)
                    HStack(alignment: .top, spacing: 8) {
                        Text(deg(cur?.temp ?? 0))
                            .font(.system(size: 44, weight: .light)).foregroundColor(widgetInk)
                        Spacer(minLength: 0)
                        weatherGlyph(cur?.icon ?? 0, cur?.isDay == true, 40, widgetInk, accent: palAccent)
                    }
                    Text(cur?.text ?? "").font(.system(size: 11)).foregroundColor(widgetInk3)
                    if let today {
                        Text("最高 \(deg(today.max ?? 0)) · 最低 \(deg(today.min ?? 0)) · 体感 \(metricDeg(cur?.feel)) · 湿度 \(metricHum(cur?.humidity))")
                            .font(.system(size: 9.5)).foregroundColor(widgetInk3)
                    }
                    HStack(spacing: 0) {
                        let parts = [windText.map { "风 \($0)" }, precipText].compactMap { $0 }
                        Text(parts.joined(separator: " · "))
                            .font(.system(size: 9.5)).foregroundColor(widgetInk3)
                    }
                    Divider().overlay(widgetChipBg.opacity(0.9))
                    ForEach(0..<3, id: \.self) { i in
                        if i < (entry.bundle?.daily?.list?.count ?? 0),
                           let d = entry.bundle?.daily?.list?[i] {
                            HStack(spacing: 8) {
                                Text(i == 0 ? "今天" : (i == 1 ? "明天" : (weekdayOf(d.date ?? "").isEmpty ? "后天" : weekdayOf(d.date ?? ""))))
                                    .font(.system(size: 10.5)).foregroundColor(widgetInk3)
                                    .frame(width: 36, alignment: .leading)
                                weatherGlyph(d.dayIcon ?? 0, true, 18, widgetInk, accent: palAccent)
                                Text(d.dayText ?? "")
                                    .font(.system(size: 10.5)).foregroundColor(widgetInk3)
                                Spacer(minLength: 0)
                                Text("\(deg(d.min ?? 0)) ~ \(deg(d.max ?? 0))")
                                    .font(.system(size: 10.5)).foregroundColor(widgetInk)
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(14)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .widgetBackground(widgetGrad)
                .widgetURL(URL(string: "cywweather://open"))
            }
        }
    }

    // 锁屏
    private var accRect: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(entry.city?.name ?? "澄曜天气").font(.system(size: 12, weight: .semibold))
            if let cur {
                HStack(spacing: 6) {
                    Text(deg(cur.temp ?? 0)).font(.system(size: 20, weight: .light))
                    weatherGlyph(cur.icon ?? 0, cur.isDay == true, 16, widgetInk, accent: palAccent)
                }
            } else {
                Text("--°").font(.system(size: 16))
            }
        }
        .foregroundStyle(widgetInk)
        .widgetURL(URL(string: "cywweather://open"))
    }

    private var accCircle: some View {
        ZStack {
            if let cur {
                VStack(spacing: 0) {
                    Text(deg(cur.temp ?? 0)).font(.system(size: 16, weight: .light))
                    weatherGlyph(cur.icon ?? 0, cur.isDay == true, 18, widgetInk, accent: palAccent)
                }
            } else {
                Text("--°").font(.system(size: 14))
            }
        }
        .foregroundStyle(widgetInk)
        .widgetURL(URL(string: "cywweather://open"))
    }

    private var accInline: some View {
        let text: String
        if let city = entry.city, let c = cur {
            text = "\(city.name) \(deg(c.temp ?? 0)) \(c.text ?? "")"
        } else if entry.city != nil {
            text = "\(entry.city!.name) --°"
        } else {
            text = "打开应用获取天气"
        }
        return Text(text)
            .foregroundStyle(widgetInk)
            .widgetURL(URL(string: "cywweather://open"))
    }
}
