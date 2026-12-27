import Foundation

// 显示层纯逻辑工具：与安卓 Common.kt / Icons.kt 顶层函数逐个对应。
// 只依赖 Foundation —— Windows 本地 typecheck 可全量验证。
// 单位偏好经 ShowUnits 全局镜像（由 Units/Widget 同步），接口形态与安卓全局函数一致。

/// 单位镜像：UI 层的 Units(Combine) 与 Widget 启动时都会同步到这里
enum ShowUnits {
    static var tempC: Bool = true
    static var windMode: String = "kmh" // kmh / ms / level
}

func f0(_ v: Double) -> String { String(Int(v.rounded())) }

func f1(_ v: Double) -> String { String(format: "%.1f", v) }

/// km/h → 蒲福风级 0..12（阈值与安卓 windLevel 一致：9.7km/h 记 2 级）
func windLevel(_ kmh: Double) -> Int {
    let t: [Double] = [1.0, 6.0, 12.0, 20.0, 29.0, 39.0, 50.0, 62.0, 75.0, 89.0, 103.0, 118.0]
    var lv = 0
    for i in 0..<t.count where kmh >= t[i] { lv = i + 1 }
    return lv
}

// ---------------- 单位显示（跟随设置） ----------------

func tempNum(_ c: Double) -> String { String(Int(ShowUnits.tempC ? c : c * 9.0 / 5.0 + 32.0)) }

/// 「-3°」
func deg(_ c: Double) -> String { "\(tempNum(c))°" }

/// 「22.5°」：体感、露点等需要一位小数的场合
func deg1(_ c: Double) -> String { String(format: "%.1f", ShowUnits.tempC ? c : c * 9.0 / 5.0 + 32.0) + "°" }

func windValue(_ kmh: Double) -> String {
    switch ShowUnits.windMode {
    case "ms": return f1(kmh / 3.6)
    case "level": return String(windLevel(kmh))
    default: return f0(kmh)
    }
}

func windUnitLabel() -> String {
    switch ShowUnits.windMode {
    case "ms": return "m/s"
    case "level": return "级"
    default: return "km/h"
    }
}

// ---------------- 时间格式化 ----------------

private func slice(_ s: String, _ a: Int, _ b: Int) -> String {
    guard s.count >= b else { return "" }
    let start = s.index(s.startIndex, offsetBy: a)
    let end = s.index(s.startIndex, offsetBy: b)
    return String(s[start..<end])
}

func hm(_ iso: String) -> String {
    (iso.count >= 16 && iso.contains("T")) ? slice(iso, 11, 16) : "--:--"
}

func md(_ iso: String) -> String {
    iso.count >= 10 ? slice(iso, 5, 7) + "-" + slice(iso, 8, 10) : ""
}

/// ISO 时刻 + N 分钟 → 「HH:mm」，用于分钟级降水的起止时间
func hmPlus(_ iso: String, _ minutes: Int) -> String {
    guard iso.count >= 16, iso.contains("T"),
          let h = Int(slice(iso, 11, 13)), let m = Int(slice(iso, 14, 16)) else { return "" }
    let t = ((h * 60 + m + minutes) % 1440 + 1440) % 1440
    return String(format: "%02d:%02d", t / 60, t % 60)
}

/// 兼容「16:52」与 ISO「2026-12-18T16:52」两种日出日落格式
func hmOrEmpty(_ v: String) -> String {
    if v.isEmpty { return "" }
    if v.count >= 16 && v.contains("T") { return slice(v, 11, 16) }
    if v.count == 5 && v[v.index(v.startIndex, offsetBy: 2)] == ":" { return v }
    return ""
}

func weekdayOf(_ iso: String) -> String {
    guard iso.count >= 10,
          let y = Int(slice(iso, 0, 4)),
          let m = Int(slice(iso, 5, 7)),
          let d = Int(slice(iso, 8, 10)) else { return "" }
    var comp = DateComponents()
    comp.year = y; comp.month = m; comp.day = d
    guard let date = Calendar.current.date(from: comp) else { return "" }
    let names = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
    let idx = Calendar.current.component(.weekday, from: date) - 1
    return names.indices.contains(idx) ? names[idx] : ""
}

// ---------------- AQI ----------------

