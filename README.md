# Mizan (ميزان) – Family Wealth & Expense Engine

Flutter app (Arabic RTL / English LTR, dark & light) with 14 screens: Dashboard, Accounts, Transactions,
Budgets, Savings goals, Debts, Bills, Assets & net worth, Family, Financial calendar, Backup & reports,
Cash management, AI advisor + OCR, Settings.

No third-party packages. Data is in-memory demo data (reset on restart).

## Run
```
flutter create --platforms=android,ios --org com.mizan --project-name mizan .
flutter pub get
flutter run
```

## APK via GitHub Actions
Push to `main` -> Actions -> "Build Android APK" -> download the `mizan-apk` artifact.

## Next steps
- Persist data (shared_preferences / drift / sqflite).
- Replace `AppState.advise()` with a Gemini/Claude API call.
- OCR: image_picker + google_mlkit_text_recognition in `_scan()` (screens3.dart).
