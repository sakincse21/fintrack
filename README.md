<p align="center">
  <img src="assets/icon/app_icon.png" width="100" height="100" alt="FinTrack Logo" style="border-radius: 22px;" />
</p>

<h1 align="center">FinTrack</h1>

<p align="center">
  <b>Fast, local-first, privacy-focused personal finance, debt, and expense tracker for Android & iOS.</b>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-%2302569B.svg?style=for-the-badge&logo=Flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-%230175C2.svg?style=for-the-badge&logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/SQLite-Drift-003B57?style=for-the-badge&logo=sqlite&logoColor=white" alt="SQLite Drift" />
  <img src="https://img.shields.io/badge/State-Riverpod-blueviolet?style=for-the-badge" alt="Riverpod" />
  <img src="https://img.shields.io/badge/Privacy-100%25_Offline-success?style=for-the-badge" alt="Offline First" />
  <img src="https://img.shields.io/badge/Android-Home_Widget-brightgreen?style=for-the-badge&logo=android&logoColor=white" alt="Home Widget" />
  <img src="https://img.shields.io/badge/Tests-53%20Passing-brightgreen?style=for-the-badge" alt="Tests" />
  <img src="https://img.shields.io/badge/License-MIT-blue?style=for-the-badge" alt="MIT License" />
</p>

---

## 📱 App Showcase

<p align="center">
  <img src="screenshots/play_store/01_dashboard.png" width="31%" alt="FinTrack Smart Dashboard" />
  <img src="screenshots/play_store/02_quick_add.png" width="31%" alt="FinTrack Instant Quick Add" />
  <img src="screenshots/play_store/03_activity.png" width="31%" alt="FinTrack Activity History" />
</p>
<p align="center">
  <img src="screenshots/play_store/04_budgets.png" width="31%" alt="FinTrack Safe-to-Spend & Budgets" />
  <img src="screenshots/play_store/05_statistics.png" width="31%" alt="FinTrack Analytics & Insights" />
  <img src="screenshots/play_store/06_branding.png" width="31%" alt="FinTrack Brand & Identity" />
</p>

---

## 🌟 Exclusive & Standout Features

FinTrack is built from the ground up to eliminate the friction, privacy invasive trackers, and subscription paywalls found in conventional finance apps. Here are the standout features that set FinTrack apart:

### 🔘 1-Tap Android Home Screen Quick-Action Widget
- **Instant Launcher**: A sleek, 1-row compact Android widget with standalone action buttons for **Expense** (🔴), **Income** (🟢), and **Transfer** (🔵).
- **Zero Friction Logging**: Tapping any icon launches the app directly into the quick-add sheet with the corresponding transaction mode preselected.
- **Minimal Footprint**: Clean, icon-only aesthetic that integrates seamlessly with your home screen wallpaper without clutter.

### 🛡️ Safe-to-Spend Engine & Strict Mode
- **Daily Spending Guidance**: Dynamically calculates your safe daily spending allowance based on your remaining monthly budgets and the exact number of days left in the billing cycle.
- **Strict Safe-to-Spend Mode**: Automatically factors in monthly savings goal targets before computing your allowance, guaranteeing that you never spend money committed to your future.
- **Visual Health Status**: Instant color-coded badges indicating spending health (*Optimal*, *Moderate*, *Warning*, or *Depleted*).

### 💸 Inter-Account Transfers with Transfer Fee Support
- **Transfer Fee Deductions**: Accurately track transaction and service fees on bank wires, ATM withdrawals, and mobile banking cash-outs.
- **Atomic Double-Entry**: Deducts `Amount + Fee` from the source account while crediting the exact `Amount` to the destination account.
- **Transparent Breakdown**: Inspect fees in transaction detail receipts, filter reports, and export fee data directly in CSV and `.fintrack` backups.

