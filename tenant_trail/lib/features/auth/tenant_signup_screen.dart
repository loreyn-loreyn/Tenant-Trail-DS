import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../backend/models/backend_exception.dart';
import '../../backend/providers.dart';
import '../../core/widgets/tenant_trail_branding.dart';
import '../shell/tenant_shell.dart';
import 'auth_screen.dart';
import 'widgets/auth_background.dart';
import 'widgets/auth_progress_trail.dart';

class TenantSignupScreen extends ConsumerStatefulWidget {
  const TenantSignupScreen({super.key});

  @override
  ConsumerState<TenantSignupScreen> createState() => _TenantSignupScreenState();
}

class _TenantSignupScreenState extends ConsumerState<TenantSignupScreen> {
  final TextEditingController _codeController = TextEditingController();
  final FocusNode _codeFocusNode = FocusNode();

  String? _errorMessage;
  bool _isSubmitting = false;

  static const Color _background = Color(0xFFA9D7BE);
  static const Color _green = Color(0xFF3D7A4F);
  static const Color _darkGreen = Color(0xFF236138);
  static const Color _subtitleColor = Color(0xFF475569);
  static const Color _placeholderColor = Color(0xFF707970);
  static const Color _borderColor = Color(0xFFC0C9BE);

  @override
  void initState() {
    super.initState();
    _codeFocusNode.addListener(_onFocusChanged);
  }

  void _onFocusChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _codeFocusNode.removeListener(_onFocusChanged);
    _codeFocusNode.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _joinUnit() async {
    if (_isSubmitting) return;

    final code = _codeController.text.trim();

    if (code.length != 6) {
      setState(() {
        _errorMessage = 'Please enter a valid 6-digit code.';
      });

      _codeFocusNode.requestFocus();
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await ref.read(inviteRepositoryProvider).redeemCode(code);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const TenantShell()),
        (route) => false,
      );
    } on BackendException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not verify code. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showCodeHelp() {
    const helpText =
        'Ask your landlord for the 6-digit invitation '
        'code for your rental unit. You will need this '
        'code to join your unit on Tenant Trail.';

    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFFF1F7F2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            "Don't have a code?",
            style: TextStyle(
              fontFamily: 'Manrope',
              fontWeight: FontWeight.w800,
              fontSize: 20,
              color: _darkGreen,
            ),
          ),
          content: Text(
            helpText,
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontSize: 14,
              color: _subtitleColor,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Got it',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontWeight: FontWeight.w700,
                  color: _green,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleBack() async {
    if (_isSubmitting) return;
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
      return;
    }
    await ref.read(authRepositoryProvider).signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const AuthScreen(initialIsSignUp: false),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: AuthBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight > 44
                        ? constraints.maxHeight - 44
                        : 0,
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: _buildBackButton(),
                        ),
                        const SizedBox(height: 40),
                        const TenantTrailBranding(
                          logoSize: 88,
                          showTitle: false,
                          showTagline: false,
                        ),
                        const SizedBox(height: 24),
                        _buildHeading(),
                        const SizedBox(height: 32),
                        _buildCodeInput(),
                        if (_errorMessage != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Manrope',
                              fontSize: 12,
                              color: Color(0xFFB3261E),
                            ),
                          ),
                        ],
                        const SizedBox(height: 32),
                        _buildJoinButton(),
                        const SizedBox(height: 16),
                        _buildHelpLink(),
                        const SizedBox(height: 32),
                        const Spacer(),
                        const AuthProgressTrail(currentStep: 3),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBackButton() {
    return GestureDetector(
      onTap: _handleBack,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.6),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: _darkGreen.withValues(alpha: 0.08),
              blurRadius: 12,
            ),
          ],
        ),
        alignment: Alignment.center,
        child: const Icon(Icons.chevron_left, size: 24, color: _green),
      ),
    );
  }

  Widget _buildHeading() {
    return const Column(
      children: [
        Text(
          'Secure Your Space',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontWeight: FontWeight.w800,
            fontSize: 32,
            height: 1.2,
            color: _darkGreen,
          ),
        ),
        SizedBox(height: 12),
        Text(
          'Enter the 6-digit code your landlord sent you.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontWeight: FontWeight.w400,
            fontSize: 18,
            color: _subtitleColor,
          ),
        ),
      ],
    );
  }

  Widget _buildCodeInput() {
    final code = _codeController.text;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 350),
      child: SizedBox(
        height: 60,
        child: Stack(
          children: [
            Positioned.fill(
              child: TextField(
                controller: _codeController,
                focusNode: _codeFocusNode,
                enabled: !_isSubmitting,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                showCursor: false,
                style: const TextStyle(color: Colors.transparent, fontSize: 1),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  counterText: '',
                ),
                onChanged: (value) {
                  setState(() {
                    _errorMessage = null;
                  });
                },
                onSubmitted: (_) => _joinUnit(),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: Row(
                  children: List.generate(6, (index) {
                    final bool hasDigit = index < code.length;

                    final bool isActive =
                        _codeFocusNode.hasFocus && index == code.length;

                    return Expanded(
                      child: Container(
                        margin: EdgeInsets.only(right: index == 5 ? 0 : 8),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _errorMessage != null
                                ? const Color(0xFFB3261E)
                                : isActive
                                ? _green
                                : _borderColor,
                            width: isActive ? 1.5 : 1,
                          ),
                        ),
                        child: Text(
                          hasDigit ? code[index] : '0',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontWeight: FontWeight.w600,
                            fontSize: 22,
                            color: hasDigit
                                ? _darkGreen
                                : _placeholderColor.withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJoinButton() {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 350),
      height: 58,
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : _joinUnit,
        style: ElevatedButton.styleFrom(
          backgroundColor: _green,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _green.withValues(alpha: 0.6),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(48),
          ),
        ),
        child: _isSubmitting
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            : const Text(
                'Join unit',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
      ),
    );
  }

  Widget _buildHelpLink() {
    return TextButton(
      onPressed: _showCodeHelp,
      child: const Text(
        "Don't have a code?",
        style: TextStyle(
          fontFamily: 'Manrope',
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: _green,
        ),
      ),
    );
  }
}