func aqiLevel(_ index: Int) -> (String, String) {
    switch index {
    case ..<51: return ("优", "空气质量令人满意，基本无空气污染，对健康没有危害")
    case ..<101: return ("良", "空气质量可接受，某些污染物可能对极少数异常敏感人群健康有较弱影响")
    case ..<151: return ("轻度污染", "易感人群症状有轻度加剧，健康人群出现刺激症状")
    case ..<201: return ("中度污染", "进一步加剧易感人群症状，可能对健康人群心脏、呼吸系统有影响")
    case ..<301: return ("重度污染", "心脏病和肺病患者症状显著加剧，运动耐受力降低，健康人群普遍出现症状")
    default: return ("严重污染", "健康人群运动耐受力降低，有明显强烈症状，提前出现某些疾病")
    }
}

func numText(_ v: Double) -> String {
    v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v)
}

// ---------------- 生活指数 ----------------

/// 生活指数建议：接口只返回等级词（Category），没有正文。本地解读，非接口数据。
func lifeHint(_ id: Int, _ category: String) -> String {
    switch id {
    case 100:
        switch category {
        case "适宜": return "天气较好，适合户外晨练"
        case "较适宜": return "天气尚可，适宜户外晨练"
        case "较不宜": return "天气条件一般，建议减少晨练强度"
        case "不宜": return "天气不佳，建议改为室内运动"
        default: return ""
        }
    case 101:
        switch category {
        case "冬装": return "建议穿棉衣、羽绒服等冬季服装"
        case "春秋装": return "建议穿薄外套、开衫等春秋服装"
        case "夏装": return "建议穿短袖、薄衫等夏季服装"
        default: return "按当天气温合理增减衣物"
        }
    case 102:
        switch category {
        case "易发": return "昼夜温差大，注意保暖防感冒"
        case "较易发": return "温差较大，注意适时增减衣物"
        case "不易发": return "天气条件不易诱发感冒"
        default: return ""
        }
    case 103:
        switch category {
        case "舒适": return "温湿度适宜，体感舒适"
        case "较舒适": return "体感尚可，注意防风"
        case "较不舒适": return "体感偏冷或偏热，注意调节"
        case "不舒适": return "体感明显偏冷或偏热，注意防护"
        default: return ""
        }
    case 104:
        switch category {
        case "适宜": return "天气较好，适合擦洗汽车"
        case "较适宜": return "天气尚可，可以洗车"
        case "较不宜": return "可能有降水或扬尘，洗车需谨慎"
        case "不宜": return "有降水或大风，不建议洗车"
        default: return ""
        }
    case 106:
        switch category {
        case "很强": return "紫外线很强，务必涂抹高倍防晒"
        case "强": return "紫外线较强，注意防晒"
        case "中等": return "紫外线中等，外出建议防晒"
        case "弱", "很弱": return "紫外线较弱，无需特别防护"
        default: return ""
        }
    case 125:
        switch category {
        case "适宜": return "天气较好，适合户外运动"
        case "较适宜": return "天气尚可，适宜户外运动"
        case "较不宜": return "天气条件一般，建议减少户外运动"
        case "不宜": return "天气不佳，建议改为室内运动"
        default: return ""
        }
    case 127:
        switch category {
        case "极易发": return "过敏极易发生，外出做好防护"
        case "易发": return "过敏易发生，注意防护"
        case "较易发": return "较易发生过敏，敏感人群注意"
        case "不易发": return "过敏不易发生"
        default: return ""
        }
    default: return ""
    }
}

func indexIcon(_ id: Int) -> String {
    switch id {
    case 100: return "晨"
    case 101: return "衣"
    case 102: return "感"
    case 103: return "适"
    case 104: return "车"
    case 106: return "晒"
    case 125: return "动"
    case 127: return "敏"
    default: return "·"
    }
}

// ---------------- 防御指南（预警接口只给标记，正文按灾种内置） ----------------