### 🤝 Debt & Loan Manager ("People & Loans")
- **Dues Management**: Track both money you've **Lent** to others and money you've **Borrowed**.
- **Contact Integration**: Import names and phone numbers directly from your device contacts or add them manually.
- **Installment & Partial Payments**: Log multiple partial repayments with timestamps, notes, and origin accounts.
- **Auto-Settlement Engine**: Automatically marks loans as settled when the balance reaches zero.
- **Net Debt Position**: Instant summary banner showing what you are owed vs. what you owe.

### 🔁 Subscriptions Tracker & Unused Subscription Detector
- **Dedicated Subscriptions Hub**: Track all recurring commitments (Netflix, Spotify, gym memberships, utilities, rent).
- **Normalized Spend Projections**: Compares weekly, monthly, and annual subscription costs side-by-side.
- **Unused / Overdue Subscription Detector**: Proactively highlights subscriptions with overdue renewal cycles to pinpoint money leaks and forgotten auto-renewals.
- **1-Tap Settle**: Record payment and automatically advance the schedule to the next renewal date.

### 🪄 Natural Language & Voice Quick Entry (NLP)
- **Sub-3-Second Logging**: Simply type or speak phrases like *"Dinner $25 with card"*, *"Coffee 4.50"*, or *"Salary 5000"*.
- **Smart Entity Extraction**: Automatically extracts the transaction amount, infers the category, tags the note, and selects the appropriate account.

### 🔥 Daily Logging Streak & Milestone Gamification
- **Consistency Tracker**: Keep an active logging streak counter to foster long-term financial awareness.
- **Grace Misses & Freeze Protection**: Includes monthly grace miss allowances and streak freezes so an accidental missed day doesn't wipe out your progress.
- **Achievement Celebrations**: Unlock milestone badges for your first transaction, 7-day streak, 30-day streak, budget adherence, and debt-free achievements.

### 🔄 Atomic Multi-Table `.fintrack` Backup & External Wallet Importer
- **13 Database Tables Preserved**: Complete JSON backup containing Accounts, Categories, Transactions, Budgets, Goals, Merchant Rules, People, Loans, Loan Payments, Recurring Rules, Tags, Streaks, Milestones, and active Currency.
- **Atomic Rollback Guarantee**: All backup restores execute inside SQLite transactions (`db.transaction`) to prevent partial restores or database corruption.
- **External Wallet Migration**: Seamlessly import existing JSON backups from Cashew, Ivy Wallet, or Android Money Manager with automatic UUID mapping and multi-encoding detection (UTF-8, UTF-16 LE/BE with BOM, Latin-1).

---

## ✨ Complete Feature Breakdown

### ⚡ Instant Transaction Entry (Quick Add)
- **Pinned Numeric Keypad**: Full-size tactile numpad pinned to the bottom sheet with zero layout bouncing.
- **1-Tap Category Pills**: Horizontally scrollable row of categories with quick `+ Add New` category creation.
- **Merchant Rule Detection**: Automatically recognizes merchant names (e.g. *Starbucks*, *Walmart*) and auto-selects their corresponding category.
- **Receipt Attachments**: Capture and attach receipt photos directly to any transaction.
- **Exact Date & Time**: Captures both calendar date and precise timestamp (`h:mm a`).

### 📊 Intelligent Dashboard
- **Real-Time Net Worth**: Consolidated live balance across all cash, bank, card, and digital wallet accounts.
- **Privacy Mask Toggle (Eye Icon)**: Instantly mask sensitive balances (`$ ••••••`) for discreet viewing in public.
- **Monthly Cash Flow**: Side-by-side comparison of Income vs. Expenses with a net savings rate pill.
- **Category Donut Chart**: Top spending breakdown with interactive center totals.
- **Upcoming Bills**: Glance at upcoming bills and subscriptions due within the next 7 days.

### 📜 Activity History, Search & Ledger
- **Chronological Grouping**: Transactions grouped under sticky date headers (*Today*, *Yesterday*, or custom dates).
- **Debounced Search Bar**: Real-time filtering by note, merchant, or amount with 250ms debouncing.
- **Multi-Criteria Filtering**: Filter by specific account, transaction type, date range, or category.
- **Receipt Detail Modal**: View, edit, delete, or share stylized transaction receipts.
- **1-Tap Undo**: Accidental transaction deletions can be immediately undone via an in-app SnackBar action.
- **Real CSV Export**: Generates and shares standard `.csv` files (including the `Fee` column) through the native system share sheet.

