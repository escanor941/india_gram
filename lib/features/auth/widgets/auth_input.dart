import 'package:flutter/material.dart';
import '../../../core/theme/indiagram_theme.dart';

class AuthInput extends StatelessWidget {
  final String hint;
  final TextEditingController controller;
  final bool obscure;

  const AuthInput({
    super.key,
    required this.hint,
    required this.controller,
    this.obscure = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: IndiagramTheme.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: IndiagramTheme.neutralBlack.withValues(alpha: 0.3),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        style: const TextStyle(color: IndiagramTheme.textMain),
        decoration: const InputDecoration(
          border: InputBorder.none,
          contentPadding: EdgeInsets.all(16),
        ).copyWith(
          hintText: hint,
          hintStyle: const TextStyle(
            color: IndiagramTheme.textSoft,
          ),
        ),
      ),
    );
  }
}
