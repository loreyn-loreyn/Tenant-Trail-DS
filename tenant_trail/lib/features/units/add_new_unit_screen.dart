import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';

import '../../backend/models/backend_exception.dart';
import '../../backend/models/invite.dart';
import '../../backend/providers.dart';
import '../home/landlord/landlord_home_provider.dart';

class AddNewUnitScreen extends ConsumerStatefulWidget {
  const AddNewUnitScreen({super.key});

  @override
  ConsumerState<AddNewUnitScreen> createState() => _AddNewUnitScreenState();
}

class _AddNewUnitScreenState extends ConsumerState<AddNewUnitScreen> {
  final _formKey = GlobalKey<FormState>();

  final _addressController = TextEditingController();
  final _unitNumberController = TextEditingController();
  final _nicknameController = TextEditingController();
  final _emailController = TextEditingController();

  bool _isSubmitting = false;
  String? _createdUnitId;

  static const _brandGreen = Color(0xFF236138);
  static const _mutedText = Color(0xFF615E56);
  static const _darkText = Color(0xFF1E293B);
  static const _cream = Color(0xFFFAF9F6);
  static const _softGreen = Color(0xFFE8F1EC);
  static const _borderColor = Color(0xFFDDE5DC);
  static const _errorColor = Color(0xFFB94A48);

