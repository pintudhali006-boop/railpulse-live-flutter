# RailPulse Live (Flutter)

An independent **Flutter** live train tracking & radar map prototype inspired by RailRadar.

> **Note:** This app currently runs in **Built-in Live Simulation Mode** with real Indian Railways station coordinates (36 stations, 16 major trains) for instant preview. You can switch to a live REST API in **More → Data Source & API Settings**.
> Not affiliated with Indian Railways, CRIS, or IRCTC.

## Features
- **Interactive Radar Map:** `flutter_map` with 3 layers (*Dark Radar*, *Light Map*, *Offline Grid*), directional train markers color-coded by delay, category filter chips, route polylines, and expandable train sheet.
- **Live Train Status:** Search by 5-digit train number or name, recent searches, visual **Coach Position** strip, and live route timeline.
- **Live Station Board:** 36 major stations with **2h / 4h / 6h / 8h** arrival/departure windows, expected platform badges, and **Non-Stop Passing** toggle.
- **Planner & Settings:** Trains Between Stations finder (with swap), **“In Train?”** anonymous GPS toggle, and REST API configuration screen.

## Download APK
Go to the **Releases** tab on GitHub and download `app-release.apk` (`RailPulse Live`).

## Run Locally
```bash
flutter pub get
flutter run
flutter build apk --release
```
