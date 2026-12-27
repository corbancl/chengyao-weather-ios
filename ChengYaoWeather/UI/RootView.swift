import SwiftUI

// 根视图：Tab 结构与路由骨架（M1 数据流版；像素级还原与四个详情页在 M2）

struct RootView: View {
    @StateObject private var vm = AppViewModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ThemedContent { p in
            TabView {
                HomeView(vm: vm)
                    .tabItem { Label("天气", systemImage: "cloud.sun") }
                CitiesView(vm: vm)
                    .tabItem { Label("城市", systemImage: "building.2") }
                SettingsView(vm: vm)
                    .tabItem { Label("设置", systemImage: "gearshape") }
            }
            .tint(p.brand)
        }
        .onAppear { vm.start() }
        .onChange(of: scenePhase) { phase in
            if phase == .active { vm.onResumeRefresh() }
        }
    }
}

// MARK: - 首页（M1 数据流版：城市名/温度/实况/预警条 + 下拉刷新；像素级还原 M2）

struct HomeView: View {
    @ObservedObject var vm: AppViewModel

    var body: some View {
        ThemedContent { p in
            NavigationStack {
                Group {
                    if vm.loading && vm.bundle == nil {
                        VStack(spacing: 10) {
                            ProgressView()
                            Text("正在获取最新天气数据…")
                                .font(.footnote)
                                .foregroundColor(p.ink3)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if let b = vm.bundle, let cur = b.current {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 14) {
                                alertBars(b, p)
                                header(b, cur, p)
                                precipCard(b, p)
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, 8)
                            .padding(.bottom, 20)
                        }
                        .refreshable { vm.refresh(fresh: true) }
                    } else if let err = vm.error {
                        VStack(spacing: 10) {
                            Text(err)
                                .font(.footnote)
                                .foregroundColor(p.ink3)
                                .multilineTextAlignment(.center)
                            Button("重试") { vm.refresh(fresh: true) }
                                .font(.footnote)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        Text("暂无数据，下拉重试")
                            .font(.footnote)
                            .foregroundColor(p.ink3)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
                .background(p.page)
                .navigationTitle(cityName)
                .navigationBarTitleDisplayMode(.inline)
            }
        }
    }

    private var cityName: String {
        vm.bundle?.location?.name
            ?? vm.cities.first { $0.key == vm.currentKey }?.name
            ?? "天气"
    }

    /// 预警条：最多 3 条，按发布时间由新到旧（对齐安卓 Home.kt）
    @ViewBuilder
    private func alertBars(_ b: WeatherBundle, _ p: Palette) -> some View {
        let alerts = (b.alerts ?? [])
            .sorted { lhs, rhs in
                let l = lhs.epochStart ?? 0, r = rhs.epochStart ?? 0
                return l != r ? l > r : (lhs.start ?? "") > (rhs.start ?? "")
            }
        ForEach(alerts.prefix(3)) { a in
            AlertBarView(alert: a, palette: p)
        }
    }

    @ViewBuilder
    private func header(_ b: WeatherBundle, _ cur: Current, _ p: Palette) -> some View {
        let temp = Units.shared.temp(cur.temp ?? 0)
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("\(Int(temp.rounded()))°")
                    .font(.system(size: 64, weight: .light))
                    .foregroundColor(p.ink)
                Text(cur.text ?? "")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundColor(p.ink)
            }
            HStack(spacing: 12) {
                if let today = b.daily?.list?.first {
                    Text("最低 \(Int((Units.shared.temp(today.min ?? 0)).rounded()))° / 最高 \(Int((Units.shared.temp(today.max ?? 0)).rounded()))°")
                }
                Text("体感 \(Int((Units.shared.temp(cur.feel ?? 0)).rounded()))°")
                Text("湿度 \(Int(cur.humidity ?? 0))%")
                if let dir = cur.windDir, !dir.isEmpty {
                    Text("\(dir) \(cur.windLevel ?? 0) 级")
                }
            }
            .font(.footnote)
            .foregroundColor(p.ink3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 16).fill(p.card))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(p.line, lineWidth: 1))
    }

