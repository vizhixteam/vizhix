import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/auth_service.dart';
import '../theme/app_colors.dart';

class EmailVerifyScreen extends StatefulWidget {
  const EmailVerifyScreen({super.key});

  @override
  State<EmailVerifyScreen> createState() => _EmailVerifyScreenState();
}

class _EmailVerifyScreenState extends State<EmailVerifyScreen> {
  final _auth = AuthService();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _codeFocusNode = FocusNode();

  bool _codeSent = false;
  bool _busy = false;
  String? _error;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _emailController.addListener(() => setState(() {}));
    _codeController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _emailController.dispose();
    _codeController.dispose();
    _codeFocusNode.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_cooldown <= 1) {
        t.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown--);
      }
    });
  }

  void _setError(String message) {
    if (mounted) setState(() => _error = message);
  }

  Future<void> _run(
    Future<void> Function() action, {
    bool closeOnSuccess = false,
  }) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (closeOnSuccess && mounted) {
        HapticFeedback.mediumImpact();
        Navigator.of(context).pop(true);
      }
    } on AuthException catch (e) {
      _setError(e.message);
    } catch (_) {
      _setError('Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() => _run(() async {
    final email = _emailController.text.trim();
    if (!email.contains('@')) {
      throw AuthException('Enter a valid email address.');
    }
    await _auth.sendEmailCode(email);
    if (!mounted) return;
    HapticFeedback.lightImpact();
    setState(() => _codeSent = true);
    _startCooldown();
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) _codeFocusNode.requestFocus();
    });
  });

  Future<void> _resend() => _run(() async {
    await _auth.sendEmailCode(_emailController.text.trim());
    if (mounted) _startCooldown();
  });

  void _changeEmail() {
    _timer?.cancel();
    _codeController.clear();
    setState(() {
      _codeSent = false;
      _cooldown = 0;
      _error = null;
    });
  }

  Future<void> _verifyCode() => _run(() async {
    final code = _codeController.text.trim();
    if (code.length != 6) {
      throw AuthException('Enter the 6-digit code.');
    }
    await _auth.verifyEmailCode(_emailController.text.trim(), code);
  }, closeOnSuccess: true);

  // ---------- UI Helpers ----------

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 8),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.secondaryText,
        ),
      ),
    );
  }

  InputDecoration _emailDecoration() {
    final radius = BorderRadius.circular(14);
    return InputDecoration(
      hintText: 'you@example.com',
      hintStyle: TextStyle(color: AppColors.mutedText, fontSize: 15),
      prefixIcon: Icon(
        Icons.mail_outline_rounded,
        size: 19,
        color: AppColors.secondaryText,
      ),
      filled: true,
      fillColor: AppColors.surface,
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(
          color: Colors.white.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: AppColors.primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }

  Widget _otpBoxes() {
    final code = _codeController.text;
    return GestureDetector(
      onTap: () => _codeFocusNode.requestFocus(),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: 0,
            child: SizedBox(
              height: 54,
              child: TextField(
                controller: _codeController,
                focusNode: _codeFocusNode,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 6,
                onChanged: (val) {
                  if (val.length == 6 && !_busy) {
                    _verifyCode();
                  }
                },
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(6, (index) {
              final hasChar = index < code.length;
              final isActive =
                  _codeFocusNode.hasFocus &&
                  (index == code.length || (code.length == 6 && index == 5));

              return AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                width: 46,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isActive
                        ? AppColors.primary
                        : hasChar
                        ? AppColors.primary.withValues(alpha: 0.45)
                        : Colors.white.withValues(alpha: 0.08),
                    width: isActive ? 1.6 : 1,
                  ),
                ),
                child: Text(
                  hasChar ? code[index] : '',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _errorBox(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.redAccent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Colors.redAccent,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Colors.redAccent, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          disabledBackgroundColor: AppColors.surface,
          foregroundColor: AppColors.pureWhite,
          disabledForegroundColor: AppColors.mutedText,
          elevation: 0,
          shape: const StadiumBorder(),
        ),
        child: _busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canSend = !_busy && _emailController.text.trim().contains('@');
    final canVerify = !_busy && _codeController.text.trim().length == 6;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _codeSent ? 'Check your inbox' : 'Continue with email',
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            if (!_codeSent)
              Text(
                'Enter your email to receive a 6-digit verification code.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.secondaryText,
                  height: 1.4,
                ),
              )
            else
              Text.rich(
                TextSpan(
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.secondaryText,
                    height: 1.4,
                  ),
                  children: [
                    const TextSpan(text: 'We sent a 6-digit code to '),
                    TextSpan(
                      text: _emailController.text.trim(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 28),
            if (!_codeSent) ...[
              _fieldLabel('Email address'),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => canSend ? _sendCode() : null,
                style: const TextStyle(fontSize: 15),
                decoration: _emailDecoration(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 18),
                _errorBox(_error!),
              ],
              const SizedBox(height: 28),
              _actionButton(
                label: 'Send Code',
                onPressed: canSend ? _sendCode : null,
              ),
            ] else ...[
              _fieldLabel('6-digit code'),
              _otpBoxes(),
              if (_error != null) ...[
                const SizedBox(height: 18),
                _errorBox(_error!),
              ],
              const SizedBox(height: 28),
              _actionButton(
                label: 'Verify & Continue',
                onPressed: canVerify ? _verifyCode : null,
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: _busy ? null : _changeEmail,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        'Change email',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: (_busy || _cooldown > 0) ? null : _resend,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        _cooldown > 0
                            ? 'Resend in ${_cooldown}s'
                            : 'Resend code',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _cooldown > 0
                              ? AppColors.mutedText
                              : AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