### 🎯 Smart Budgeting & Limits
- **Category Ceilings**: Set custom spending limits across individual categories (Dining, Groceries, Shopping, etc.).
- **Dynamic Color Indicators**: Green (safe), Amber (approaching limit), and Red (exceeded) progress bars.
- **Budget Health Overview**: Real-time percentage indicator of total monthly spending.
- **Rollover Support**: Option to carry over unspent or overspent balances into subsequent months.

### 📈 Deep Analytics & Visual Reports (`fl_chart`)
- **Cash Flow Line Chart**: Smooth cubic bezier curves showing daily spending and income trends with touch tooltips.
- **Spending by Day-of-Week Bar Chart**: Analyze which days of the week (Monday through Sunday) have the highest expenditure.
- **Category Expense Donut Chart**: High-resolution interactive pie chart with proportional callouts.
- **Transfer Flow Filtering**: Toggle between Expense, Income, and Transfer cash movements.
- **Zero-Boundary Crash Protection**: Robust handling for freshly cleared storage or empty datasets.

### 🏦 Multi-Account & Net Worth Tracking
- **Diverse Account Types**: Support for Cash Wallets, Bank Accounts, Mobile Banking (bKash, Nagad, Venmo, PayPal), and Credit Cards.
- **Fast SQL Aggregations**: Computes live balances in SQLite with sub-millisecond query execution.
- **Custom Account Accents**: Choose custom icons, account types, and starting balances.

### 🎯 Savings Goals & Milestones
- **Target Tracking**: Define target amounts, target dates, and link savings goals to dedicated accounts.
- **Monthly Contribution Suggestions**: Dynamic calculator suggesting how much you need to save each month to hit your deadline.
- **Visual Progress Rings**: Track current savings progress toward your goal.

### 🏷️ Category Management & Transaction Reassignment
- **Full Customization**: Create, rename, customize icons, and recolor categories.
- **Safe Category Deletion**: If a category has linked transactions, FinTrack prompts you to reassign all linked records to another category before deleting, preventing broken history.

### 🎨 Tactile Minimal Aesthetics
- **Dual Theme Support**: Warm Cream Light theme and Paylix Obsidian Dark theme (optimized for OLED displays).
- **Minimal, Clean Iconography**: Built with Flutter's Material Rounded and Outlined icons—free of cluttered, noisy background containers.
- **Selective Flow Accents**: Soft, intentional color accents reserved exclusively for transaction types (Expenses, Income, Transfers) to maximize clarity.

### 🌐 Global Multi-Currency
- **30+ Supported Currencies**: Native symbols and number formatting for USD (`$`), EUR (`€`), GBP (`£`), BDT (`৳`), INR (`₹`), JPY (`¥`), CAD (`$`), AUD (`$`), and more.

---

## 🏗️ Architecture & Technology Stack

FinTrack follows a clean, feature-first modular architecture powered by Riverpod and Drift:

```
lib/
├── core/
│   ├── constants/       # Design tokens, default categories, and color palettes
│   ├── database/        # Drift SQLite schema, tables, indices, and DAOs
│   ├── providers/       # Global database and app state providers
│   ├── router/          # GoRouter shell route navigation
│   ├── services/        # Widget launch service, NLP input parser, notifications
│   ├── theme/           # Paylix obsidian dark & warm light themes
│   └── utils/           # Date, currency, CSV & .fintrack backup utilities
├── features/
│   ├── accounts/        # Account management & net worth
│   ├── budgets/         # Budget ceilings & Safe-to-Spend logic
│   ├── dashboard/       # Financial command center & summary cards
│   ├── goals/           # Savings goals & contribution recommendations
│   ├── loans/           # Dues & loans manager (lent/borrowed, payments)
│   ├── milestones/      # Habit milestones & celebratory dialogs
│   ├── navigation/      # Bottom navigation bar & persistent shell
│   ├── quick_add/       # Numeric keypad & quick transaction bottom sheet
│   ├── recurring/       # Scheduled recurring transaction engine
│   ├── reports/         # fl_chart analytics & category distributions
│   ├── settings/        # Preferences, backup export/restore, categories
│   ├── splash/          # Animated splash screen & pending widget launch
│   ├── streaks/         # Daily logging streak & grace miss tracking
│   ├── subscriptions/   # Subscription manager & unused subscription detector
│   └── transactions/    # Activity log, search, filters & receipt sharing
└── main.dart            # App entrypoint & ProviderScope initialization
```

