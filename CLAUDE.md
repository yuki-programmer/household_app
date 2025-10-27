# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a household expense tracking Flutter application (家計簿アプリ) designed for Japanese users. The app allows users to input, track, and analyze their household expenses across predefined categories.

## Development Commands

### Run the application
```bash
flutter run
```

### Analyze code (lint and static analysis)
```bash
flutter analyze
```

### Run tests
```bash
flutter test
```

### Build for release
```bash
# Android
flutter build apk --release
flutter build appbundle --release

# iOS
flutter build ios --release

# Desktop platforms
flutter build linux --release
flutter build windows --release
flutter build macos --release
```

### Get dependencies
```bash
flutter pub get
```

### Clean build artifacts
```bash
flutter clean
```

## Architecture

### Database Layer
- **SQLite Database**: Uses `sqflite` for mobile platforms and `sqflite_common_ffi` for desktop (Linux/Windows/macOS)
- **Database Helper**: Singleton pattern implementation in `lib/services/database_helper.dart` handles all database operations
- **Database Path**: `household_app.db` stored in platform-specific databases directory
- **Schema**: Single `transactions` table with fields: id, amount, category, date, memo

### Data Model
- **Transaction Model** (`lib/models/transaction.dart`): Immutable data class representing expense transactions
- **Categories**: Fixed set of Japanese expense categories: 食費, 交通費, 娯楽, 日用品, その他
- **Date Handling**: Uses `intl` package with Japanese locale (`ja_JP`) for date formatting

### UI Architecture
- **Navigation**: Bottom navigation bar with 3 main screens (入力/履歴/統計)
- **Screen Structure**:
  - `HomeScreen`: Main container with BottomNavigationBar
  - `InputScreen`: Fully implemented expense input form with validation
  - `HistoryScreen`: Placeholder for transaction history (開発中)
  - `StatsScreen`: Placeholder for expense statistics (開発中)

### State Management
- Uses built-in Flutter StatefulWidget state management
- No external state management library (Provider, Bloc, etc.)

## Key Implementation Details

### Platform Support
- Mobile: Android, iOS
- Desktop: Linux, Windows, macOS (with sqflite_common_ffi)
- Web: Basic support included

### Database Initialization
- Desktop platforms require special FFI initialization in `DatabaseHelper._initDatabase()`
- Debug logging enabled for database operations
- Graceful error handling with try-catch blocks

### Form Validation
- Amount validation: Required, positive integer values only
- Date picker: Limited to past year, max current date
- Auto-validation mode: `onUserInteraction`

### Localization
- Japanese UI text and labels
- Date formatting uses Japanese locale
- Currency display with ¥ prefix

## Development Notes

### Dependencies
- Core: `sqflite`, `sqflite_common_ffi`, `path`, `intl`
- UI: `fl_chart` (for future statistics implementation)
- Testing: `flutter_test`, `flutter_lints`

### Code Style
- Follows `flutter_lints` rules from `analysis_options.yaml`
- Uses Material 3 design system
- Proper resource disposal in StatefulWidgets

### Incomplete Features
- History screen displays placeholder text
- Statistics screen displays placeholder text
- Widget test contains default counter test (needs updating for actual app functionality)