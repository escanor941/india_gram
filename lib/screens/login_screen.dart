import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/theme/indiagram_theme.dart';
import '../features/auth/widgets/auth_button.dart';
import '../features/auth/widgets/auth_input.dart';
import '../features/auth/widgets/auth_layout.dart';
import 'otp_verify_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  bool _isLoading = false;
  bool _isSignUp = false;

  void _showSnackBar(
    String message, {
    Duration duration = const Duration(seconds: 2),
  }) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: duration,
        ),
      );
  }

  String _mapOtpError(Object error) {
    final message = error.toString().toLowerCase();

    if (message.contains('failed to fetch') ||
        message.contains('authretryablefetchexception') ||
        message.contains('clientexception')) {
      return 'Network blocked OTP request. Check DNS/ISP, disable blocker/VPN, or try another network.';
    }

    if (message.contains('phone provider is disabled') ||
        message.contains('phone logins are disabled')) {
      return 'Phone OTP is disabled in Supabase Auth settings.';
    }

    return 'Error sending OTP. Please try again.';
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    final phone = _phoneController.text.trim();
    
    // Validate phone format
    if (phone.isEmpty) {
      _showSnackBar('Enter your phone number');
      return;
    }

    // Convert to E.164 format if needed
    String formattedPhone = phone;
    if (!phone.startsWith('+')) {
      // Assume India +91 if not starting with +
      if (phone.length == 10) {
        formattedPhone = '+91$phone';
      } else {
        _showSnackBar('Enter valid phone: +91XXXXXXXXXX or 10 digits');
        return;
      }
    }

    setState(() => _isLoading = true);
    try {
      await Supabase.instance.client.auth.signInWithOtp(
        phone: formattedPhone,
      );

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OtpVerifyPage(phone: formattedPhone),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showSnackBar(_mapOtpError(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _toggleMode(bool signUp) {
    setState(() {
      _isSignUp = signUp;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'Welcome back',
      subtitle: 'Continue with phone OTP',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Image.asset(
              'assets/logos/login_logo.png',
              height: 120,
              width: 120,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _isLoading ? null : () => _toggleMode(false),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: _isSignUp
                          ? IndiagramTheme.textSoft
                          : IndiagramTheme.saffron,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text(
                    'Login',
                    style: TextStyle(
                      color: _isSignUp
                          ? IndiagramTheme.textSoft
                          : IndiagramTheme.textMain,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  onPressed: _isLoading ? null : () => _toggleMode(true),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: _isSignUp
                          ? IndiagramTheme.saffron
                          : IndiagramTheme.textSoft,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text(
                    'Sign up',
                    style: TextStyle(
                      color: _isSignUp
                          ? IndiagramTheme.textMain
                          : IndiagramTheme.textSoft,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          AuthInput(
            hint: '+91 or 10-digit number',
            controller: _phoneController,
          ),
          const SizedBox(height: 8),
          AuthButton(
            text: _isSignUp ? 'Send OTP to Sign up' : 'Send OTP to Login',
            loading: _isLoading,
            onTap: _sendOtp,
          ),
          const SizedBox(height: 8),
          Text(
            _isSignUp
                ? 'A new account will be created with this number.'
                : 'We will send a one-time code to verify your number.',
            style: const TextStyle(
              color: IndiagramTheme.textSoft,
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