  @override
  void dispose() {
    _addressController.dispose();
    _unitNumberController.dispose();
    _nicknameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _isSubmitting = true;
    });

    final address = _addressController.text.trim();
    final unitNumber = _unitNumberController.text.trim();
    final nickname = _nicknameController.text.trim();
    final tenantEmail = _emailController.text.trim().toLowerCase();

    try {
      final unitRepository = ref.read(unitRepositoryProvider);
      final inviteRepository = ref.read(inviteRepositoryProvider);

      if (_createdUnitId == null) {
        final unit = await unitRepository.createUnit(
          address: address,
          unitNumber: unitNumber,
          nickname: nickname.isEmpty ? null : nickname,
        );

        _createdUnitId = unit.id;

        if (!mounted) return;

        ref.invalidate(landlordHomeProvider);
      }

      if (!mounted) return;

      final invite = await inviteRepository.createInvite(
        unitId: _createdUnitId!,
        tenantEmail: tenantEmail,
      );

      if (!mounted) return;

      ref.invalidate(landlordHomeProvider);

      await _showInviteDialog(invite);

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } on BackendException catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _createdUnitId == null
                ? error.message
                : 'Unit created, but invitation failed. '
                      '${error.message} Please retry.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _createdUnitId == null
                ? 'Unable to create unit. Please try again.'
                : 'Unit created, but invitation failed. '
                      'Please retry.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  String _formatExpiry(DateTime timestamp) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    final date = timestamp.toLocal();

    return '${months[date.month - 1]} '
        '${date.day}, ${date.year}';
  }

  Future<void> _showInviteDialog(Invite invite) async {
    final expiryDate = _formatExpiry(invite.expiresAt);

    bool isCopied = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                backgroundColor: _cream,
                surfaceTintColor: Colors.transparent,
                insetPadding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 24,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                contentPadding: const EdgeInsets.all(24),
                scrollable: true,
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: const BoxDecoration(
                        color: _softGreen,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 38,
                        color: _brandGreen,
                      ),
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Unit Created!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: _brandGreen,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Your unit is ready. Share this invitation '
                      'code with your tenant to get them started.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 13,
                        height: 1.5,
                        color: _mutedText,
                      ),
                    ),

                    const SizedBox(height: 20),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 18,
                      ),
                      decoration: BoxDecoration(
                        color: _softGreen,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFD4E4D8)),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'INVITATION CODE',
                            style: TextStyle(
                              fontFamily: 'Manrope',
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                              color: _brandGreen,
                            ),
                          ),

                          const SizedBox(height: 10),

                          SelectableText(
                            invite.code,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Manrope',
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 5,
                              color: _brandGreen,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.email_outlined,
                          size: 16,
                          color: _mutedText,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            invite.tenantEmail,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Manrope',
                              fontSize: 12,
                              color: _mutedText,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 15,
                          color: _mutedText,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Expires on $expiryDate',
                            style: const TextStyle(
                              fontFamily: 'Manrope',
                              fontSize: 12,
                              color: _mutedText,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          try {
                            await Clipboard.setData(
                              ClipboardData(text: invite.code),
                            );

                            if (!context.mounted) return;

                            setDialogState(() {
                              isCopied = true;
                            });
                          } catch (_) {
                            if (!context.mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Unable to copy invitation code.',
                                ),
                              ),
                            );
                          }
                        },
                        icon: Icon(
                          isCopied ? Icons.check_rounded : Icons.copy_rounded,
                          size: 17,
                        ),
                        label: Text(
                          isCopied ? 'Code Copied!' : 'Copy Invite Code',
                          style: const TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _brandGreen,
                          backgroundColor: isCopied
                              ? _softGreen
                              : Colors.transparent,
                          side: const BorderSide(color: _brandGreen),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(dialogContext).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _brandGreen,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Done',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSubmitting,
      child: Scaffold(
        backgroundColor: _cream,
        appBar: AppBar(
          backgroundColor: _cream,
          foregroundColor: _brandGreen,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          title: const Text(
            'Add New Unit',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: _brandGreen,
            ),
          ),
        ),
        body: SafeArea(
          child: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFE3EFE7),
                  Color(0xFFFAF9F6),
                  Color(0xFFF8F1EB),
                ],
              ),
            ),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Set Up Your Unit',
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: _brandGreen,
                      height: 1.2,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Create a dedicated space for your tenant '
                    'and invite them to join the trail.',
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 14,
                      color: _mutedText,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 22),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _borderColor),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildField(
                            label: 'PROPERTY ADDRESS',
                            hint: '123 Serenity Lane, Oak Creek',
                            controller: _addressController,
                            icon: Icons.location_on_outlined,
                          ),

                          const SizedBox(height: 18),

                          LayoutBuilder(
                            builder: (context, constraints) {
                              final unitField = _buildField(
                                label: 'UNIT NUMBER',
                                hint: 'Unit 4B',
                                controller: _unitNumberController,
                              );

                              final nicknameField = _buildField(
                                label: 'NICKNAME (OPTIONAL)',
                                hint: 'Sunset Heights',
                                controller: _nicknameController,
                                requiredField: false,
                              );

                              if (constraints.maxWidth < 260 ||
                                  MediaQuery.textScalerOf(context).scale(1) >
                                      1.2) {
                                return Column(
                                  children: [
                                    unitField,
                                    const SizedBox(height: 18),
                                    nicknameField,
                                  ],
                                );
                              }

                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: unitField),
                                  const SizedBox(width: 12),
                                  Expanded(child: nicknameField),
                                ],
                              );
                            },
                          ),

                          const SizedBox(height: 18),

                          _buildField(
                            label: 'TENANT EMAIL',
                            hint: 'tenant@example.com',
                            controller: _emailController,
                            icon: Icons.email_outlined,
                            isEmail: true,
                          ),

                          if (_createdUnitId != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF9EEE3),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 18,
                                    color: Color(0xFFC85A28),
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Your unit has been created. '
                                      'Retry to generate its '
                                      'invitation code.',
                                      style: TextStyle(
                                        fontFamily: 'Manrope',
                                        fontSize: 12,
                                        height: 1.4,
                                        color: Color(0xFF973600),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 22),

                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              onPressed: _isSubmitting ? null : _submit,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _brandGreen,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: _brandGreen.withValues(
                                  alpha: 0.65,
                                ),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _isSubmitting
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          _createdUnitId == null
                                              ? Icons.key_rounded
                                              : Icons.refresh_rounded,
                                          size: 19,
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            _createdUnitId == null
                                                ? 'Generate Invite Code'
                                                : 'Retry Invitation',
                                            style: const TextStyle(
                                              fontFamily: 'Manrope',
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),

                          const SizedBox(height: 12),

                          const Center(
                            child: Text(
                              '* Required fields',
                              style: TextStyle(
                                fontFamily: 'Manrope',
                                fontSize: 11,
                                color: _mutedText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  _buildInfoSection(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required String label,
    required String hint,
    required TextEditingController controller,
    IconData? icon,
    bool requiredField = true,
    bool isEmail = false,
  }) {
    final isEnabled = !_isSubmitting && (_createdUnitId == null || isEmail);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            children: [
              if (requiredField)
                const TextSpan(
                  text: ' *',
                  style: TextStyle(color: _errorColor),
                ),
            ],
          ),
          style: const TextStyle(
            fontFamily: 'Manrope',
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: _brandGreen,
            letterSpacing: 0.3,
          ),
        ),

        const SizedBox(height: 8),

        TextFormField(
          controller: controller,
          enabled: isEnabled,
          keyboardType: isEmail
              ? TextInputType.emailAddress
              : TextInputType.text,
          textInputAction: isEmail
              ? TextInputAction.done
              : TextInputAction.next,
          textCapitalization: isEmail
              ? TextCapitalization.none
              : TextCapitalization.words,
          autocorrect: !isEmail,
          style: const TextStyle(
            fontFamily: 'Manrope',
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: _darkText,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              fontFamily: 'Manrope',
              fontSize: 12,
              color: Color(0xFF747B73),
              fontWeight: FontWeight.w400,
            ),
            filled: true,
            fillColor: isEnabled
                ? const Color(0xFFF8F9F6)
                : const Color(0xFFEEF0EB),
            suffixIcon: icon == null
                ? null
                : Icon(icon, size: 18, color: _brandGreen),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 15,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _brandGreen, width: 1.5),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _borderColor),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _errorColor),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _errorColor, width: 1.5),
            ),
            errorStyle: const TextStyle(
              fontFamily: 'Manrope',
              fontSize: 11,
              color: _errorColor,
            ),
            errorMaxLines: 2,
          ),
          validator: (value) {
            final text = value?.trim() ?? '';

            if (requiredField && text.isEmpty) {
              return 'Required';
            }

            if (isEmail &&
                !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
              return 'Enter a valid email';
            }

            return null;
          },
        ),
      ],
    );
  }

  Widget _buildInfoSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        children: [
          _buildInfoRow(
            icon: Icons.verified_user_outlined,
            title: 'Secure Trail',
            description:
                'Invitation codes help keep property '
                'details and issue logs secure.',
          ),

          const Divider(height: 28, thickness: 1, color: _borderColor),

          _buildInfoRow(
            icon: Icons.auto_awesome_outlined,
            title: 'Instant Setup',
            description:
                'Your tenant’s dashboard is ready '
                'once they redeem their invitation.',
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: _softGreen,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: _brandGreen, size: 24),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _brandGreen,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                description,
                style: const TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 12,
                  color: _mutedText,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
