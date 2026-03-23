# NovaPOS Frontend Prompt (Enhanced – Production Grade)

## Objective
Build a premium, tablet-first Flutter POS UI using Riverpod, following clean architecture and optimized for speed, clarity, and real retail usage.

---

## 🧱 Architecture Alignment

Follow strictly:

UI → Riverpod State → UseCases → Repository → DAO

NO business logic in UI.

---

## 📱 Screens to Implement

### 1. Login Screen (PIN आधारित)
- Numeric keypad (large touch targets)
- Animated PIN input
- Error feedback (shake animation)
- Display cashier name after login

---

### 2. POS Screen (CORE ENGINE)

## Layout (Tablet First)

Top Section:
- Search bar (rounded, full width)
- Barcode scan icon
- Category chips (horizontal scroll)

Main Section:
- Left: Product Grid
- Right: Cart Panel (collapsible)

---

## 🛍️ Product Grid

- Grid view (responsive columns)
- Toggle: Grid ↔ List

### Product Card:
- Name
- Price (bold)
- Stock badge:
  - Green (in stock)
  - Yellow (low)
  - Red (out)

### Interaction:
- Tap → Quantity modal
- Long press → quick add

---

## 🔢 Quantity Modal

- Numeric input
- +/- buttons
- Confirm button
- Smooth animation

---

## 🧾 Cart Panel

Always visible, collapsible.

### Features:
- List of items
- Quantity controls
- Remove item

### Bottom Summary:
- Subtotal
- VAT
- TOTAL (highlighted)

### CTA:
- Proceed to Payment

---

## 💳 Payment Flow

Step 1: Summary Screen
- Items
- Total
- Confirm

Step 2: Payment Method
- Cash
- EcoCash
- Swipe

Step 3: Cash Input
- Enter amount
- Show change automatically

---

## 🧾 Receipt Feedback

After sale:
- Success animation
- Auto print trigger
- Option to reprint

---

### 3. Dashboard

## Cashier View:
- Daily total
- Minimal stats

## Supervisor View:
- Revenue vs Profit
- Charts:
  - Line (trend)
  - Pie (payments)
  - Bar (products)

---

### 4. Products Screen
- CRUD operations
- Category assignment
- Stock management

---

### 5. Reports Screen
- Daily / Weekly / Monthly toggle
- Export buttons (PDF / Excel)

---

### 6. Settings (Supervisor Only)
- VAT %
- Business info
- Manage users

---

## 🎨 Design System

### Theme
- Dark (default) + Light

### Colors
- Primary: #00C896
- Background Dark: #0B1E2D
- Surface: #1F2A37

---

## 🧩 Reusable Components

- AppButton
- AppCard
- AppTextField
- ProductCard
- CartItem
- PaymentButton

---

## 🎞️ Animations

- Add-to-cart animation
- Page transitions (fade + slide)
- Button ripple
- Success checkmark

---

## 📦 State Management (Riverpod)

Providers:
- authProvider
- productProvider
- cartProvider
- salesProvider

Rules:
- UI listens only
- Logic inside Notifiers

---

## ⚡ Performance

- Lazy loading products
- Avoid unnecessary rebuilds
- Use const widgets where possible

---

## 📱 Responsiveness

Tablet:
- Full layout

Phone:
- Cart becomes slide panel
- Adjust grid columns

---

## 🔥 UX Goals

- Checkout under 2 seconds
- Minimal taps
- Clear visual hierarchy
- No clutter

---

## 🚀 Deliverables

- Fully working UI screens
- Connected to Riverpod
- Ready to plug into backend
