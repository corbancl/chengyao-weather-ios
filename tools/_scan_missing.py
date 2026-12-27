import re, io, collections

files = ['ChengYaoWeather/UI/HomeView.swift', 'ChengYaoWeather/UI/DetailViews.swift',
         'ChengYaoWeather/UI/Components.swift', 'ChengYaoWeather/UI/CitiesView.swift',
         'ChengYaoWeather/UI/SettingsView.swift', 'ChengYaoWeather/UI/RootView.swift',
         'ChengYaoWeather/UI/Glyphs.swift', 'ChengYaoWeather/UI/ColorHex.swift',
         'ChengYaoWeather/UI/Theme.swift', 'ChengYaoWeather/App/AppViewModel.swift',
         'ChengYaoWeather/App/ChengYaoWeatherApp.swift', 'Widget/WeatherWidgets.swift',
         'ChengYaoWeather/Data/Models.swift', 'ChengYaoWeather/Data/Api.swift',
         'ChengYaoWeather/Data/Repo.swift', 'ChengYaoWeather/Data/Prefs.swift',
         'ChengYaoWeather/Data/Format.swift', 'ChengYaoWeather/Data/Bark.swift']

defs = {}
srcs = {}
for f in files:
    s = io.open(f, encoding='utf-8').read()
    srcs[f] = s
    names = re.findall(r'(?:^|\n)\s*(?:@\w+\s+)*(?:private\s+|public\s+|internal\s+)?(?:struct|class|enum|extension|func|let|var)\s+([A-Za-z_][A-Za-z0-9_]*)', s)
    names += re.findall(r'\n(?:private\s+)?let\s+([A-Za-z_][A-Za-z0-9_]*)\s*[:=]', s)
    defs[f] = set(names)

allnames = set()
for v in defs.values():
    allnames |= v

builtin = set(('self super if else for while switch return guard let var func struct class enum extension import some in where and or not true false nil case default break continue defer do try catch throw async await repeat each min max abs sqrt sin cos pow print round CGFloat String Int Double Bool Date UUID isEmpty count map filter append add remove').split())

suspects = collections.defaultdict(list)
for f in ['ChengYaoWeather/UI/HomeView.swift', 'ChengYaoWeather/UI/DetailViews.swift', 'Widget/WeatherWidgets.swift']:
    s = srcs[f]
    for m in re.finditer(r'\b([a-z][A-Za-z0-9_]{3,30})\s*\(', s):
        name = m.group(1)
        if name in builtin or name in allnames:
            continue
        suspects[name].append(f.split('/')[-1] + ':' + str(s[:m.start()].count('\n') + 1))

for k, v in sorted(suspects.items()):
    print('MISSING?', k, '->', v[:6])
