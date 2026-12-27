import CoreLocation

// 系统定位：只取一次当前位置，不做持续定位。与安卓 Locator.kt 对应。

enum Locator {

    /// 定位权限状态是否可用（未决定时也算「可请求」）
    static func statusUsable(_ status: CLAuthorizationStatus) -> Bool {
        status == .notDetermined || status == .authorizedWhenInUse || status == .authorizedAlways
    }

    /// 存活会话：CLLocationManager 的 delegate 回调依赖实例存活与创建线程的 runloop
    private static var activeSession: (manager: CLLocationManager, delegate: OneShotDelegate)?

    /// 取一次当前位置；12 秒超时。MainActor 上创建/授权（CLLocationManager 要求），结果异步回传。
    @MainActor
    static func current() async -> (Double, Double)? {
        let manager = CLLocationManager()
        let delegate = OneShotDelegate()
        manager.delegate = delegate
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
        activeSession = (manager, delegate)
        defer { activeSession = nil }

        let r = await withTimeout(seconds: 12) {
            await withCheckedContinuation { (cont: CheckedContinuation<(Double, Double)?, Never>) in
                delegate.onResult = { lat, lon in
                    if let lat, let lon {
                        cont.resume(returning: (lat, lon))
                    } else {
                        cont.resume(returning: nil)
                    }
                }
                DispatchQueue.main.async { manager.requestLocation() }
            }
        }
        return r ?? nil
    }

    private static func withTimeout<R>(seconds: TimeInterval, _ op: @escaping @Sendable () async -> R) async -> R? {
        await withTaskGroup(of: R?.self) { group in
            group.addTask { await op() }
            group.addTask {
                try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                return nil
            }
            let first = await group.next()!
            group.cancelAll()
            return first
        }
    }
}

/// 一次性定位回调桥（CLLocationManagerDelegate 要求 NSObject）
private final class OneShotDelegate: NSObject, CLLocationManagerDelegate, @unchecked Sendable {

    var onResult: ((Double?, Double?) -> Void)?

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        onResult?(loc.coordinate.latitude, loc.coordinate.longitude)
        onResult = nil
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        onResult?(nil, nil)
        onResult = nil
    }
}
