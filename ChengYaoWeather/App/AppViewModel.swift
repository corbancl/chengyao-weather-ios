import Foundation
import SwiftUI
import WidgetKit
import CoreLocation

// 全局视图模型：与安卓 AppViewModel.kt 逐函数对应。
// 更新检查不做（iOS 经 UpKit 页面分发）；通知走 Bark 服务端推送（M3）。

@MainActor
final class AppViewModel: ObservableObject {

    @Published var cities: [City] = []
    @Published var currentKey: String = ""
    @Published var bundle: WeatherBundle?
    @Published var briefs: [String: Brief] = [:]
    @Published var loading: Bool = true
    @Published var error: String?

    @Published var themePref: String = "auto"

    @Published var busy: Bool = false
    @Published var message: String?

    // Bark 推送订阅（iOS 专属）
    @Published var barkKey: String
    @Published var barkServer: String
    @Published var barkDaily: Bool
    @Published var barkAlerts: Bool
    @Published var barkStatus: String?

    /// RootView 注入的 Tab 切换（首页 Hero 的「城市/设置」入口复用底部 Tab）
    var switchTab: ((MainTab) -> Void)?

    private var started = false
    /// 上次发起加载的时刻，用于「打开/切回前台」时去重
    private var lastLoadAt: TimeInterval = 0
    /// 正在进行的加载是否强制走网络
    private var inFlightFresh = false
    private let resumeDedupeMs: TimeInterval = 30

    /// 首帧直达主页：同步把城市与本地缓存读进来，避免闪「暂无数据」空态
    init() {
        barkKey = Prefs.barkKey()
        barkServer = Prefs.barkServer()
        barkDaily = Prefs.barkDaily()
        barkAlerts = Prefs.barkAlerts()

        let list = Prefs.cities()
        if !list.isEmpty {
            cities = list
            let k = Prefs.currentKey()
            currentKey = list.contains(where: { $0.key == k }) ? k : list[0].key
            if let cached = Repo.readCache(currentKey), cached.current != nil {
                bundle = cached
            }
        }
    }

    func start() {
        if started { return }
        started = true
        lastLoadAt = Date().timeIntervalSince1970
        cities = Prefs.cities()
        currentKey = Prefs.currentKey()
        themePref = Prefs.themeMode()

        if cities.isEmpty {
            Task { await bootstrapDefault() }
        } else {
            if currentKey.isEmpty || !cities.contains(where: { $0.key == currentKey }) {
                currentKey = cities[0].key
                Prefs.setCurrentKey(currentKey)
            }
            // 每次打开应用都拿最新数据：跳过本地缓存与服务端缓存，强制走网络
            refresh(fresh: true)
        }
    }

    /// 首次启动：立即用默认城市拉数据（首次联网请求发生在干净时机，避开定位弹窗；
    /// 国行 iOS 的「无线数据」弹窗撞上其他系统弹窗会被静默拒绝且不再重弹），定位转后台
    private func bootstrapDefault() async {
        loading = true
        let fallback = City(key: "101924", name: "北京", adm1: "北京市", lat: 39.919, lon: 116.413)
        cities = [fallback]
        Prefs.saveCities(cities)
        currentKey = fallback.key
        Prefs.setCurrentKey(fallback.key)
        // 不在这里置 loading=false：refresh 内部会立刻置 true，中间多一帧空态反而会闪
        refresh(fresh: true)
        // 后台定位：成功则加入定位城市并切换过去
        if Locator.statusUsable(CLLocationManager().authorizationStatus) {
            if let p = await Locator.current() {
                _ = await locateByCoord(lat: p.0, lon: p.1)
            }
        }
    }

    private func locateByCoord(lat: Double, lon: Double) async -> Bool {
        guard let b = try? await Repo.loadByCoord(lat: lat, lon: lon) else { return false }
        let key = b.key ?? ""
        if key.isEmpty { return false }
        let loc = b.location
        let city = City(key: key, name: loc?.name ?? "当前位置", adm1: loc?.adm1 ?? "", lat: lat, lon: lon, isGps: true)
        if let idx = cities.firstIndex(where: { $0.key == key }) {
            cities[idx] = city
        } else {
            cities.append(city)
        }
        Prefs.saveCities(cities)
        currentKey = key
        Prefs.setCurrentKey(key)
        bundle = b
        return true
    }

