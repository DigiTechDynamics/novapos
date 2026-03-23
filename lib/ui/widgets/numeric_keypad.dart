import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class NumericKeypad extends StatelessWidget {
  final Function(String) onKeyPress;
  final VoidCallback onBackspace;

  const NumericKeypad({
    super.key,
    required this.onKeyPress,
    required this.onBackspace,
  });

  Widget _buildButton(String text) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Material(
        color: AppTheme.surface,
        shape: const CircleBorder(),
        clipBehavior: Clip.hardEdge,
        child: InkWell(
          onTap: () => onKeyPress(text),
          child: Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackspace() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.hardEdge,
        child: InkWell(
          onTap: onBackspace,
          child: Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            child: const Icon(
              Icons.backspace_outlined,
              size: 28,
              color: AppTheme.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: ['1', '2', '3'].map(_buildButton).toList(),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: ['4', '5', '6'].map(_buildButton).toList(),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: ['7', '8', '9'].map(_buildButton).toList(),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(width: 88), // Empty space for alignment
            _buildButton('0'),
            _buildBackspace(),
          ],
        ),
      ],
    );
  }
}
