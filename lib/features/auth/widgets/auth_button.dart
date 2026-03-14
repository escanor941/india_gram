import 'package:flutter/material.dart';
import '../../../core/theme/indiagram_theme.dart';
import '../../../core/animation/micro_animations.dart';

class AuthButton extends StatefulWidget {
  final String text;
  final VoidCallback onTap;
  final bool loading;

  const AuthButton({
    super.key,
    required this.text,
    required this.onTap,
    this.loading = false,
  });

  @override
  State<AuthButton> createState() => _AuthButtonState();
}

class _AuthButtonState extends State<AuthButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: GestureDetector(
        onTapDown: widget.loading ? null : (_) => setState(() => _pressed = true),
        onTapUp: widget.loading ? null : (_) => setState(() => _pressed = false),
        onTapCancel: widget.loading ? null : () => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: _pressed ? 0.98 : 1,
          duration: MicroAnimations.veryFast,
          curve: MicroAnimations.pulseCurve,
          child: ElevatedButton(
            onPressed: widget.loading ? null : widget.onTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: IndiagramTheme.saffron,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: AnimatedSwitcher(
              duration: MicroAnimations.veryFast,
              child: widget.loading
                  ? const SizedBox(
                      key: ValueKey('auth_loading'),
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: IndiagramTheme.neutralBlack,
                      ),
                    )
                  : Text(
                      widget.text,
                      key: const ValueKey('auth_text'),
                      style: const TextStyle(
                        color: IndiagramTheme.neutralBlack,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
