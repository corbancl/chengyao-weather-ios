import re, io, collections

def load(f):
    return io.open(f, encoding='utf-8').read()

theme = load('ChengYaoWeather/UI/Theme.swift')
vm_src = load('ChengYaoWeather/App/AppViewModel.swift')
prefs_src = load('ChengYaoWeather/Data/Prefs.swift')

# 1) Palette 结构体定义的成员
m = re.search(r'struct Palette\s*{(.*)', theme, re.S)
body = m.group(1)
# 截到 Palette 定义结束（粗略：遇到 "^}" 顶层）
pal_fields = set(re.findall(r'\n\s*(?:let|var|static\s+(?:let|var))\s+([A-Za-z_][A-Za-z0-9_]*)', body))

ui_files = ['ChengYaoWeather/UI/HomeView.swift', 'ChengYaoWeather/UI/DetailViews.swift',
            'ChengYaoWeather/UI/Components.swift', 'ChengYaoWeather/UI/CitiesView.swift',
            'ChengYaoWeather/UI/SettingsView.swift', 'ChengYaoWeather/UI/RootView.swift',
            'ChengYaoWeather/UI/Theme.swift']
print('== Palette fields used vs defined ==')
missing_pal = collections.defaultdict(list)
for f in ui_files:
    s = load(f)
    for mm in re.finditer(r'\bc\.([A-Za-z_][A-Za-z0-9_]*)', s):
        name = mm.group(1)
        if name not in pal_fields:
            ln = s[:mm.start()].count('\n') + 1
            missing_pal[name].append(f.split('/')[-1] + ':' + str(ln))
for k, v in sorted(missing_pal.items()):
    print('PALETTE MISSING:', k, '->', v[:8])
if not missing_pal:
    print('palette ok;', sorted(pal_fields))

# 2) vm. 成员访问 vs AppViewModel 定义
vm_fields = set(re.findall(r'\n\s*(?:@\w+\s+)*(?:private\s+)?(?:let|var|func)\s+([A-Za-z_][A-Za-z0-9_]*)', vm_src))
print('== VM members ==')
missing_vm = collections.defaultdict(list)
for f in ui_files + ['ChengYaoWeather/App/ChengYaoWeatherApp.swift']:
    s = load(f)
    for mm in re.finditer(r'\bvm\.([A-Za-z_][A-Za-z0-9_]*)', s):
        name = mm.group(1)
        if name not in vm_fields:
            ln = s[:mm.start()].count('\n') + 1
            missing_vm[name].append(f.split('/')[-1] + ':' + str(ln))
for k, v in sorted(missing_vm.items()):
    print('VM MISSING:', k, '->', v[:8])
if not missing_vm:
    print('vm ok;', sorted(vm_fields))

# 3) Prefs. 静态调用 vs Prefs 定义
prefs_funcs = set(re.findall(r'static\s+func\s+([A-Za-z_][A-Za-z0-9_]*)', prefs_src))
prefs_funcs |= set(re.findall(r'static\s+(?:let|var)\s+([A-Za-z_][A-Za-z0-9_]*)', prefs_src))
print('== Prefs members ==')
missing_pf = collections.defaultdict(list)
allf = ui_files + ['ChengYaoWeather/App/AppViewModel.swift', 'ChengYaoWeather/App/ChengYaoWeatherApp.swift', 'Widget/WeatherWidgets.swift', 'ChengYaoWeather/Data/Repo.swift']
for f in allf:
    s = load(f)
    for mm in re.finditer(r'\bPrefs\.([A-Za-z_][A-Za-z0-9_]*)', s):
        name = mm.group(1)
        if name not in prefs_funcs:
            ln = s[:mm.start()].count('\n') + 1
            missing_pf[name].append(f.split('/')[-1] + ':' + str(ln))
for k, v in sorted(missing_pf.items()):
    print('PREFS MISSING:', k, '->', v[:8])
if not missing_pf:
    print('prefs ok')
