# 🛒 NovaPOS

A premium, tablet-first Point of Sale (POS) application built with Flutter. NovaPOS is designed for speed, clarity, and real retail usage, featuring a clean architecture and robust offline-first capabilities.

## ✨ Features

- **🔐 Secure Access**: PIN-based login with an animated numeric keypad and role-based access control (Cashier vs Supervisor).
- **📱 POS Core Engine**: Lightning-fast checkout process. Responsive tablet and phone layouts with category chips, product grids, and a persistent cart panel.
- **💳 Flexible Payments**: Handle multiple payment methods including Cash, EcoCash, and Swipe with automatic change calculation.
- **📈 Dashboard & Analytics**: Real-time sales data, daily totals for cashiers, and revenue/profit trend charts for supervisors.
- **📦 Inventory Management**: Full product CRUD operations, category assignments, and visual stock level indicators (Green/Yellow/Red).
- **🧾 Thermal Printing**: Native support for Bluetooth thermal printers to generate and automatically print physical receipts.
- **📊 Reporting**: Generate daily, weekly, and monthly reports with immediate device-level data access.
- **🔍 Barcode Scanning**: Integrated barcode scanner for rapid product tallying.

## 🛠️ Technology Stack

- **Framework**: [Flutter](https://flutter.dev/)
- **State Management**: [Riverpod](https://riverpod.dev/) (`flutter_riverpod`)
- **Local Database**: SQLite (`sqflite`)
- **Networking**: [Dio](https://pub.dev/packages/dio) (`dio`)
- **Hardware Integrations**: 
  - Bluetooth Printing (`blue_thermal_printer`)
  - Barcode Scanning (`mobile_scanner`)
- **Security**: Secure Storage (`flutter_secure_storage`)

## 🧱 Architecture

NovaPOS strictly follows Clean Architecture principles to ensure scalability and maintainability:

`UI` ➔ `Riverpod State (Notifiers)` ➔ `UseCases` ➔ `Repository` ➔ `DAO (Data Access Layer)`

- **UI**: Purely visual and reactive, containing zero business logic.
- **State**: Managed exclusively through Riverpod providers (`authProvider`, `productProvider`, `cartProvider`, `salesProvider`).
- **Data Layer**: Robust local database handling through DAOs.

## 🎨 Design System

- **Approach**: Premium, minimalist, tablet-first layout.
- **Theme**: Dark Mode Default (optimized for continuous retail environments).
- **Colors**:
  - Primary: `#00C896` (Mint Green)
  - Background Dark: `#0B1E2D`
  - Surface Dark: `#1F2A37`

## 🚀 Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (v3.7.0 or higher)
- Dart SDK
- Android Studio / VS Code with Flutter & Dart extensions
- A connected Android device or emulator (Tablet layout recommended for best experience)

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/DigiTechDynamics/novapos.git
   cd novapos-android
   ```

2. **Install Dependencies**
   ```bash
   flutter pub get
   ```

3. **Run the Application**
   ```bash
   flutter run
   ```

## 🤝 Contributing

Contributions, issues, and feature requests are welcome! Feel free to check the [issues page](https://github.com/DigiTechDynamics/novapos/issues).

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.
