# Mizan (ميزان) – Family Wealth & Expense Engine

Flutter app (Arabic RTL / English LTR, dark & light) with 14 screens: Dashboard, Accounts, Transactions,
Budgets, Savings goals, Debts, Bills, Assets & net worth, Family, Financial calendar, Backup & reports,
Cash management, AI advisor + receipt scanner, Settings.

## Features added in v1.1
- **Saved on device** – everything (ledger, settings) is stored with `shared_preferences` and survives restarts.
  Settings → *Clear all data* starts empty; *Restore demo data* reloads the sample family.
- **Gemini advisor** – Settings → AI → paste a key from https://aistudio.google.com/apikey (stored only on the device).
  The advisor receives a compact summary of the ledger (no name/email/phone/PIN/key); you can switch sharing off.
  Without a key the app falls back to the built-in rules advisor.
- **Receipt scanning** – AI tab → *Receipt scanner*: camera/gallery → ML Kit on-device OCR (Latin script) →
  merchant / total / date / category guess → review → ledger entry.
- **Files** – Backup tab: share/save the full JSON backup and CSV via the system share sheet; restore and CSV import
  open the system file picker. CSV import understands bank-style headers (date, description, amount, type, account, category).

## Build
`flutter create --platforms=android --org com.mizan --project-name mizan .` then add the INTERNET permission to
`android/app/src/main/AndroidManifest.xml`, set `minSdk 24`, and run `flutter build apk --release --no-shrink`.
The GitHub workflow does all of this automatically (Actions → *Build Android APK* → artifact `mizan-apk`).

## Notes
- ML Kit text recognition supports Latin script; Arabic-only receipts will need manual correction.
- API key and PIN are kept in app storage (not encrypted). Use `flutter_secure_storage` for stronger protection.