    func refresh(fresh: Bool = false) {
        let key = currentKey
        if key.isEmpty { return }
        lastLoadAt = Date().timeIntervalSince1970
        inFlightFresh = fresh
        Task {
            // loading 必须在读缓存之前就置位，否则读盘那几毫秒里界面仍是「无数据」空态
            loading = true
            error = nil
            // 冷启动先拿本地缓存把主页画出来，再在后台换最新数据
            if fresh && bundle == nil {
                let cached = Repo.readCache(key)
                if cached?.current != nil { bundle = cached }
            }
            let city = cities.first { $0.key == key }
            do {
                bundle = try await Repo.load(key: key, fresh: fresh, lat: city?.lat, lon: city?.lon)
            } catch {
                self.error = friendly(error)
            }
            loading = false
            inFlightFresh = false
            // 打开/刷新 App 即同步刷新桌面小组件（WidgetKit 预算外，最实用的及时性手段）
            WidgetCenter.shared.reloadAllTimelines()
            await loadBriefs()
        }
    }

    /// 回到前台时调用；每次回前台都拉最新数据，「刚发起过强制刷新」才跳过
    func onResumeRefresh() {
        if !started || currentKey.isEmpty { return }
        if loading && inFlightFresh { return }
        if Date().timeIntervalSince1970 - lastLoadAt < resumeDedupeMs { return }
        refresh(fresh: true)
    }

    private func friendly(_ t: Error) -> String {
        let m = t.localizedDescription
        if m.contains("appears to be offline") || m.contains("connection") || m.contains("internet") {
            return "网络不可用，请检查连接后下拉重试"
        }
        if m.lowercased().contains("timed out") || m.lowercased().contains("timeout") {
            return "请求超时，请稍后重试"
        }
        if m.isEmpty { return "加载失败，请稍后重试" }
        return "加载失败：\(m)"
    }

    private func loadBriefs() async {
        if cities.isEmpty { return }
        briefs = await Repo.brief(keys: cities.map { $0.key })
    }

    func select(_ city: City) {
        if city.key == currentKey && bundle != nil { return }
        currentKey = city.key
        Prefs.setCurrentKey(city.key)
        refresh()
        // 推送订阅绑定了城市：切换城市后重新登记，保持「仅推当前城市」语义
        reregisterBarkIfNeeded()
    }

    func addCity(_ name: String) {
        if name.trimmingCharacters(in: .whitespaces).isEmpty { return }
        Task {
            busy = true
            message = nil
            do {
                let loc = try await Api.locate(name)
                let key = loc.key ?? ""
                if key.isEmpty {
                    message = "未找到「\(name)」"
                } else if cities.contains(where: { $0.key == key }) {
                    message = "「\(loc.name ?? "")」已在列表中"
                } else {
                    let city = City(key: key, name: loc.name ?? name, adm1: loc.adm1 ?? "", lat: loc.lat ?? 0, lon: loc.lon ?? 0)
                    cities.append(city)
                    Prefs.saveCities(cities)
                    currentKey = city.key
                    Prefs.setCurrentKey(city.key)
                    message = "已添加 \(city.name)"
                    busy = false
                    refresh()
                    return
                }
            } catch {
                message = error.localizedDescription.isEmpty ? "查询失败" : error.localizedDescription
            }
            busy = false
        }
    }

    /// 把某个城市移到目标下标（定位城市固定在最前，不参与排序）
    func moveCityTo(key: String, index: Int) {
        guard let from = cities.firstIndex(where: { $0.key == key }), !cities[from].isGps else { return }
        let to = max(0, min(index, cities.count - 1))
        if to == from { return }
        var list = cities
        let item = list.remove(at: from)
        list.insert(item, at: to)
        cities = list
        Prefs.saveCities(cities)
    }

