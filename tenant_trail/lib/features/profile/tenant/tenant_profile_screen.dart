import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../backend/models/backend_exception.dart';
import '../../../backend/models/profile_models.dart';
import '../../../backend/models/user_profile.dart';
import '../../../backend/providers.dart';
import '../../auth/tenant_signup_screen.dart';

class TenantProfileScreen extends ConsumerStatefulWidget {
  const TenantProfileScreen({super.key, this.onLogout});

  final VoidCallback? onLogout;

  @override
  ConsumerState<TenantProfileScreen> createState() =>
      _TenantProfileScreenState();
}

class _TenantProfileScreenState extends ConsumerState<TenantProfileScreen> {
  static const Color _brandGreen = Color(0xFF236138);

  bool _isLoading = true;
  UserProfile? _profile;
  TenantUnitDetails? _unitDetails;
  bool _pushNotifications = true;
  bool _emailSummary = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final profileRepo = ref.read(profileRepositoryProvider);
    try {
      final results = await Future.wait([
        profileRepo.getCurrentProfile(),
        profileRepo.getNotificationPrefs(),
        profileRepo.getTenantUnitDetails(),
      ]);
      if (!mounted) return;
      final profile = results[0] as UserProfile?;
      final prefs = results[1] as NotificationPrefs;
      final details = results[2] as TenantUnitDetails?;
      setState(() {
        _profile = profile;
        _pushNotifications = prefs.push;
        _emailSummary = prefs.email;
        _unitDetails = details;
        _isLoading = false;
      });
    } on BackendException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnack(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _initialsFor(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'T';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  ImageProvider? get _avatarImage {
    final path = _profile?.avatarUrl?.trim();
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return NetworkImage(path);
    }
    final file = File(path);
    if (file.existsSync()) {
      return FileImage(file);
    }
    return null;
  }

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    try {
      final updated = await ref
          .read(profileRepositoryProvider)
          .updateProfile(avatarUrl: picked.path);
      if (!mounted) return;
      setState(() => _profile = updated);
      ref.invalidate(currentUserProfileProvider);
      _showSnack('Profile photo updated.');
    } on BackendException catch (e) {
      _showSnack(e.message);
    }
  }

  void _openEditProfileSheet() {
    final nameController = TextEditingController(
      text: _profile?.fullName ?? '',
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Edit Profile',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Full Name',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () async {
                    final newName = nameController.text.trim();
                    Navigator.pop(sheetContext);
                    if (newName.isEmpty) return;
                    try {
                      final updated = await ref
                          .read(profileRepositoryProvider)
                          .updateProfile(fullName: newName);
                      if (!mounted) return;
                      setState(() => _profile = updated);
                      ref.invalidate(currentUserProfileProvider);
                      _showSnack('Profile updated.');
                    } on BackendException catch (e) {
                      _showSnack(e.message);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _brandGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Save Profile',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _togglePush(bool v) async {
    final previous = _pushNotifications;
    setState(() => _pushNotifications = v);
    try {
      await ref
          .read(profileRepositoryProvider)
          .updateNotificationPrefs(push: v);
    } on BackendException catch (e) {
      if (!mounted) return;
      setState(() => _pushNotifications = previous);
      _showSnack(e.message);
    }
  }

  Future<void> _toggleEmail(bool v) async {
    final previous = _emailSummary;
    setState(() => _emailSummary = v);
    try {
      await ref
          .read(profileRepositoryProvider)
          .updateNotificationPrefs(email: v);
    } on BackendException catch (e) {
      if (!mounted) return;
      setState(() => _emailSummary = previous);
      _showSnack(e.message);
    }
  }

  Future<void> _confirmLeaveUnit() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Leave Unit?'),
        content: const Text(
          'You will be disconnected from this unit and will need a new invite code to rejoin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Leave Unit',
              style: TextStyle(color: Color(0xFFD9532F)),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(profileRepositoryProvider).leaveCurrentUnit();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const TenantSignupScreen()),
        (route) => false,
      );
    } on BackendException catch (e) {
      _showSnack(e.message);
    }
  }

