<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/logo-dark.png">
    <img src="docs/logo-light.png" width="140" alt="Eat Me First logo: a tomato with one slice pulled out">
  </picture>
  <h1>Eat Me First</h1>
  <p>An iPhone app that shows which food to eat first, before it goes to waste.</p>
</div>

<p align="center">
  <img src="docs/kitchen.png" width="240" alt="Kitchen screen with the most urgent food at the top">
  <img src="docs/sorted.png" width="240" alt="Kitchen screen in dark mode, sorted with healthy food first">
  <img src="docs/impact.png" width="240" alt="Impact screen showing how much food was eaten and wasted">
</p>

## Features

- **Most urgent first.** Food is grouped into Past Date, Eat First, This Week and Later.
- **Date scanning.** Point the camera at a package or choose a photo. If a date like 03/04 is unclear, the app offers both readings.
- **One tap to finish.** Mark food as eaten or wasted, with Undo.
- **Healthy, Everyday or Junk.** The type is suggested from the name, and you can sort or filter by it.
- **Widgets** for the Home Screen and Lock Screen.
- **Daily reminder**, only when something is due today or tomorrow.
- **Siri.** Say "Ask Eat Me First what to eat".
- **Light and dark**, with five accent colors and Liquid Glass.
- **Private.** Food and photos stay on the iPhone. There is no account and no server.

<p align="center">
  <img src="docs/widgets.png" width="640" alt="Widget designs in light and dark">
</p>

## Requirements

- iOS 26 or later
- Xcode 26 or later (developed with Xcode 27.3)
- A real iPhone for live camera scanning. The simulator can read dates from photos.

## Run it

1. Clone the repository and open `EatMeFirst.xcodeproj`.
2. Choose an iPhone simulator and press **Run**.

To run it on your own iPhone:

1. Select the **EatMeFirst** project, open **Build Settings**, and change `APP_BUNDLE_ID` to something unique. The app, widget and App Group all use it.
2. Under **Signing & Capabilities**, choose your team for both **EatMeFirst** and **EatMeFirstWidget**.
3. Connect your iPhone and press **Run**.

To see the app with sample food, add `-demoData` under **Product → Scheme → Edit Scheme → Run → Arguments**. Press **⌘U** to run the tests.

## Project layout

| Folder | What's inside |
| --- | --- |
| `EatMeFirst/` | The app: models, services, theme and screens |
| `EatMeFirstWidget/` | Home Screen and Lock Screen widgets |
| `Shared/` | Code used by both the app and the widgets |
| `EatMeFirstTests/` | Unit tests |
| `Config/` | Widget settings and App Group entitlement |

Built with SwiftUI, SwiftData, WidgetKit, Vision, VisionKit and App Intents.

## Good to know

Scanned dates and food types are suggestions. Always check the date on the package.

## License

[MIT](LICENSE)
