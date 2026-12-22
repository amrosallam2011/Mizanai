# ميزان – Mizan: Family Wealth & Expense Engine

Flutter app (full Arabic RTL / English LTR, dark & light). Starts **empty** – you enter your own real data.

## Repository layout
```
lib/
  main.dart          app shell, tabs, header, biometric / PIN lock screen
  core.dart          data models, ledger engine, multi-currency, persistence, backup/CSV, offline advisor
  widgets.dart       shared UI (cards, forms, date picker, charts)
  actions.dart       add/edit forms (accounts + Yemeni bank picker, transactions, transfers, cash, payments)
  integrations.dart  Gemini, ML Kit receipt OCR, file share/pick, biometrics
  screens1.dart      Dashboard, Accounts, Transactions
  screens2.dart      Budgets, Goals, Debts, Bills, Assets
  screens3.dart      Family, Calendar, Backup & reports, Cash, AI advisor, Settings
pubspec.yaml
.github/workflows/build-apk.yml   builds the Android APK
```
The `android/` folder is **not** committed: the workflow generates it with `flutter create` and patches it
(INTERNET + USE_BIOMETRIC permissions, minSdk 24, FragmentActivity, AppCompat theme).

## Run locally
```
flutter create --platforms=android --org com.mizan --project-name mizan .
# then apply the same Android patches as in .github/workflows/build-apk.yml
flutter pub get
flutter run
```

## Get the APK
GitHub → Actions → *Build Android APK* → open the latest green run → download artifact `mizan-apk`.

## Features
- Accounts at Yemeni banks (bank picker), exchange companies, e-wallets, cash – each in YER / SAR / USD.
- Exchange rates you control (Settings), ledger currency + dashboard display currency.
- Transactions, budgets, savings goals, debts, bills, assets, family sharing, financial calendar, cash management.
- Saved on the device; JSON backup/restore and CSV import/export via the system share sheet / file picker.
- Biometric or device-credential lock, optional app PIN.
- Gemini advisor (key in Settings → AI) and receipt scanner (ML Kit, Latin text).

## Notes
- API key and PIN are stored unencrypted in app storage.
- Each CI build uses a new debug signing key: uninstall the previous APK before installing a new one.
