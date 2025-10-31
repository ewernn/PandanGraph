# PandanGraph

A weekly activity visualization for [Pandan](https://sindresorhus.com/pandan) session data.

## Demo

[![Watch Demo](https://img.youtube.com/vi/02fCt62puvA/maxresdefault.jpg)](https://youtu.be/02fCt62puvA)

[▶️ Watch the demo on YouTube](https://youtu.be/02fCt62puvA)

---

## For Sindre: Quick Integration

**The key file:** `PandanGraph/WeeklyActivityChart.swift`

This is a **self-contained, single-file** SwiftUI component you can drop into Pandan.

### What's included in that one file:
- `DailyStats` struct (date, totalSeconds, sessionCount)
- `WeeklyStats` struct (7 days of stats + average)
- `WeeklyActivityChart` view (the actual chart)

### How to integrate:

1. Copy `WeeklyActivityChart.swift` into Pandan
2. Either:
   - **Option A:** Use the included `DailyStats` and `WeeklyStats` structs
   - **Option B:** Replace them with your existing session data models
3. Create a `WeeklyStats` from your session data
4. Display: `WeeklyActivityChart(weeklyStats: stats)`

### Features:
- ✅ Hover to see exact durations
- ✅ Dynamic Y-axis (scales to actual usage)
- ✅ Auto light/dark mode
- ✅ Clean, minimal design matching Pandan aesthetic
- ✅ Y-axis shows every 3 hours
- ✅ Range: 0 to min(max(3, maxDay+1), 24) hours

### Requirements:
- macOS 13.0+ (Swift Charts)
- No external dependencies

---

## Running the Demo App

### Open in Xcode:
```bash
open PandanGraph.xcodeproj
```

### Test it:
1. Build and run (Cmd+R)
2. Import your Pandan export (JSON or CSV)
3. See the weekly chart
4. Navigate weeks with arrows, drag, or trackpad scroll

### Project Structure:
```
PandanGraph/
├── WeeklyActivityChart.swift    ← THE KEY FILE (self-contained)
├── ContentView.swift             (demo app UI)
├── Session.swift                 (Pandan export parser)
├── SessionDataProcessor.swift    (groups sessions into weeks)
└── PandanGraphApp.swift         (app entry point)
```

## License

MIT