    /// 未来 2 小时降水卡（三态文案逻辑对齐安卓 PrecipCard / precipTip）
    @ViewBuilder
    private func precipCard(_ b: WeatherBundle, _ p: Palette) -> some View {
        if let pr = b.precip {
            let win = precipWindow(pr)
            let nearby = (pr.ifPre ?? false) && win == nil
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(statusText(pr, nearby))
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(p.ink)
                    if pr.ifPre == true {
                        Text(pr.desc?.isEmpty == false ? pr.desc! : (nearby ? nearbyDesc(pr) : "未来两小时有降水"))
                            .font(.system(size: 12))
                            .foregroundColor(p.ink3)
                    } else if let pop = pr.pop {
                        Text("未来 2 小时降水概率 \(pop)%")
                            .font(.system(size: 12))
                            .foregroundColor(p.ink3)
                    }
                }
                if pr.ifPre == true {
                    Text(precipTip(pr, win))
                        .font(.footnote)
                        .foregroundColor(p.ink3)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(RoundedRectangle(cornerRadius: 16).fill(p.card))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(p.line, lineWidth: 1))
        }
    }

    // 与安卓 Home.kt 相同的三态逻辑
    private func statusText(_ pr: Precip, _ nearby: Bool) -> String {
        if nearby { return "附近有\(pr.type?.isEmpty == false ? pr.type! : "降水")" }
        if pr.ifPre == true { return pr.type?.isEmpty == false ? pr.type! : "有降水" }
        return "无降水"
    }

    private func precipWindow(_ pr: Precip) -> (start: Int, end: Int)? {
        let s = pr.series ?? []
        if s.isEmpty { return nil }
        guard let first = s.firstIndex(where: { $0 > 0 }) else { return nil }
        guard let last = s.lastIndex(where: { $0 > 0 }) else { return nil }
        return (first * (pr.interval ?? 6), (last + 1) * (pr.interval ?? 6))
    }

    private func nearbyDesc(_ pr: Precip) -> String {
        let kind = pr.type?.isEmpty == false ? pr.type! : "降水"
        let km = pr.nearest ?? 0
        if km <= 0 { return "附近正在下\(kind)" }
        let dir = compass(pr.dir ?? "")
        return dir.isEmpty
            ? "最近的\(kind)在约 \(String(format: "%.0f", km)) 公里外"
            : "最近的\(kind)在您\(dir)边约 \(String(format: "%.0f", km)) 公里外"
    }

    private func compass(_ d: String) -> String {
        switch d.trimmingCharacters(in: .whitespaces).uppercased() {
        case "N": return "北"; case "NE": return "东北"; case "E": return "东"; case "SE": return "东南"
        case "S": return "南"; case "SW": return "西南"; case "W": return "西"; case "NW": return "西北"
        default: return ""
        }
    }

    private func precipTip(_ pr: Precip, _ w: (start: Int, end: Int)?) -> String {
        let kind = pr.type?.isEmpty == false ? pr.type! : "降水"
        guard let w else { return "\(kind)区暂时不会移过来 · 出门带把伞更稳妥" }
        if w.start == 0 { return "正在下，预计 \(hmPlus(w.end)) 前后停 · 出门记得带伞" }
        if w.start <= 60 { return "约 \(w.start) 分钟后（\(hmPlus(w.start))）开始，\(hmPlus(w.end)) 前后停 · 建议带伞" }
        return "\(hmPlus(w.start)) 前后开始，\(hmPlus(w.end)) 前后停 · 出门先带把伞"
    }

    private func hmPlus(_ minutes: Int) -> String {
        let t = Calendar.current.date(byAdding: .minute, value: minutes, to: Date()) ?? Date()
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: t)
    }
}

// MARK: - 预警条

struct AlertBarView: View {
    let alert: Alert
    let palette: Palette

    var body: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 4)
                .fill(levelColor)
                .frame(width: 4, height: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(alert.title ?? "气象预警")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(palette.ink)
                Text(subtitle)
                    .font(.system(size: 10.5))
                    .foregroundColor(palette.ink3)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14).fill(palette.card))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(palette.line, lineWidth: 1))
    }

    private var levelColor: Color {
        switch (alert.level ?? "").lowercased() {
        case "red": return Color(hex: 0xC03A3A)
        case "orange": return Color(hex: 0xB94E22)
        case "yellow": return Color(hex: 0x8A6410)
        default: return Color(hex: 0x2F6DA8)
        }
    }

    private var subtitle: String {
        var s = "生效中"
        if let area = alert.areaNames?.first, !area.isEmpty { s += " · \(area)" }
        if let end = alert.end, !end.isEmpty { s += " · 至 \(short(end))" }
        return s
    }

    private func short(_ iso: String) -> String {
        guard iso.count >= 16 else { return iso }
        return "\(iso[iso.index(iso.startIndex, offsetBy: 5)..<iso.index(iso.startIndex, offsetBy: 10)]) \(iso[iso.index(iso.startIndex, offsetBy: 11)..<iso.index(iso.startIndex, offsetBy: 16)])"
    }
}

// MARK: - 城市页（M1 骨架，M2 全量还原）

struct CitiesView: View {
    @ObservedObject var vm: AppViewModel

    var body: some View {
        ThemedContent { p in
            List(vm.cities) { c in
                Button {
                    vm.select(c)
                } label: {
                    HStack {
                        Text(c.name).foregroundColor(p.ink)
                        Spacer()
                        if let b = vm.briefs[c.key] {
                            Text("\(Int((Units.shared.temp(b.temp ?? 0)).rounded()))° \(b.text ?? "")")
                                .font(.footnote)
                                .foregroundColor(p.ink3)
                        }
                    }
                }
            }
            .background(p.page)
            .scrollContentBackground(.hidden)
            .navigationTitle("城市")
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { vm.locate() } label: { Image(systemName: "location") }
            }
        }
    }
}

// MARK: - 设置页（M1 骨架：单位/主题/清缓存；Bark 分组 M3）

struct SettingsView: View {
    @ObservedObject var vm: AppViewModel
    @ObservedObject private var units = Units.shared

    var body: some View {
        ThemedContent { p in
            Form {
                Section("单位") {
                    Picker("温度单位", selection: Binding(get: { units.tempC }, set: { units.setTemp($0) })) {
                        Text("℃").tag(true)
                        Text("℉").tag(false)
                    }
                    Picker("风速单位", selection: Binding(get: { units.windMode }, set: { units.setWind($0) })) {
                        Text("km/h").tag("kmh")
                        Text("m/s").tag("ms")
                        Text("级").tag("level")
                    }
                }
                Section("显示") {
                    Picker("主题", selection: Binding(get: { vm.themePref }, set: { vm.setTheme($0) })) {
                        Text("自动").tag("auto")
                        Text("浅色").tag("light")
                        Text("深色").tag("dark")
                    }
                }
                Section("数据与关于") {
                    Button("清除本地缓存") { vm.clearCache() }
                        .foregroundColor(p.ink)
                    HStack {
                        Text("天气数据").foregroundColor(p.ink)
                        Spacer()
                        Text("华风爱科 · 中国气象局").font(.footnote).foregroundColor(p.ink3)
                    }
                }
            }
            .navigationTitle("设置")
        }
    }
}
