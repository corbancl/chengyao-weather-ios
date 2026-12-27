import SwiftUI

// 城市管理：搜索添加 / 定位分组 / 已添加（编辑态排序与删除）/ 热门城市。
// iOS 端排序删除用 List 原生编辑能力（onMove/onDelete），交互等价安卓长按拖动。

private let hotCities = ["北京", "上海", "广州", "深圳", "杭州",
                         "成都", "重庆", "西安", "武汉", "南京"]

struct CitiesScreen: View {
    @Environment(\.palette) private var c
    @ObservedObject var vm: AppViewModel
    @State private var q = ""
    @State private var editing = false

    var body: some View {
        listContent
            .background(c.page)
            .navigationTitle("城市")
            .navigationBarTitleDisplayMode(.large)
    }

    private var listContent: some View {
        List {
            searchSection
            if vm.cities.contains(where: { $0.isGps }) {
                Section("当前定位") {
                    ForEach(vm.cities.filter { $0.isGps }) { city in
                        cityRow(city, movable: false)
                    }
                }
            }
            Section {
                let manual = vm.cities.filter { !$0.isGps }
                if manual.isEmpty {
                    Text("还没有添加城市，搜索后点「添加」")
                        .font(.system(size: 11))
                        .foregroundColor(c.ink3)
                } else {
                    ForEach(manual) { city in
                        cityRow(city, movable: true)
                    }
                    .onMove { from, to in
                        // 定位城市固定在最前，只对非定位城市排序
                        var m = vm.cities.filter { !$0.isGps }
                        m.move(fromOffsets: from, toOffset: to)
                        var list = vm.cities.filter { $0.isGps }
                        list.append(contentsOf: m)
                        vm.cities = list
                        Prefs.saveCities(list)
                    }
                    .onDelete { idx in
                        let manual = vm.cities.filter { !$0.isGps }
                        for i in idx { vm.deleteCity(manual[i]) }
                    }
                }
            } header: {
                HStack {
                    Text("已添加")
                    Spacer()
                    if editing {
                        Button("完成") { editing = false }
                            .font(.system(size: 11))
                            .foregroundColor(c.brand)
                    } else {
                        Button("编辑") { editing = true }
                            .font(.system(size: 11))
                            .foregroundColor(c.brand)
                    }
                }
                .textCase(nil)
            }
            hotSection
            locateSection
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(c.page)
        .environment(\.editMode, .constant(editing ? .active : .inactive))
        .navigationTitle("城市")
        .navigationBarTitleDisplayMode(.large)
        .toolbarBackground(c.page, for: .navigationBar)
    }

    // MARK: - 搜索添加

    private var searchSection: some View {
        Section {
            HStack(spacing: 9) {
                searchGlyph(c.ink3, 15)
                TextField("搜索城市、区县或拼音", text: $q)
                    .font(.system(size: 13))
                    .foregroundColor(c.ink)
                    .submitLabel(.done)
                    .onSubmit { add() }
                if vm.busy {
                    ProgressView().frame(width: 14, height: 14)
                } else {
                    Button("添加") { add() }
                        .font(.system(size: 11))
                        .foregroundColor(c.brand)
                        .disabled(q.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .padding(.vertical, 4)
            if let msg = vm.message {
                Text(msg).font(.system(size: 10.5)).foregroundColor(c.ink3)
            }
        }
    }

    private func add() {
        let name = q.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        vm.addCity(name)
        q = ""
    }

    // MARK: - 城市行

    private func cityRow(_ city: City, movable: Bool) -> some View {
        let bf = vm.briefs[city.key]
        let selected = city.key == vm.currentKey
        return Button {
            if !editing { vm.select(city) }
        } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(city.name)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(c.ink)
                            .lineLimit(1)
                        if city.isGps {
                            Text("定位")
                                .font(.system(size: 9, weight: .medium))
                                .foregroundColor(c.brand)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(RoundedRectangle(cornerRadius: 4).fill(c.brandSoft))
                        }
                        if let aqiVal = bf?.aqi, bf?.ok == true, aqiVal > 0 {
                            let ac = aqiColor(aqiVal, c.good, Color(hex: 0xD9A32B), Color(hex: 0xE2803C), Color(hex: 0xD6554F))
                            Text("AQI \(aqiVal)")
                                .font(.system(size: 9, weight: .medium))
                                .foregroundColor(ac)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(RoundedRectangle(cornerRadius: 4).fill(ac.opacity(0.14)))
                        }
                        if selected {
                            Text("当前")
                                .font(.system(size: 9, weight: .medium))
                                .foregroundColor(c.brand)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(RoundedRectangle(cornerRadius: 4).fill(c.brandSoft))
                        }
                    }
                    Text(briefSub(city, bf))
                        .font(.system(size: 10.5))
                        .foregroundColor(c.ink3)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                if let bf, bf.ok == true {
                    Text(deg(bf.temp ?? 0))
                        .font(.system(size: 26, weight: .light))
                        .foregroundColor(c.ink)
                        .kerning(-1.0)
                    weatherGlyph(bf.icon ?? 0, bf.isDay == true, 26, c.ink, accent: c.brand)
                        .frame(width: 26)
                } else {
                    Text("—").font(.system(size: 20)).foregroundColor(c.ink3)
                }
            }
            .padding(.vertical, 2)
        }
        .buttonStyle(.plain)
        .disabled(movable && editing)
    }

    private func briefSub(_ city: City, _ bf: Brief?) -> String {
        if let bf, bf.ok == true {
            var s = ""
            if !city.adm1.isEmpty { s += city.adm1 + " · " }
            s += bf.text ?? ""
            s += " · 最高 \(deg(bf.today?.max ?? 0)) 最低 \(deg(bf.today?.min ?? 0))"
            return s
        }
        return city.adm1.isEmpty ? "—" : city.adm1
    }

    // MARK: - 热门城市

    private var hotSection: some View {
        Section("热门城市") {
            ForEach(Array(stride(from: 0, to: hotCities.count, by: 5)), id: \.self) { start in
                let names = Array(hotCities[start..<min(start + 5, hotCities.count)])
                HStack(spacing: 8) {
                    ForEach(names, id: \.self) { name in
                        let added = vm.cities.contains { $0.name == name }
                        Text(name)
                            .font(.system(size: 12, weight: added ? .medium : .regular))
                            .foregroundColor(added ? c.brand : c.ink2)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(added ? c.brandSoft : c.card)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(added ? .clear : c.line, lineWidth: 1)
                            )
                            .contentShape(Rectangle())
                            .onTapGesture {
                                if !added && !vm.busy { vm.addCity(name) }
                            }
                    }
                    ForEach(0..<max(0, 5 - names.count), id: \.self) { _ in
                        Spacer(minLength: 0)
                    }
                }
                .listRowInsets(EdgeInsets(top: 3, leading: 20, bottom: 3, trailing: 20))
            }
        }
    }

    // MARK: - 使用当前位置

    private var locateSection: some View {
        Section {
            Button {
                vm.locate()
            } label: {
                HStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(c.brandSoft)
                        .frame(width: 26, height: 26)
                        .overlay(pinGlyph(c.brand, 16))
                    VStack(alignment: .leading, spacing: 0) {
                        Text("使用当前位置")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(c.ink)
                        Text("按经纬度解析到区级")
                            .font(.system(size: 10.5))
                            .foregroundColor(c.ink3)
                            .padding(.top, 2)
                    }
                    Spacer(minLength: 0)
                    chevronRight(c.ink3, 12)
                }
                .padding(.vertical, 4)
            }
            .buttonStyle(.plain)
        }
    }
}