func defenseGuide(_ type: String, _ title: String = "") -> [String] {
    let t = type + " " + title
    if t.contains("台风") {
        return ["关注气象部门发布的最新台风预报与预警信号",
                "关好门窗，收起阳台花盆、晾衣杆等易坠落物品",
                "尽量避免外出，远离广告牌、大树、临时搭建物与沿海堤岸",
                "海上船只回港避风，停止海上作业"]
    }
    if t.contains("暴雨") {
        return ["减少外出，避开下穿通道、地下车库等低洼易积水处",
                "切断低洼地带的室外电源，暂停户外作业",
                "驾车遇积水路段不要强行通过，涉水熄火后不要再次启动",
                "山区注意防范山洪、滑坡、泥石流等次生灾害"]
    }
    if t.contains("暴雪") {
        return ["减少外出，外出注意防滑，老人儿童尽量留在室内",
                "及时清扫屋顶、棚架积雪，加固易被压塌的临时建筑",
                "驾车减速慢行，必要时加装防滑链，避免急刹",
                "做好防寒保暖，注意供暖与用电安全"]
    }
    if t.contains("寒潮") {
        return ["及时添衣，重点关注老人、儿童与心脑血管疾病人群",
                "做好水管、水表、太阳能设施的防冻措施",
                "农业与畜牧业采取防寒防冻措施",
                "使用取暖设备时注意通风，防范一氧化碳中毒"]
    }
    if t.contains("大风") {
        return ["尽量减少外出，远离高空悬挂物、广告牌与临时搭建物",
                "关好门窗，加固围板、棚架，收好阳台物品",
                "海上作业与过往船只注意安全，及时回港避风",
                "注意防范火灾，避免在户外用火"]
    }
    if t.contains("沙尘") {
        return ["关闭门窗，外出佩戴口罩、护目镜，做好防风防沙准备",
                "减少户外活动，呼吸道疾病患者尽量留在室内",
                "驾车开启车灯、减速慢行，保持车距",
                "做好精密仪器的密封防尘"]
    }
    if t.contains("高温") {
        return ["避免午后高温时段户外活动，及时补充水分与电解质",
                "注意防暑降温，出现头晕、恶心等中暑症状立即到阴凉处休息",
                "户外作业缩短连续工作时间，做好防晒",
                "注意用电安全，防范因用电负荷过大引发火灾"]
    }
    if t.contains("干旱") {
        return ["节约用水，合理安排农业灌溉",
                "加强火源管理，严禁野外用火，防范森林草原火灾",
                "关注土壤墒情与作物长势，及时采取抗旱措施"]
    }
    if t.contains("雷电") {
        return ["尽量留在室内，关好门窗",
                "不在大树、电线杆、塔吊下避雨，远离金属物体与水面",
                "室内拔掉不必要的电器插头，避免使用有线电话",
                "户外无处躲避时，双脚并拢蹲下，降低身体高度"]
    }
    if t.contains("冰雹") {
        return ["留在室内，妥善保护车辆与易受损物品",
                "户外人员就近躲入坚固建筑物，不要在树下躲避",
                "农业采取覆盖、防雹网等防护措施",
                "注意防范冰雹伴随的雷电与大风"]
    }
    if t.contains("霜冻") || t.contains("低温") {
        return ["农业采取覆盖、熏烟、灌溉等防霜措施",
                "夜间注意保暖，关注作物与牲畜防冻",
                "驾车注意路面湿滑与结冰，减速慢行"]
    }
    if t.contains("大雾") {
        return ["减少外出，驾车开启雾灯、近光灯，减速慢行并保持车距",
                "机场、高速公路、轮渡可能临时管制，出行前确认路况",
                "呼吸道敏感人群减少户外活动，外出佩戴口罩"]
    }
    if t.contains("霾") {
        return ["减少户外活动与剧烈运动，外出佩戴口罩",
                "关闭门窗，有条件时使用空气净化设备",
                "儿童、老人及呼吸系统疾病患者加强健康监测"]
    }
    if t.contains("道路结冰") || t.contains("结冰") {
        return ["减少驾车出行，减速慢行，避免急加速、急刹车与急转弯",
                "行人穿防滑鞋，注意台阶与斜坡",
                "关注交通管制与封路信息，合理规划路线"]
    }
    if t.contains("森林") || t.contains("草原") {
        return ["严禁野外用火，不携带火种进入林区草原",
                "加强火源管控与巡查，发现火情立即拨打 12119",
                "林区居民做好防火隔离与应急准备"]
    }
    if t.contains("海浪") || t.contains("风暴潮") || t.contains("海冰") {
        return ["船只回港避风，海上作业人员撤离上岸",
                "远离海岸、堤坝、礁石等危险区域",
                "关注海洋预报与当地政府的疏散安排"]
    }
    return ["关注当地气象部门发布的最新预报与预警信号",
            "减少不必要的外出，注意人身安全",
            "做好防风、防雨、防寒等相应准备",
            "听从当地政府与应急部门的安排"]
}

// ---------------- 天气图标语义 ----------------

/// 华风爱科 WeatherIcon → 图形语义
enum GlyphKind {
    case sun, moon, cloud, overcast, rain, snow, thunder, fog, wind
}

func glyphKind(_ icon: Int, _ isDay: Bool) -> GlyphKind {
    switch icon {
    case 1, 2, 5, 6, 30, 31: return .sun
    case 33, 34, 35: return isDay ? .sun : .moon
    case 3, 4, 7, 36, 37: return .cloud
    case 8, 38: return .overcast
    case 11: return .fog
    case 12, 13, 14, 15, 16, 18, 20, 21, 39, 40: return .rain
    case 17, 19, 41, 42: return .thunder
    case 22, 23, 24, 25, 26, 29, 43, 44: return .snow
    case 32: return .wind
    default: return isDay ? .sun : .moon
    }
}