    func deleteCity(_ city: City) {
        cities.removeAll { $0.key == city.key }
        Prefs.saveCities(cities)
        Repo.pruneCache(keepKeys: Set(cities.map { $0.key }))
        if currentKey == city.key {
            currentKey = cities.first?.key ?? ""
            Prefs.setCurrentKey(currentKey)
            if currentKey.isEmpty {
                bundle = nil
            } else {
                refresh()
            }
        }
        message = "已删除 \(city.name)"
        reregisterBarkIfNeeded()
    }

    func locate() {
        Task {
            busy = true
            message = nil
            let status = CLLocationManager().authorizationStatus
            guard Locator.statusUsable(status) else {
                message = "缺少定位权限，请在系统设置中开启"
                busy = false
                return
            }
            guard let p = await Locator.current() else {
                message = "无法获取定位，请检查系统定位开关"
                busy = false
                return
            }
            let ok = await locateByCoord(lat: p.0, lon: p.1)
            if ok {
                message = "已定位到 \(cities.first { $0.key == currentKey }?.name ?? "当前位置")"
                await loadBriefs()
            } else {
                message = "定位解析失败"
            }
            busy = false
            reregisterBarkIfNeeded()
        }
    }

    func setTheme(_ mode: String) {
        themePref = mode
        Prefs.setThemeMode(mode)
    }

    func clearCache() {
        Repo.clearCache()
        message = "本地缓存已清除"
        refresh()
    }

    // MARK: - Bark 推送订阅

    func setBarkKey(_ v: String) {
        barkKey = v
        Prefs.setBarkKey(v)
        reregisterBarkIfNeeded()
    }

    func setBarkServer(_ v: String) {
        barkServer = v
        Prefs.setBarkServer(v)
        reregisterBarkIfNeeded()
    }

    /// 每日 07:00 提醒开关：开启前要求已填 Bark Key
    func setBarkDaily(_ on: Bool) {
        if on && barkKey.trimmingCharacters(in: .whitespaces).isEmpty {
            barkDaily = false
            Prefs.setBarkDaily(false)
            barkStatus = "请先填写推送 Key"
            return
        }
        barkDaily = on
        Prefs.setBarkDaily(on)
        syncBarkSubscription()
    }

    /// 灾害预警推送开关：开启前要求已填 Bark Key
    func setBarkAlerts(_ on: Bool) {
        if on && barkKey.trimmingCharacters(in: .whitespaces).isEmpty {
            barkAlerts = false
            Prefs.setBarkAlerts(false)
            barkStatus = "请先填写推送 Key"
            return
        }
        barkAlerts = on
        Prefs.setBarkAlerts(on)
        syncBarkSubscription()
    }

    /// 有任一开关开着且信息齐备 → 重新登记；两个都关 → 注销订阅
    private func reregisterBarkIfNeeded() {
        guard barkDaily || barkAlerts else { return }
        syncBarkSubscription()
    }

    private func syncBarkSubscription() {
        let key = barkKey.trimmingCharacters(in: .whitespaces)
        let server = barkServer.trimmingCharacters(in: .whitespaces)
        guard barkDaily || barkAlerts else {
            Task {
                let ok = await Bark.unregister(device: Prefs.barkDeviceId())
                barkStatus = ok ? "已关闭推送订阅" : "注销订阅失败，请稍后重试"
            }
            return
        }
        guard !key.isEmpty else {
            barkStatus = "请先填写推送 Key"
            return
        }
        let city = cities.first { $0.key == currentKey }
        Task {
            let err = await Bark.register(
                device: Prefs.barkDeviceId(),
                barkKey: key,
                server: server.isEmpty ? "api.day.app" : server,
                cityKey: currentKey,
                cityName: city?.name ?? "",
                daily: barkDaily,
                alerts: barkAlerts
            )
            barkStatus = err ?? "订阅成功，推送将发送到 Bark"
        }
    }
}
