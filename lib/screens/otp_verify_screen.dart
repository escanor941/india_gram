import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';
import '../core/theme/indiagram_theme.dart';
import '../core/animation/micro_animations.dart';
import '../utils/constants.dart';
import 'profile_setup_screen.dart';
import 'main_screen.dart';

class OtpVerifyPage extends StatefulWidget {
  final String phone;
  const OtpVerifyPage({super.key, required this.phone});

  @override
  State<OtpVerifyPage> createState() => _OtpVerifyPageState();
}

class _OtpVerifyPageState extends State<OtpVerifyPage> {
  final _otpController = TextEditingController();
  bool _isLoading = false;
  bool _isVerifying = false;
  bool _otpExpired = false;
  bool _verifyPressed = false;

  static const int _resendCooldownSeconds = 30;
  int _resendSecondsLeft = _resendCooldownSeconds;
  Timer? _resendTimer;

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

    if (message.contains('expired')) {
      return 'OTP expired. Please resend and try again.';
    }

    return 'OTP request failed. Please try again.';
  }

  @override
  void initState() {
    super.initState();
    _startResendCooldown();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    setState(() {
      _resendSecondsLeft = _resendCooldownSeconds;
    });

    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_resendSecondsLeft <= 1) {
        timer.cancel();
        setState(() {
          _resendSecondsLeft = 0;
        });
      } else {
        setState(() {
          _resendSecondsLeft -= 1;
        });
      }
    });
  }

  Future<void> _resendOtp() async {
    if (_resendSecondsLeft > 0) return;

    setState(() {
      _otpExpired = false;
      _isLoading = true;
    });

    try {
      await Supabase.instance.client.auth.signInWithOtp(phone: widget.phone);
      if (!mounted) return;
      _showSnackBar('OTP resent');
      _startResendCooldown();
    } catch (e) {
      if (!mounted) return;
      _showSnackBar(_mapOtpError(e));
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _verifyOtp() async {
    if (_isVerifying) return;

    final token = _otpController.text.trim();
    if (token.isEmpty || token.length != 6) {
      _showSnackBar('Enter 6-digit OTP');
      return;
    }

    setState(() {
      _isLoading = true;
      _isVerifying = true;
      _otpExpired = false;
    });
    try {
      final res = await Supabase.instance.client.auth.verifyOTP(
        phone: widget.phone,
        token: token,
        type: OtpType.sms,
      );

      if (res.session == null) {
        if (!mounted) return;
        _showSnackBar('Invalid or expired OTP');
        return;
      }

      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      // ✅ Check if profile exists after OTP success
      final supabase = Supabase.instance.client;
      final profile = await supabase
          .from('profiles')
          .select('onboarding_completed')
          .eq('id', user.id)
          .maybeSingle();
      
      if (!mounted) return;

      if (profile == null) {
        // New user → create profile with onboarding_completed: false
        try {
          await supabase.from('profiles').insert({
            'id': user.id,
            'username': 'user_${user.id.substring(0, 8)}',
            'full_name': 'User',
            'onboarding_completed': false,
            'created_at': DateTime.now().toIso8601String(),
          });
          // Go to onboarding for new user
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const OnboardingScreen()),
            (_) => false,
          );
        } catch (e) {
          if (!mounted) return;
          _showSnackBar('Error creating profile: $e');
          return;
        }
      } else {
        // Existing user - check if onboarding is complete
        final onboardingCompleted = profile['onboarding_completed'] as bool? ?? false;
        
        if (!onboardingCompleted) {
          // Incomplete onboarding - go to fill details
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const OnboardingScreen()),
            (_) => false,
          );
        } else {
          // Onboarding complete - go home
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const MainScreen()),
            (_) => false,
          );
        }
      }
    } catch (e) {
      if (!mounted) return;

      final msg = e.toString().toLowerCase();
      if (msg.contains('expired')) {
        setState(() {
          _otpExpired = true;
          // Let user resend immediately if the OTP is clearly expired
          _resendSecondsLeft = 0;
        });
      }

      _showSnackBar(_mapOtpError(e));
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isVerifying = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verify OTP')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Enter OTP sent to ${widget.phone}',
                style: const TextStyle(
                  fontSize: 16,
                  color: AppConstants.textSecondaryColor,
                ),
              ),
              if (_otpExpired) ...[
                const SizedBox(height: 8),
                const Text(
                  'OTP expired. Please resend and try again.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.red,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              TextField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: InputDecoration(
                  hintText: '6-digit OTP',
                  filled: true,
                  fillColor: AppConstants.surfaceColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.all(16),
                  counterText: '',
                ),
                style: const TextStyle(color: AppConstants.textPrimaryColor),
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTapDown: _isLoading ? null : (_) => setState(() => _verifyPressed = true),
                onTapUp: _isLoading ? null : (_) => setState(() => _verifyPressed = false),
                onTapCancel: _isLoading ? null : () => setState(() => _verifyPressed = false),
                child: AnimatedScale(
                  scale: _verifyPressed ? 0.98 : 1,
                  duration: MicroAnimations.veryFast,
                  curve: MicroAnimations.pulseCurve,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _verifyOtp,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppConstants.primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: AnimatedSwitcher(
                      duration: MicroAnimations.veryFast,
                      child: _isLoading
                          ? const SizedBox(
                              key: ValueKey('verify_loading'),
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  IndiagramTheme.textMain,
                                ),
                              ),
                            )
                          : const Text(
                              'Verify',
                              key: ValueKey('verify_text'),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: (_isLoading || _resendSecondsLeft > 0) ? null : _resendOtp,
                child: Text(
                  _resendSecondsLeft > 0
                      ? 'Resend OTP in ${_resendSecondsLeft}s'
                      : 'Resend OTP',
                  style: const TextStyle(
                    color: AppConstants.textSecondaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: _isLoading
                    ? null
                    : () {
                        Navigator.pop(context);
                      },
                child: const Text(
                  'Change number',
                  style: TextStyle(
                    color: AppConstants.textSecondaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