func isWet(_ kind: GlyphKind) -> Bool {
    kind == .rain || kind == .snow || kind == .thunder
}

// ---------------- 分钟级降水 ----------------

struct PrecipWindow {
    let start: Int
    let end: Int
}

/// 降水起止：相对发布时刻的分钟数，由 intensity 序列（每 interval 分钟一点）推算
func precipWindow(_ p: Precip) -> PrecipWindow? {
    let s = p.series ?? []
    guard p.ifPre == true, !s.isEmpty else { return nil }
    let step = max(p.interval ?? 6, 1)
    guard let first = s.firstIndex(where: { $0 > 0 }) else { return nil }
    let last = s.lastIndex(where: { $0 > 0 }) ?? first
    return PrecipWindow(start: first * step, end: (last + 1) * step)
}

/// 带伞提示 + 起止时刻；接口只给 Description，这里用序列补出具体时间
func precipTip(_ p: Precip, _ w: PrecipWindow?) -> String {
    let kind = (p.type?.isEmpty == false) ? p.type! : "降水"
    // 雨雪区在附近但不会移过来：方位距离在上一行 desc，这里不再重复
    guard let w = w else { return "\(kind)区暂时不会移过来 · 出门带把伞更稳妥" }
    let start = hmPlus(p.time ?? "", w.start)
    let end = hmPlus(p.time ?? "", w.end)
    if w.start == 0 { return "正在下，预计 \(end) 前后停 · 出门记得带伞" }
    if w.start <= 60 { return "约 \(w.start) 分钟后（\(start)）开始，\(end) 前后停 · 建议带伞" }
    return "\(start) 前后开始，\(end) 前后停 · 出门先带把伞"
}

/// 接口 Description 缺失时，用 NearestPre 的距离与方位补一句「最近的降水在您西南约 8 公里外」
func nearbyDesc(_ p: Precip) -> String {
    let kind = (p.type?.isEmpty == false) ? p.type! : "降水"
    let km = p.nearest ?? 0
    if km <= 0 { return "附近正在下\(kind)" }
    let dir = compass(p.dir ?? "")
    return dir.isEmpty
        ? "最近的\(kind)在约 \(kmText(km)) 公里外"
        : "最近的\(kind)在您\(dir)边约 \(kmText(km)) 公里外"
}

/// 接口 NearestPreDirection 是 N/NE/E… 这类罗盘缩写
func compass(_ d: String) -> String {
    switch d.trimmingCharacters(in: .whitespaces).uppercased() {
    case "N": return "北"
    case "NE": return "东北"
    case "E": return "东"
    case "SE": return "东南"
    case "S": return "南"
    case "SW": return "西南"
    case "W": return "西"
    case "NW": return "西北"
    default: return ""
    }
}

func kmText(_ km: Double) -> String {
    abs(km - km.rounded()) < 0.05 ? String(Int(km.rounded())) : String(format: "%.1f", km)
}

// ---------------- 日出日落进度 ----------------

/// 当前时刻在日出—日落之间的进度 0..1
func sunProgress(_ rise: String, _ set: String) -> Double {
    func toMin(_ v: String) -> Int {
        guard v.count >= 5, let h = Int(slice(v, 0, 2)), let m = Int(slice(v, 3, 5)) else { return -1 }
        return h * 60 + m
    }
    let r = toMin(rise), st = toMin(set)
    guard r >= 0, st > r else { return 0 }
    let now = Calendar.current.component(.hour, from: Date()) * 60
        + Calendar.current.component(.minute, from: Date())
    return min(max(Double(now - r) / Double(st - r), 0), 1)
}

// ---------------- 主题模式 ----------------

/// 外观：跟随天气时，夜间→深色，降水→雨雪深色，阴→中性浅色
func effectiveMode(_ b: WeatherBundle?, _ pref: String, _ systemDark: Bool) -> String {
    if pref == "light" { return "clear" }
    if pref == "dark" { return "night" }
    guard let cur = b?.current else { return systemDark ? "night" : "clear" }
    if cur.isDay != true { return "night" }
    switch glyphKind(cur.icon ?? 0, true) {
    case .rain, .snow, .thunder: return "rain"
    case .cloud, .overcast, .fog: return "cloud"
    default: return "clear"
    }
}
