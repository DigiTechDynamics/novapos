// NovaPOS Widget Library (Production Grade)
// Package: com.digitaltechdynamics.novapos

// =====================================
// 🎯 OBJECTIVE
// =====================================
// Centralized reusable UI components
// Ensures consistency, scalability, and clean UI architecture

import 'package:flutter/material.dart';

// =====================================
// 🎨 THEME COLORS
// =====================================

class AppColors {
  static const primary = Color(0xFF00C896);
  static const background = Color(0xFF0B1E2D);
  static const surface = Color(0xFF1F2A37);
  static const textPrimary = Colors.white;
}

// =====================================
// 🔘 APP BUTTON
// =====================================

class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;

  const AppButton({required this.text, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        padding: EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      onPressed: onPressed,
      child: Text(text),
    );
  }
}

// =====================================
// 🧾 APP CARD
// =====================================

class AppCard extends StatelessWidget {
  final Widget child;

  const AppCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

// =====================================
// 📝 TEXT FIELD
// =====================================

class AppTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;

  const AppTextField({required this.controller, required this.hint});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

// =====================================
// 🛍️ PRODUCT CARD
// =====================================

class ProductCard extends StatelessWidget {
  final String name;
  final double price;

  const ProductCard({required this.name, required this.price});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(name, style: TextStyle(color: Colors.white)),
          SizedBox(height: 8),
          Text('\$${price.toStringAsFixed(2)}',
              style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

// =====================================
// 🧾 CART ITEM
// =====================================

class CartItemWidget extends StatelessWidget {
  final String name;
  final int qty;
  final VoidCallback onRemove;

  const CartItemWidget({
    required this.name,
    required this.qty,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(name),
      subtitle: Text('Qty: $qty'),
      trailing: IconButton(
        icon: Icon(Icons.delete),
        onPressed: onRemove,
      ),
    );
  }
}

// =====================================
// 💳 PAYMENT BUTTON
// =====================================

class PaymentButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const PaymentButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(child: Text(label)),
      ),
    );
  }
}

// =====================================
// 🚀 RESULT
// =====================================

// A reusable widget system that:
// - Keeps UI consistent
// - Speeds up development
// - Matches NovaPOS design system
