import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/custom_button.dart';
import '../state/auth_provider.dart';

class OtpVerificationSheet extends ConsumerStatefulWidget {
  final String phoneNumber;
  final VoidCallback onVerificationSuccess;

  const OtpVerificationSheet({
    super.key,
    required this.phoneNumber,
    required this.onVerificationSuccess,
  });

  @override
  ConsumerState<OtpVerificationSheet> createState() => _OtpVerificationSheetState();
}

class _OtpVerificationSheetState extends ConsumerState<OtpVerificationSheet> {
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();

  Timer? _cooldownTimer;
  int _resendSeconds = 30;
  bool _isResending = false;

  @override
  void initState() {
    super.initState();
    _startResendCooldown();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNodes[0].requestFocus();
    });
  }

  void _startResendCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _resendSeconds = 30);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _nameController.dispose();
    _locationController.dispose();
    for (var c in _controllers) {
      c.dispose();
    }
    for (var f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _otpCode => _controllers.map((c) => c.text).join();

  void _clearOtpBoxes() {
    for (final c in _controllers) {
      c.clear();
    }
    if (mounted) _focusNodes[0].requestFocus();
  }

  void _handleOtpBoxChange(int index, String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');

    if (digits.length > 1) {
      // Handle pasting multi-digit OTP into any box
      for (int i = 0; i < 6; i++) {
        if (i < digits.length) {
          _controllers[i].text = digits[i];
        }
      }
      final nextIdx = digits.length.clamp(0, 5);
      _focusNodes[nextIdx].requestFocus();
      if (_otpCode.length == 6) {
        _handleVerify();
      }
      return;
    }

    if (digits != value) {
      _controllers[index].text = digits;
      _controllers[index].selection = TextSelection.collapsed(offset: digits.length);
    }

    if (digits.isNotEmpty && index < 5) {
      _focusNodes[index + 1].requestFocus();
    } else if (digits.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }

    if (_otpCode.length == 6) {
      _handleVerify();
    }
  }

  Future<void> _handleVerify() async {
    final code = _otpCode;
    if (code.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter the full 6-digit OTP code')),
      );
      return;
    }

    final success = await ref.read(authProvider.notifier).verifyOtp(
          code,
          name: _nameController.text.trim().isNotEmpty ? _nameController.text.trim() : null,
          location: _locationController.text.trim().isNotEmpty ? _locationController.text.trim() : null,
        );
    if (success && mounted) {
      Navigator.of(context).pop();
      widget.onVerificationSuccess();
    }
  }

  Future<void> _handleResend() async {
    if (_resendSeconds > 0 || _isResending) return;
    setState(() => _isResending = true);
    _clearOtpBoxes();
    final sent = await ref.read(authProvider.notifier).sendOtp(widget.phoneNumber);
    if (!mounted) return;
    setState(() => _isResending = false);
    if (sent) {
      _startResendCooldown();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('New verification OTP sent')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return SingleChildScrollView(
      child: Container(
        padding: EdgeInsets.only(
          top: 24,
          left: 20,
          right: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 18),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.greenSurface,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.sms_rounded, color: AppColors.primaryGreen, size: 28),
            ),
            const SizedBox(height: 12),

            const Text(
              'Verify Mobile Number',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              'Enter the 6-digit OTP sent to ${authState.pendingPhone ?? "+91 ${widget.phoneNumber}"}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            if (authState.accountExistsOnOtp && authState.existingAccountNameOnOtp != null) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.greenSurface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Welcome back, ${authState.existingAccountNameOnOtp}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: authState.smsDispatchedReal
                    ? AppColors.greenSurface
                    : const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: authState.smsDispatchedReal
                      ? AppColors.primaryGreen.withValues(alpha: 0.4)
                      : AppColors.earthAmber.withValues(alpha: 0.6),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    authState.smsDispatchedReal
                        ? 'Live SMS delivered via Fast2SMS Gateway'
                        : 'SMS Notice: ${authState.smsStatusMessage ?? "Configure FAST2SMS_API_KEY in server env"}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: authState.smsDispatchedReal ? AppColors.primaryDark : const Color(0xFF795548),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (!authState.smsDispatchedReal && authState.sandboxOtpPreview != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SelectableText(
                          'Verification Code: ${authState.sandboxOtpPreview}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => _handleOtpBoxChange(0, authState.sandboxOtpPreview!),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.primaryGreen,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Auto-Fill',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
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
            const SizedBox(height: 20),

            // 6 OTP Digit Input Boxes (supports paste + typing)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(6, (index) {
                return SizedBox(
                  width: 44,
                  height: 52,
                  child: TextField(
                    controller: _controllers[index],
                    focusNode: _focusNodes[index],
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    decoration: InputDecoration(
                      contentPadding: EdgeInsets.zero,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.primaryGreen, width: 2),
                      ),
                    ),
                    onChanged: (value) => _handleOtpBoxChange(index, value),
                  ),
                );
              }),
            ),

            // Optional profile fields for brand-new mobile numbers
            if (!authState.accountExistsOnOtp) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  isDense: true,
                  labelText: 'Your Full Name (New Account)',
                  hintText: 'e.g. Ramesh Kumar',
                  prefixIcon: const Icon(Icons.person_outline_rounded, size: 18),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _locationController,
                decoration: InputDecoration(
                  isDense: true,
                  labelText: 'Village / District (Optional)',
                  hintText: 'e.g. Warangal, Telangana',
                  prefixIcon: const Icon(Icons.location_on_outlined, size: 18),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
            const SizedBox(height: 20),

            // Error Message Display
            if (authState.errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Text(
                  authState.errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.alertRed, fontSize: 13),
                ),
              ),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: CustomButton(
                text: 'Verify & Sign In',
                isLoading: authState.isLoading,
                onPressed: _handleVerify,
              ),
            ),
            const SizedBox(height: 12),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text("Didn't receive code? ", style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                GestureDetector(
                  onTap: _resendSeconds == 0 ? _handleResend : null,
                  child: Text(
                    _resendSeconds > 0 ? 'Resend in ${_resendSeconds}s' : 'Resend SMS',
                    style: TextStyle(
                      color: _resendSeconds == 0 ? AppColors.primaryGreen : AppColors.textSecondary,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

