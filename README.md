# Nocturne

A ride-booking app screen built with Flutter. It runs on Android, iOS and the web.

## Screenshots

<table>
<tr><td align="center" width="50%"><img src="docs/screenshots/01-cover.jpg" alt="Cover mockup"><br><sub>Cover mockup</sub></td><td align="center" width="50%"><img src="docs/screenshots/02-journey.jpg" alt="Journey mockup"><br><sub>Journey mockup</sub></td></tr>
<tr><td align="center" width="50%"><img src="docs/screenshots/03-choose-ride.jpg" alt="Choose your ride"><br><sub>Choose your ride</sub></td><td align="center" width="50%"><img src="docs/screenshots/04-driver-matching.jpg" alt="Driver matching"><br><sub>Driver matching</sub></td></tr>
<tr><td align="center" width="50%"><img src="docs/screenshots/05-trip-in-progress.jpg" alt="Trip in progress"><br><sub>Trip in progress</sub></td><td align="center" width="50%"><img src="docs/screenshots/06-arrival-rating.jpg" alt="Arrival and rating"><br><sub>Arrival and rating</sub></td></tr>
</table>

## What it does

Nocturne is a single-screen ride-booking demo. You pick a destination, choose a ride type, and watch a simulated trip play out on a dark map: matching, driver pickup, the ride itself, and a receipt with a star rating.

- Full-screen map with custom markers and a route that draws in step by step
- Bottom sheet that snaps to three heights, with Standard, Premium and XL ride choices, price and arrival time
- A journey flow with a cancel option before the trip starts
- Dark map style made with a colour matrix on standard map tiles, so no map API key is needed

## Built with

Flutter and Dart, `flutter_map` (OpenStreetMap tiles), `latlong2` and `flutter_animate`.

## Run it

```sh
flutter pub get
flutter run -d chrome
```

For a phone, use `flutter run` with a connected Android or iOS device. iOS builds need macOS and Xcode. The map tiles need an internet connection.

## Code layout

- `lib/map_screen.dart`: the map, markers, route and destination picker
- `lib/widgets/draggable_bottom_sheet.dart`: the snapping ride sheet
- `lib/widgets/trip_panel.dart`: driver and trip details
- `lib/models/ride_session.dart`: the journey state and its timers

## Notes

This is a portfolio demo. Routes, prices, drivers and card details are made-up sample data. The app never contacts a real service.

## Author

Built by [Uzair Bacha](https://github.com/bachauzair) at [Bemrix Digital](https://bemrixdigital.com/work).