  Future<void> _handleLogout() async {
    try {
      await ref.read(authRepositoryProvider).signOut();
      if (!mounted) return;
      widget.onLogout?.call();
    } on BackendException catch (e) {
      _showSnack(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tenantName = (_profile?.fullName.isNotEmpty ?? false)
        ? _profile!.fullName
        : 'Tenant';
    final tenantEmail = _profile?.email ?? '';
    final unitText = _unitDetails?.unit.unitNumber ?? 'No Active Unit';
    final addressText = _unitDetails?.unit.address ?? 'Not assigned';
    final landlordName = (_unitDetails?.landlord.fullName.isNotEmpty ?? false)
        ? _unitDetails!.landlord.fullName
        : 'Not assigned';

    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      body: Stack(
        children: [
          Positioned(
            top: -60,
            left: -80,
            child: _glow(440, const Color(0xFFC5E1D0)),
          ),
          Positioned(
            top: 340,
            right: -110,
            child: _glow(460, const Color(0xFFF0C7B3)),
          ),
          SafeArea(
            bottom: false,
            child: RefreshIndicator(
              color: _brandGreen,
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _topBar(),
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: Color(0xFFEAECE9),
                    ),
                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.only(top: 64),
                        child: Center(
                          child: CircularProgressIndicator(color: _brandGreen),
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _headerCard(tenantName, tenantEmail),
                            const SizedBox(height: 22),
                            const Text(
                              'My Unit',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                            const SizedBox(height: 12),
                            _unitCard(
                              unit: unitText,
                              address: addressText,
                              landlordName: landlordName,
                              hasActiveUnit: _unitDetails != null,
                            ),
                            const SizedBox(height: 22),
                            const Text(
                              'Notification Settings',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                            const SizedBox(height: 12),
                            _notificationCard(),
                            const SizedBox(height: 22),
                            _logoutButton(),
                            const SizedBox(height: 14),
                            Center(
                              child: Text(
                                'Tenant Trail • Tenant Portal',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _glow(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color.withValues(alpha: 0.85),
            color.withValues(alpha: 0.3),
            const Color(0xFFFAF9F6).withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
      ),
    );
  }

  Widget _topBar() {
    return Container(
      color: Colors.white.withValues(alpha: 0.85),
      padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3ED),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Image.asset(
                  'assets/images/app_icon.png',
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'Tenant Trail',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: _brandGreen,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
          IconButton(
            tooltip: 'Edit Profile',
            onPressed: _openEditProfileSheet,
            icon: const Icon(Icons.more_vert_rounded, color: Color(0xFF1E293B)),
          ),
        ],
      ),
    );
  }

  Widget _headerCard(String tenantName, String tenantEmail) {
    final imageProvider = _avatarImage;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: _pickAvatar,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: const Color(0xFFEAF3ED),
                  backgroundImage: imageProvider,
                  child: imageProvider == null
                      ? Text(
                          _initialsFor(tenantName),
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: _brandGreen,
                          ),
                        )
                      : null,
                ),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: _brandGreen,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2.2),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            tenantName,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF3ED),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'TENANT',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: _brandGreen,
              ),
            ),
          ),
          if (tenantEmail.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              tenantEmail,
              style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
            ),
          ],
        ],
      ),
    );
  }

  Widget _unitCard({
    required String unit,
    required String address,
    required String landlordName,
    required bool hasActiveUnit,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _infoRow(Icons.apartment_rounded, 'Unit', unit),
          const Divider(height: 24, color: Color(0xFFF1F5F9)),
          _infoRow(Icons.location_on_outlined, 'Address', address),
          const Divider(height: 24, color: Color(0xFFF1F5F9)),
          Row(
            children: [
              const Icon(
                Icons.person_outline_rounded,
                size: 22,
                color: Color(0xFF334155),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Landlord',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      landlordName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ],
                ),
              ),
              if (hasActiveUnit)
                TextButton(
                  onPressed: _confirmLeaveUnit,
                  child: const Text(
                    'Leave unit',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFD9532F),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 22, color: const Color(0xFF334155)),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _notificationCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _switchTile(
            icon: Icons.notifications_none_rounded,
            title: 'Push Notifications',
            subtitle: 'Repair updates & schedule changes',
            value: _pushNotifications,
            onChanged: _togglePush,
          ),
          const Divider(height: 1, indent: 56, color: Color(0xFFF1F5F9)),
          _switchTile(
            icon: Icons.mail_outline_rounded,
            title: 'Email Summary',
            subtitle: 'Weekly repair summary',
            value: _emailSummary,
            onChanged: _toggleEmail,
          ),
        ],
      ),
    );
  }

  Widget _switchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF334155), size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeTrackColor: _brandGreen,
            activeThumbColor: Colors.white,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _logoutButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: TextButton.icon(
        onPressed: _handleLogout,
        icon: const Icon(
          Icons.logout_rounded,
          color: Color(0xFFD9532F),
          size: 20,
        ),
        label: const Text(
          'Logout',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Color(0xFFD9532F),
          ),
        ),
        style: TextButton.styleFrom(
          backgroundColor: const Color(0xFFF9ECE9),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
