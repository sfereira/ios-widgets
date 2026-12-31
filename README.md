# Offset

An iOS widget that shows the time in two cities.

![Offset in three sizes](docs/sizes.png)

Each half takes its colour from the light outside: day, the low sun around sunrise and sunset, or night. Between them two 24-hour tapes slide past one marker, like a slide rule. Where the marker sits is now, and what lines up on both tapes happens at the same moment.

- **Two cities** from a list of over 500, with search, or "Wherever I am", which follows your iPhone.
- **Yours**: rename a city ("Mum", "Office"), pick one of five palettes and one of four numeral styles, 12 or 24-hour.
- **Motion**: digits roll and the tapes slide every minute. Tap the tape right of the marker to look an hour ahead, left to look back. Tap the pill to return, or wait two minutes.
- Small, medium and large on the Home Screen, plus a Lock Screen size. Tinted and clear Home Screens and StandBy work too.

![The five palettes](docs/palettes.png)

## Put it on your iPhone

You need a Mac with Xcode 16 or later and an iPhone on iOS 17 or later. A free Apple ID is enough.

1. Open `Offset.xcodeproj`.
2. Select the project, then for **both** targets (Offset and OffsetWidget) open Signing & Capabilities and choose your team. If Xcode says the bundle identifier is taken, change `OFFSET_BUNDLE_ID` in the project's Build Settings. Both targets follow it.
3. Connect the iPhone, choose it at the top of the window and press Run. The first time, the phone asks you to turn on Developer Mode (Settings › Privacy & Security) and to trust your certificate (Settings › General › VPN & Device Management).
4. Open Offset once. Then touch and hold the Home Screen, tap Edit › Add Widget and search for Offset.
5. Touch and hold the widget and tap Edit Widget to choose the cities and the look.

With a free Apple ID the app stops opening after 7 days. Press Run again to renew it.

The app is the same clock full screen, where you drag to move through the day. Its cities are separate from the widget's.

## Code

| Folder | What it holds |
| --- | --- |
| `Shared/Core` | Cities, sun position, time formatting. No UI, tested with `swift test` |
| `Shared/Face` | The clock face, palettes and numerals, used by the app and the widget |
| `Widget` | Timeline, Edit Widget options, tap actions |
| `App` | The full-screen clock |
| `Tools/Snapshot.swift` | Draws the face to PNG on a Mac |
