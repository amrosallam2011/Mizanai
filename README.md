# ميزان – Mizan: Family Wealth & Expense Engine

Flutter app (full Arabic RTL / English LTR, dark & light). Starts **empty** – you enter your own real data.

## What's inside
- **Accounts** with a bank picker for Yemeni banks (Yemen Kuwait Bank, Tadhamon, CAC, Kuraimi, Saba, Shamil, National Bank, …),
  exchange companies, mobile wallets and cash. Each account has its own currency: **YER / SAR / USD**.
- **Multi-currency ledger** – totals are converted with exchange rates you control in *Settings → Exchange rates*
  (Yemen has different rates in Aden and Sana'a, so there is no built-in "official" rate – set yours).
- Transactions, budgets, savings goals, debts, bills, assets, family sharing, financial calendar, cash management.
- **Saved on the device** (`shared_preferences`).
- **Biometric / device-credential lock** (fingerprint, face, or phone PIN) + optional app PIN.
- **Gemini advisor** (Settings → AI: paste a key from https://aistudio.google.com/apikey).
- **Receipt scanner** (camera/gallery → ML Kit OCR → review → ledger entry).
- **File backup / restore** (JSON) and **CSV import/export** through the system share sheet and file picker.

## Build
GitHub Actions → *Build Android APK* → artifact `mizan-apk`. The workflow generates the Android project and patches it
(INTERNET + USE_BIOMETRIC permissions, minSdk 24, FragmentActivity, AppCompat theme).

## Notes
- ML Kit text recognition reads Latin script; Arabic-only receipts need manual correction.
- Updating from v1.x wipes the old demo data (new storage key).
- API key and PIN are stored in app storage (not encrypted).
