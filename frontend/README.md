# SACA — Swin Smart Adaptive Clinical Assistant

A cross-platform (Windows + Android) Flutter medical triage questionnaire app
designed for the Jilkminggan Indigenous community in the Northern Territory, Australia.

## Features

- **Bilingual UI** — English and Kriol (Australian Indigenous Creole)
- **Accessible design** — Large touch targets (min 56dp), high contrast, minimum 14sp text
- **6-step triage questionnaire** — Problem → Duration → Pain Scale → Medicine → Body Map → Notes
- **Three input modes** — Voice (mock), Text, and Picture (mock)
- **Visual pain scale** — 10 numbered boxes with green→yellow→red gradient
- **Interactive body map** — CustomPainter human outline with tappable zones
- **Severity-based results** — Mild / Moderate / Severe with advice
- **Aboriginal dot art** — Decorative patterns drawn with CustomPainter

## Tech Stack

| Package              | Purpose                         |
| -------------------- | ------------------------------- |
| `flutter_riverpod`   | State management                |
| `go_router`          | Declarative navigation          |
| `google_fonts`       | Nunito typeface                 |
| `flutter_animate`    | Micro-animations                |
| `flutter_svg`        | SVG rendering (future use)      |
| `shared_preferences` | Persistent settings (future)    |
| `lottie`             | Lottie animations (future use)  |

## Getting Started

```bash
# Install dependencies
flutter pub get

# Run on Windows
flutter run -d windows

# Run on Android
flutter run -d <android-device-id>

# Build APK
flutter build apk --release
```

## Project Structure

```
lib/
├── main.dart                    # Entry point
├── app.dart                     # Root widget + GoRouter
├── core/
│   ├── theme/                   # Colors, typography, theme data
│   ├── constants/               # App & route constants
│   ├── utils/                   # Responsive helpers
│   └── widgets/                 # Reusable components
├── l10n/                        # Localisation (English + Kriol)
├── providers/                   # Riverpod state providers
└── features/
    ├── splash/                  # Splash screen
    ├── language/                # Language selection
    ├── home/                    # Home / input mode selection
    ├── questionnaire/           # Q1–Q6 + body map
    └── results/                 # Triage results + emergency
```

## Design Tokens

| Token        | Value                     |
| ------------ | ------------------------- |
| Primary      | `#C4572A` (ochre red)     |
| Secondary    | `#E8A838` (warm gold)     |
| Background   | `#FDF6EC` (warm cream)    |
| Text Primary | `#2C1810` (dark brown)    |
| Font         | Nunito (Google Fonts)     |
| Card Radius  | 16dp                      |
| Button Radius| 12dp                      |

## License

This project is for academic and community health purposes.
