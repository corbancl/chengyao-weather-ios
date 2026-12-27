import Foundation

// 网络 + 磁盘缓存（离线可读上次成功的数据），与安卓 Repo.kt 逐函数对应

enum Repo {

    /// 客户端缓存有效期：10 分钟，仅用于「应用运行期间的普通加载」（如切换城市）。
    /// 打开应用 / 回到前台 / 下拉刷新都传 fresh=true 强制走网络。
    private static let CACHE_TTL_SECONDS: TimeInterval = 600

    private static var docsDir: URL {
        // App Group 共享容器：主应用写缓存，小组件直接读（无需快照同步）
        // containerURL 是 Apple 专有扩展：Windows 本地 typecheck 走 Documents 分支
        #if os(iOS)
        let fm = FileManager.default
        if let group = fm.containerURL(forSecurityApplicationGroupIdentifier: Prefs.appGroup) {
            let dir = group.appendingPathComponent("cache", isDirectory: true)
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
            return dir
        }
        return fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        #else
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        #endif
    }

    private static func cacheURL(_ key: String) -> URL {
        docsDir.appendingPathComponent("bundle_\(key).json")
    }

    static func load(key: String, fresh: Bool = false, lat: Double? = nil, lon: Double? = nil) async throws -> WeatherBundle {
        if !fresh {
            // 只有仍在有效期内的缓存才直接用；过期必须走网络
            let age = cacheAgeSeconds(key)
            if age >= 0 && age <= CACHE_TTL_SECONDS, let cached = readCache(key) {
                return cached
            }
        }
        do {
            let remote = try await Api.bundle(key: key, fresh: fresh, lat: lat, lon: lon)
            writeCache(key, remote)
            return remote
        } catch {
            // 网络失败时退回旧缓存，保证离线可读；没有缓存才把异常抛给界面
            if let cached = readCache(key) { return cached }
            throw error
        }
    }

    static func loadByCoord(lat: Double, lon: Double) async throws -> WeatherBundle {
        let remote = try await Api.bundleByCoord(lat: lat, lon: lon)
        let k = (remote.key?.isEmpty == false) ? remote.key! : "gps"
        writeCache(k, remote)
        return remote
    }

    static func brief(keys: [String]) async -> [String: Brief] {
        let list = await Api.brief(keys: keys)
        return Dictionary(uniqueKeysWithValues: list.compactMap { b in b.key.map { ($0, b) } })
    }

    /// 请求失败返回 nil（区别于「确实没有预警」的空列表），调用方据此跳过本轮，避免误清已通知集合
    static func alerts(key: String) async -> [Alert]? {
        try? await Api.alerts(key: key)
    }

    static func readCache(_ key: String) -> WeatherBundle? {
        guard let data = try? Data(contentsOf: cacheURL(key)) else { return nil }
        return try? JSONDecoder().decode(WeatherBundle.self, from: data)
    }

    static func cacheAgeSeconds(_ key: String) -> TimeInterval {
        let url = cacheURL(key)
        guard let attr = try? FileManager.default.attributesOfItem(atPath: url.path),
              let mtime = attr[.modificationDate] as? Date else { return -1 }
        return Date().timeIntervalSince(mtime)
    }

    private static func writeCache(_ key: String, _ data: WeatherBundle) {
        guard let encoded = try? JSONEncoder().encode(data) else { return }
        try? encoded.write(to: cacheURL(key), options: .atomic)
    }

    /// 小组件时间线刷新后写回共享缓存（主应用与小组件共用同一份）
    static func writeCachePublic(_ key: String, _ data: WeatherBundle) {
        writeCache(key, data)
    }

    /// 保存城市列表时同步清理已删除城市的缓存
    static func pruneCache(keepKeys: Set<String>) {
        guard let files = try? FileManager.default.contentsOfDirectory(at: docsDir, includingPropertiesForKeys: nil) else { return }
        for f in files where f.lastPathComponent.hasPrefix("bundle_") && f.lastPathComponent.hasSuffix(".json") {
            let k = f.lastPathComponent
                .replacingOccurrences(of: "bundle_", with: "")
                .replacingOccurrences(of: ".json", with: "")
            if !keepKeys.contains(k) { try? FileManager.default.removeItem(at: f) }
        }
    }

    /// 清除全部本地缓存（设置页「清除本地缓存」，保留城市与设置）
    static func clearCache() {
        guard let files = try? FileManager.default.contentsOfDirectory(at: docsDir, includingPropertiesForKeys: nil) else { return }
        for f in files where f.lastPathComponent.hasPrefix("bundle_") {
            try? FileManager.default.removeItem(at: f)
        }
    }
}