### Core Libraries

| Package | Version | Purpose |
| :--- | :--- | :--- |
| **[Flutter](https://flutter.dev)** | `^3.13.0` | Cross-platform UI toolkit |
| **[flutter_riverpod](https://pub.dev/packages/flutter_riverpod)** | `^2.6.1` | Reactive, compile-safe state management |
| **[drift](https://pub.dev/packages/drift)** & **[drift_flutter](https://pub.dev/packages/drift_flutter)** | `^2.24.2` | Local SQLite database with reactive streams & migrations |
| **[go_router](https://pub.dev/packages/go_router)** | `^14.8.0` | Declarative routing with stateful shell support |
| **[fl_chart](https://pub.dev/packages/fl_chart)** | `^0.70.2` | Interactive financial charts (Line, Bar, and Donut) |
| **[google_fonts](https://pub.dev/packages/google_fonts)** | `^6.2.1` | Modern typography (Plus Jakarta Sans) |
| **[share_plus](https://pub.dev/packages/share_plus)** | `^10.1.4` | Native platform sharing for backup files & CSV receipts |
| **[file_picker](https://pub.dev/packages/file_picker)** | `^8.3.7` | Cross-platform `.fintrack` backup file selection |
| **[flutter_native_contact_picker](https://pub.dev/packages/flutter_native_contact_picker)** | `^0.0.12` | Native device contact picker for debt & loan entries |
| **[flutter_local_notifications](https://pub.dev/packages/flutter_local_notifications)** | `^18.0.1` | Local notifications for bill and debt due dates |

---

## 🚀 Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`>= 3.13.0`)
- [Dart SDK](https://dart.dev/get-dart) (`>= 3.1.0`)
- Android Studio / VS Code with Flutter extension
- Android SDK (API 21+) or Xcode (for iOS builds)

### Installation

1. **Clone the repository**:
   ```bash
   git clone https://github.com/sakincse21/FinTrack.git
   cd FinTrack
   ```

2. **Install dependencies**:
   ```bash
   flutter pub get
   ```

3. **Run code generation** (Drift database schema & DAOs):
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

4. **Run the application**:
   ```bash
   flutter run
   ```

---

## 🧪 Testing & Verification

FinTrack includes a comprehensive automated test suite consisting of **53 unit and widget tests** verifying data integrity, atomic database round-trips, chart boundary safety, and quick-add widget launch workflows.

Run all tests:
```bash
flutter test
```

Perform static analysis:
```bash
flutter analyze
```

---

## 🎨 Promotional Screenshot Generator

FinTrack includes an automated screenshot composition script that produces device-framed, Play Store-compliant listing graphics:

```bash
python3 scripts/generate_play_store_screenshots.py
```

Generated assets are output to `screenshots/play_store/` formatted in **1080 × 1920 (16:9 standard)** with titanium bezels, soft drop shadows, and ambient colored lighting.

---

## 🔒 Privacy Guarantee

FinTrack is engineered with a strict **local-first** philosophy:

- **100% Offline**: All your accounts, transactions, debts, and budgets live exclusively on your device.
- **Zero Telemetry or Trackers**: No third-party analytics, no advertising SDKs, and no tracking libraries.
- **No Account Required**: Never asks for an email, password, phone number, or login.
- **You Own Your Data**: Export your complete database at any time using `.fintrack` JSON or standard `.csv`.

---

## 📄 License

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.
