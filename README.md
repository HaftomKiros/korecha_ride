# Korecha Ride — Flutter Passenger App (Android & iOS)

Flutter implementation of the RIDE v1.0 passenger workflows (see
`../requirements.md`) with Korecha branding.

## What is included

- Splash, onboarding, phone + 6-digit OTP sign-in (OTP echoed in-app, as
  `OTP_ECHO` does in the requirements).
- Booking: OpenStreetMap map (`flutter_map`), pickup/destination selection,
  ride categories (Standard, Comfort, Taxi), fare estimate at 22 km/h,
  promo codes, driver note, payment method (cash, mobile money, card).
- Live trip: requested → searching → accepted → driver arriving → arrived
  → in progress → completed, with driver card, 4-digit trip PIN, share
  trip, cancel, and a moving driver marker.
- Trips: history list with status, payment method and receipt bottom sheet.
- Support: new case with urgent safety flag.
- Account: profile, emergency contact, appearance (system / light / dark)
  and language (English, አማርኛ, ትግርኛ).
- Korecha brand palette (gold `#F6B100`, deep green `#084F31`, leather
  brown `#8B3E1F`, charcoal `#0F1315`, light `#FAFAF8`), adaptive Android
  icon, iOS icon, and light/dark native splash from `Korecha_Brand_Assets`.

## Responsive design

Screens are phone-first and constrain content to a 480 dp reading column
on tablets; the shell, sheets and cards stretch fluidly for any Android or
iOS screen size.

## Data layer

`lib/data/ride_service.dart` is a mock that simulates the API lifecycle
with timers. When the real API spec (`api.md`) is available, replace it
with an HTTP implementation exposing the same members.

## Run

    flutter pub get
    flutter run                # device or emulator
    flutter test
    flutter build apk --release
    flutter build ios          # requires macOS + Xcode

## Notes

- Amharic and Tigrinya strings are a working draft; have a native speaker
  review `lib/core/l10n/strings.dart` before store release.
- The Android release APK is at `build/app/outputs/flutter-apk/app-release.apk`.
- iOS builds must be produced on a Mac; the `ios/` project is configured
  with the Korecha icon.
