# NovaPOS Unified Frontend Prompt (UI/UX + Implementation – Production Grade)

Package: com.digitaltechdynamics.novapos

---

## 🎯 OBJECTIVE

Build a **premium, production-ready Flutter frontend** that merges:

* UI/UX design system (visual + experience)
* Implementation architecture (Riverpod + Clean Architecture)

This prompt ensures:

* No mismatch between design and code
* No architectural violations
* Full alignment with backend and system rules

---

# 🧱 CORE ARCHITECTURE (NON-NEGOTIABLE)

Flow:

UI → Riverpod Provider → UseCase → Repository → DAO

Rules:

* No business logic in UI
* No direct database access
* UI is reactive only

---

# 🎨 DESIGN SYSTEM (VISUAL IDENTITY)

## Theme

* Dark mode (default)
* Light mode toggle

## Colors

* Primary: #00C896 (Emerald)
* Background Dark: #0B1E2D
* Surface: #1F2A37
* Text: High contrast

## Typography

* Clean modern font (Poppins / Inter)

## Style

* Luxury + Modern Tech
* Clean spacing (8px grid)
* Rounded corners (12–16px)

---

# 📱 SCREEN IMPLEMENTATION

---

## 🔐 1. LOGIN SCREEN

### UI

* Centered PIN dots
* Large numeric keypad
* Smooth animations

### Logic

* Input → authProvider → UseCase
* Invalid PIN → error animation
* Valid → navigate to POS

---

## 🛒 2. POS SCREEN (CORE ENGINE)

### Layout (Tablet-first)

[ Search + Categories ]
[ Product Grid ] [ Cart Panel ]

---

### 🔍 TOP BAR

UI:

* Rounded search field
* Barcode scan icon
* Category chips (scrollable)

Logic:

* Search → productProvider filter

---

### 🛍️ PRODUCT GRID

UI:

* Grid/list toggle
* Product cards

ProductCard:

* Name
* Price (bold)
* Stock badge (color-coded)

Interaction:

* Tap → QuantityModal
* Long press → quick add

---

### 🔢 QUANTITY MODAL

UI:

* Numeric input
* +/- buttons

Logic:

* Confirm → cartProvider.addItem()

---

### 🧾 CART PANEL

UI:

* Always visible (collapsible)

CartItem:

* Name
* Quantity controls
* Remove button

Summary:

* Subtotal
* VAT
* TOTAL (highlighted)

---

### 💳 PAYMENT FLOW

Step 1: Summary

* Items + totals

Step 2: Payment Selection

* Cash / EcoCash / Swipe

Step 3: Cash Entry

* Input amount
* Auto change

Logic:

* Trigger CreateSaleUseCase

---

### 🧾 RECEIPT FLOW

* Success animation
* Trigger PrinterService
* Option to reprint

---

## 📊 3. DASHBOARD

### Cashier

* Daily total

### Supervisor

* Revenue vs Profit
* Charts:

  * Line (trend)
  * Pie (payments)
  * Bar (top products)

---

## 📦 4. PRODUCTS SCREEN

* CRUD operations
* Category assignment
* Stock tracking

---

## 📈 5. REPORTS SCREEN

* Daily / Weekly / Monthly toggle
* Export options (PDF/Excel)

---

## ⚙️ 6. SETTINGS (SUPERVISOR)

* VAT %
* Business details
* User management

---

# 🧩 COMPONENT SYSTEM

Reusable:

* AppButton
* AppCard
* AppTextField
* ProductCard
* CartItem
* PaymentButton

---

# 🎞️ ANIMATIONS

* Add-to-cart animation
* Page transitions
* Button ripple
* Success feedback

---

# 📦 STATE MANAGEMENT (RIVERPOD)

Providers:

* authProvider
* productProvider
* cartProvider
* salesProvider

Rules:

* UI listens only
* Logic inside Notifiers

---

# ⚡ PERFORMANCE RULES

* Lazy load products
* Avoid rebuilds
* Use const widgets

---

# 📱 RESPONSIVENESS

Tablet:

* Full layout

Phone:

* Cart slides
* Grid adapts

---

# 🔥 UX TARGETS

* Checkout < 2 seconds
* Minimal taps
* No clutter

---

# 🚀 FINAL RESULT

A unified frontend that is:

* Visually premium
* Architecturally correct
* Fully implementable
* Ready for production


- check what you had implemented first and then continue