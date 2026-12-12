import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../backend/models/backend_exception.dart';
import '../../backend/providers.dart';
import '../../core/widgets/tenant_trail_branding.dart';
import '../shell/landlord_shell.dart';
import '../shell/tenant_shell.dart';
import 'choose_role_screen.dart';
import 'tenant_signup_screen.dart';
import 'widgets/auth_background.dart';
import 'widgets/auth_progress_trail.dart';
import 'widgets/legal_documents.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, this.initialIsSignUp = true});

  final bool initialIsSignUp;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  late bool _isSignUp;
  bool _isPasswordVisible = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;

  static const Color _green = Color(0xFF3D7A4F);
  static const Color _darkGreen = Color(0xFF236138);
  static const Color _textColor = Color(0xFF615E56);
  static const Color _placeholderColor = Color(0xFF707970);
  static const Color _borderColor = Color(0xFFC0C9BE);
  static const Color _errorColor = Color(0xFFB3261E);

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void initState() {
    super.initState();
    _isSignUp = widget.initialIsSignUp;
    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () =>
          showLegalDocumentSheet(context, LegalDocumentType.termsOfService);
    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () =>
          showLegalDocumentSheet(context, LegalDocumentType.privacyPolicy);
  }

  String? _validateInputs() {
    final fullName = _fullNameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (_isSignUp && fullName.isEmpty) {
      return 'Please enter your full name.';
    }
    if (email.isEmpty || !_emailPattern.hasMatch(email)) {
      return 'Please enter a valid email address.';
    }
    if (password.isEmpty) {
      return 'Please enter your password.';
    }
    if (_isSignUp && password.length < 6) {
      return 'Password must be at least 6 characters long.';
    }
    return null;
  }

  Future<void> _continue() async {
    if (_isSubmitting) return;

    final validationError = _validateInputs();
    if (validationError != null) {
      setState(() => _errorMessage = validationError);
      return;
    }

    FocusScope.of(context).unfocus();

    if (_isSignUp) {
      final accepted = await showSignUpLegalConsentDialog(context);
      if (!accepted || !mounted) return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final authRepo = ref.read(authRepositoryProvider);

    try {
      if (_isSignUp) {
        await authRepo.signUpWithEmail(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          fullName: _fullNameController.text.trim(),
        );
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const ChooseRoleScreen()),
        );
      } else {
        await authRepo.signInWithEmail(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
        final destination = await resolveAuthDestination(authRepo);
        if (!mounted) return;
        _navigateToDestination(destination);
      }
    } on BackendException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Something went wrong. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _navigateToDestination(AuthDestination destination) {
    final Widget nextScreen = switch (destination) {
      AuthDestination.chooseRole => const ChooseRoleScreen(),
      AuthDestination.landlordHome => const LandlordShell(),
      AuthDestination.tenantHome => const TenantShell(),
      AuthDestination.tenantJoinUnit => const TenantSignupScreen(),
      AuthDestination.welcome => const AuthScreen(initialIsSignUp: false),
    };

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => nextScreen),
      (route) => false,
    );
  }

  Future<void> _continueWithGoogle() async {
    if (_isSubmitting) return;

    FocusScope.of(context).unfocus();

    if (_isSignUp) {
      final accepted = await showSignUpLegalConsentDialog(context);
      if (!accepted || !mounted) return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final authRepo = ref.read(authRepositoryProvider);
    try {
      await authRepo.signInWithGoogle();
      final destination = await resolveAuthDestination(authRepo);
      if (!mounted) return;
      _navigateToDestination(destination);
    } on BackendException catch (error) {
      if (!mounted) return;
      if (error.code == 'GOOGLE_SIGN_IN_CANCELLED') return;
      setState(() => _errorMessage = error.message);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      const message = 'Could not sign in with Google. Please try again.';
      setState(() => _errorMessage = message);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _handleForgotPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !_emailPattern.hasMatch(email)) {
      setState(() {
        _errorMessage =
            'Enter your email address above first to reset your password.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await ref.read(authRepositoryProvider).resetPassword(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Password reset link sent to $email. Open the link on this device to set a new password.',
          ),
        ),
      );
    } on BackendException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not send reset email. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _switchMode(bool isSignUp) {
    if (_isSubmitting) return;
    setState(() {
      _isSignUp = isSignUp;
      _errorMessage = null;
    });
  }

  @override
  void dispose() {
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFA9D7BE),
      body: AuthBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - 22).clamp(
                      0.0,
                      double.infinity,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const TenantTrailBranding(
                        logoSize: 76,
                        showTitle: true,
                        showTagline: true,
                        enableHero: true,
                      ),
                      const SizedBox(height: 12),
                      _RouteCardEntrance(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildAuthCard(),
                            const SizedBox(height: 12),
                            _buildFooter(),
                            const SizedBox(height: 8),
                            const AuthProgressTrail(currentStep: 1),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildAuthCard() {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 350),
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: _darkGreen.withValues(alpha: 0.08),
            offset: const Offset(0, 40),
            blurRadius: 40,
            spreadRadius: -15,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSegmentControl(),
          const SizedBox(height: 16),
          _buildFormFields(),
          if (!_isSignUp) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _isSubmitting ? null : _handleForgotPassword,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: const Size(0, 28),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Forgot password?',
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                    color: _green,
                  ),
                ),
              ),
            ),
          ],
          if (_errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Manrope',
                fontWeight: FontWeight.w500,
                fontSize: 12,
                color: _errorColor,
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _continue,
              style: ElevatedButton.styleFrom(
                backgroundColor: _green,
                foregroundColor: Colors.white,
                disabledBackgroundColor: _green.withValues(alpha: 0.6),
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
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
                      'Continue',
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          _buildOrDivider(),
          const SizedBox(height: 12),
          _buildGoogleButton(),
          const SizedBox(height: 12),
          _buildTermsText(),
        ],
      ),
    );
  }

  Widget _buildSegmentControl() {
    return Container(
      width: double.infinity,
      height: 38,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1EDEA).withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Row(
        children: [
          _buildSegmentButton('Log In', false),
          _buildSegmentButton('Sign Up', true),
        ],
      ),
    );
  }

  Widget _buildSegmentButton(String label, bool isSignUp) {
    final isSelected = _isSignUp == isSignUp;

    return Expanded(
      child: GestureDetector(
        onTap: () => _switchMode(isSignUp),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(9999),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      offset: const Offset(0, 4),
                      blurRadius: 12,
                    ),
                  ]
                : [],
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontWeight: FontWeight.w600,
              fontSize: 11,
              height: 14 / 11,
              letterSpacing: 0.22,
              color: isSelected ? _green : _textColor,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormFields() {
    return Column(
      children: [
        if (_isSignUp) ...[
          _buildInputField(
            label: 'Full Name',
            hint: 'Alex Rivera',
            controller: _fullNameController,
            keyboardType: TextInputType.name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 12),
        ],
        _buildInputField(
          label: 'Email',
          hint: 'name@example.com',
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 12),
        _buildInputField(
          label: 'Password',
          hint: 'Enter your password',
          controller: _passwordController,
          obscureText: !_isPasswordVisible,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _continue(),
          suffixIcon: IconButton(
            onPressed: () {
              setState(() {
                _isPasswordVisible = !_isPasswordVisible;
              });
            },
            icon: Icon(
              _isPasswordVisible
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: _placeholderColor.withValues(alpha: 0.5),
              size: 19,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInputField({
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Manrope',
            fontWeight: FontWeight.w600,
            fontSize: 11,
            height: 14 / 11,
            letterSpacing: 0.22,
            color: _textColor,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 50,
          child: TextField(
            controller: controller,
            enabled: !_isSubmitting,
            keyboardType: keyboardType,
            textCapitalization: textCapitalization,
            textInputAction: textInputAction,
            obscureText: obscureText,
            onSubmitted: onSubmitted,
            onChanged: (_) {
              if (_errorMessage != null) {
                setState(() => _errorMessage = null);
              }
            },
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontWeight: FontWeight.w400,
              fontSize: 13,
              color: _textColor,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                fontFamily: 'Manrope',
                fontWeight: FontWeight.w400,
                fontSize: 13,
                color: _placeholderColor.withValues(alpha: 0.5),
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.3),
              contentPadding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              suffixIcon: suffixIcon,
              suffixIconConstraints: const BoxConstraints(
                minWidth: 44,
                minHeight: 44,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(48),
                borderSide: BorderSide(
                  color: _borderColor.withValues(alpha: 0.4),
                  width: 1,
                ),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(48),
                borderSide: BorderSide(
                  color: _borderColor.withValues(alpha: 0.25),
                  width: 1,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(48),
                borderSide: const BorderSide(color: _green, width: 1),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOrDivider() {
    return Row(
      children: [
        Expanded(
          child: Divider(
            color: _textColor.withValues(alpha: 0.3),
            thickness: 1,
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'OR',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontWeight: FontWeight.w600,
              fontSize: 10,
              color: _textColor,
            ),
          ),
        ),
        Expanded(
          child: Divider(
            color: _textColor.withValues(alpha: 0.3),
            thickness: 1,
          ),
        ),
      ],
    );
  }

  Widget _buildGoogleButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton(
        onPressed: _isSubmitting ? null : _continueWithGoogle,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white.withValues(alpha: 0.55),
          foregroundColor: _textColor,
          side: BorderSide(color: _borderColor.withValues(alpha: 0.4)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(48),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('assets/images/google_logo.png', width: 20, height: 20),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'Continue with Google',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTermsText() {
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: const TextStyle(
          fontFamily: 'Manrope',
          fontWeight: FontWeight.w400,
          fontSize: 12,
          height: 19.5 / 12,
          color: _textColor,
        ),
        children: [
          const TextSpan(text: 'By continuing, you agree to our '),
          TextSpan(
            text: 'Terms of Service',
            recognizer: _termsRecognizer,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: _green,
              decoration: TextDecoration.underline,
            ),
          ),
          const TextSpan(text: ' and '),
          TextSpan(
            text: 'Privacy Policy',
            recognizer: _privacyRecognizer,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: _green,
              decoration: TextDecoration.underline,
            ),
          ),
          const TextSpan(text: '.'),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: const TextStyle(
          fontFamily: 'Manrope',
          fontWeight: FontWeight.w400,
          fontSize: 13,
          color: _textColor,
        ),
        children: [
          TextSpan(
            text: _isSignUp
                ? 'Already have an account? '
                : 'New to Tenant Trail? ',
          ),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: GestureDetector(
              onTap: () => _switchMode(!_isSignUp),
              child: Text(
                _isSignUp ? 'Log in.' : 'Sign up.',
                style: const TextStyle(
                  fontFamily: 'Manrope',
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: _green,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteCardEntrance extends StatefulWidget {
  const _RouteCardEntrance({required this.child});

  final Widget child;

  @override
  State<_RouteCardEntrance> createState() => _RouteCardEntranceState();
}

class _RouteCardEntranceState extends State<_RouteCardEntrance> {
  Animation<double>? _parentAnimation;
  CurvedAnimation? _curvedAnimation;
  Animation<Offset>? _slideAnimation;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final routeAnimation = ModalRoute.of(context)?.animation;
    if (routeAnimation != _parentAnimation) {
      _curvedAnimation?.dispose();
      _parentAnimation = routeAnimation;
      if (routeAnimation != null) {
        _curvedAnimation = CurvedAnimation(
          parent: routeAnimation,
          curve: const Interval(0.22, 1.0, curve: Curves.easeOutCubic),
          reverseCurve: Curves.easeInCubic,
        );
        _slideAnimation = Tween<Offset>(
          begin: const Offset(0, 0.06),
          end: Offset.zero,
        ).animate(_curvedAnimation!);
      } else {
        _curvedAnimation = null;
        _slideAnimation = null;
      }
    }
  }

  @override
  void dispose() {
    _curvedAnimation?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = _curvedAnimation;
    final slide = _slideAnimation;
    if (fade == null || slide == null) {
      return widget.child;
    }
    return FadeTransition(
      opacity: fade,
      child: SlideTransition(position: slide, child: widget.child),
    );
  }
}
