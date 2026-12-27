import SwiftUI

// 根视图：三 Tab + 自绘底栏（与预览 .tabbar 同构）；详情页从首页 NavigationStack 推入。
// 主题模式 = 用户偏好 + 天气场景（effectiveMode），整个应用共享同一色板。

struct RootView: View {
    @StateObject private var vm = AppViewModel()
    @State private var tab: MainTab = .weather
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var systemScheme

    var body: some View {
        let mode = effectiveMode(vm.bundle, vm.themePref, systemScheme == .dark)
        return ThemeRoot(mode: mode) { p in
            ZStack(alignment: .bottom) {
                Group {
                    switch tab {
                    case .weather: HomeTab(vm: vm)
                    case .cities: NavigationStack { CitiesScreen(vm: vm) }
                    case .settings: NavigationStack { SettingsScreen(vm: vm) }
                    }
                }
                TabBarView(selection: tab) { tab = $0 }
            }
            .background(p.page)
        }
        .onAppear {
            vm.start()
            vm.switchTab = { tab = $0 }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active { vm.onResumeRefresh() }
        }
    }
}

// MARK: - 首页 Tab（详情页推入）

struct HomeTab: View {
    @ObservedObject var vm: AppViewModel
    @State private var navPath: [HomeRoute] = []

    enum HomeRoute: Hashable {
        case hourly, daily, aqi
        case alert(String)
    }

    var body: some View {
        NavigationStack(path: $navPath) {
            HomeScreen(
                vm: vm,
                onOpenHourly: { navPath.append(.hourly) },
                onOpenDaily: { navPath.append(.daily) },
                onOpenAqi: { navPath.append(.aqi) },
                onOpenAlert: { a in navPath.append(.alert(a.id ?? "")) }
            )
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: HomeRoute.self) { r in
                destination(r)
                    .toolbar(.hidden, for: .navigationBar)
            }
        }
    }

    @ViewBuilder
    private func destination(_ r: HomeRoute) -> some View {
        switch r {
        case .hourly:
            if let b = vm.bundle { HourlyDetailScreen(b: b) } else { EmptyView() }
        case .daily:
            if let b = vm.bundle { DailyDetailScreen(b: b) } else { EmptyView() }
        case .aqi:
            if let b = vm.bundle { AqiDetailScreen(b: b) } else { EmptyView() }
        case .alert(let id):
            let alerts = vm.bundle?.alerts ?? []
            let cur = alerts.first { $0.id == id }
            if let cur {
                AlertDetailScreen(initial: cur, siblings: alerts)
            } else {
                EmptyView()
            }
        }
    }
}