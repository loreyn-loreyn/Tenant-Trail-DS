import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../backend/models/backend_exception.dart';
import '../../../backend/models/profile_models.dart';
import '../../../backend/models/user_profile.dart';
import '../../../backend/providers.dart';
import 'widgets/manage_units_section.dart';
import 'widgets/profile_header_card.dart';

class LandlordProfileScreen extends ConsumerStatefulWidget {
  const LandlordProfileScreen({super.key, this.onLogout});

  final VoidCallback? onLogout;

  @override
  ConsumerState<LandlordProfileScreen> createState() =>
      _LandlordProfileScreenState();
}

class _LandlordProfileScreenState extends ConsumerState<LandlordProfileScreen> {
  static const Color _brandGreen = Color(0xFF236138);
  static const String _defaultBio =
      'Managing property portfolios with transparency and care.';

  bool _isLoading = true;
  UserProfile? _profile;
  bool _pushNotifications = true;
  bool _emailSummary = false;
  List<LandlordManagedUnit> _managedUnits = const [];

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
        profileRepo.listLandlordManagedUnits(),
      ]);
      if (!mounted) return;
      final profile = results[0] as UserProfile?;
      final prefs = results[1] as NotificationPrefs;
      final units = results[2] as List<LandlordManagedUnit>;
      setState(() {
        _profile = profile;
        _pushNotifications = prefs.push;
        _emailSummary = prefs.email;
        _managedUnits = units;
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

  List<ManagedUnit> get _uiUnits {
    return _managedUnits.map((item) {
      return ManagedUnit(
        id: item.unit.id,
        unitAndProperty: item.displayTitle,
        tenantLabel: item.tenantLabel,
        status: item.isActive ? UnitStatus.active : UnitStatus.pending,
      );
    }).toList();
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
    final bioController = TextEditingController(
      text: _profile?.bio ?? _defaultBio,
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
              const SizedBox(height: 12),
              TextField(
                controller: bioController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Tagline / Bio',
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
                    final newBio = bioController.text.trim();
                    Navigator.pop(sheetContext);
                    if (newName.isEmpty) return;
                    try {
                      final updated = await ref
                          .read(profileRepositoryProvider)
                          .updateProfile(fullName: newName, bio: newBio);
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

  void _openEditUnitSheet(ManagedUnit uiUnit) {
    final existing = _managedUnits.firstWhere(
      (m) => m.unit.id == uiUnit.id,
      orElse: () => _managedUnits.first,
    );
    final unitNumberController = TextEditingController(
      text: existing.unit.unitNumber,
    );
    final nicknameController = TextEditingController(
      text: existing.unit.nickname ?? '',
    );
    final addressController = TextEditingController(
      text: existing.unit.address,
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
                'Edit Unit',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: unitNumberController,
                decoration: InputDecoration(
                  labelText: 'Unit Number (e.g., Unit 4B)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nicknameController,
                decoration: InputDecoration(
                  labelText: 'Property / Nickname (Optional)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: addressController,
                decoration: InputDecoration(
                  labelText: 'Address',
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
                    final unitNumber = unitNumberController.text.trim();
                    final address = addressController.text.trim();
                    final nickname = nicknameController.text.trim();
                    Navigator.pop(sheetContext);
                    if (unitNumber.isEmpty || address.isEmpty) return;
                    try {
                      await ref
                          .read(profileRepositoryProvider)
                          .updateUnit(
                            unitId: existing.unit.id,
                            unitNumber: unitNumber,
                            address: address,
                            nickname: nickname,
                          );
                      await _loadData();
                      _showSnack('Unit updated.');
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
                    'Save Changes',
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

  Future<void> _handleRemoveUnit(ManagedUnit uiUnit) async {
    final isOccupied = uiUnit.status == UnitStatus.active;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isOccupied ? 'Remove Tenant?' : 'Delete Unit?'),
        content: Text(
          isOccupied
              ? 'This will remove ${uiUnit.tenantLabel} from ${uiUnit.unitAndProperty}.'
              : 'This will permanently delete ${uiUnit.unitAndProperty}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              isOccupied ? 'Remove' : 'Delete',
              style: const TextStyle(color: Color(0xFFD9532F)),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(profileRepositoryProvider).removeTenantOrUnit(uiUnit.id);
      await _loadData();
      _showSnack(
        isOccupied
            ? 'Removed tenant from ${uiUnit.unitAndProperty}.'
            : 'Deleted ${uiUnit.unitAndProperty}.',
      );
    } on BackendException catch (e) {
      _showSnack(e.message);
    }
  }

  Future<void> _handleResendAction(ManagedUnit uiUnit) async {
    if (uiUnit.status == UnitStatus.active) {
      _showSnack('${uiUnit.unitAndProperty} is already occupied.');
      return;
    }
    final target = _managedUnits.firstWhere(
      (m) => m.unit.id == uiUnit.id,
      orElse: () => _managedUnits.first,
    );
    final invite = target.pendingInvite;
    if (invite == null) {
      _showSnack('No pending invite found for ${uiUnit.unitAndProperty}.');
      return;
    }
    try {
      final resent = await ref
          .read(inviteRepositoryProvider)
          .resendInvite(invite.id);
      await _loadData();
      _showSnack('Invite resent! New code: ${resent.code}');
    } on BackendException catch (e) {
      _showSnack(e.message);
    }
  }

  Future<void> _togglePush(bool val) async {
    final previous = _pushNotifications;
    setState(() => _pushNotifications = val);
    try {
      await ref
          .read(profileRepositoryProvider)
          .updateNotificationPrefs(push: val);
    } on BackendException catch (e) {
      if (!mounted) return;
      setState(() => _pushNotifications = previous);
      _showSnack(e.message);
    }
  }

  Future<void> _toggleEmail(bool val) async {
    final previous = _emailSummary;
    setState(() => _emailSummary = val);
    try {
      await ref
          .read(profileRepositoryProvider)
          .updateNotificationPrefs(email: val);
    } on BackendException catch (e) {
      if (!mounted) return;
      setState(() => _emailSummary = previous);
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
    final displayName = (_profile?.fullName.isNotEmpty ?? false)
        ? _profile!.fullName
        : 'Landlord';
    final displayBio = (_profile?.bio?.trim().isNotEmpty ?? false)
        ? _profile!.bio!.trim()
        : _defaultBio;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      body: Stack(
        children: [
          Positioned(
            top: -60,
            left: -80,
            child: Container(
              width: 440,
              height: 440,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFFC5E1D0).withValues(alpha: 0.85),
                    const Color(0xFFDCECE2).withValues(alpha: 0.45),
                    const Color(0xFFFAF9F6).withValues(alpha: 0.0),
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            top: 340,
            right: -110,
            child: Container(
              width: 460,
              height: 460,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFFF0C7B3).withValues(alpha: 0.85),
                    const Color(0xFFF6DFD3).withValues(alpha: 0.45),
                    const Color(0xFFFAF9F6).withValues(alpha: 0.0),
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 40,
            left: -100,
            child: Container(
              width: 380,
              height: 380,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFFCFE4D7).withValues(alpha: 0.7),
                    const Color(0xFFFAF9F6).withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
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
                    Container(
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
                            icon: const Icon(
                              Icons.more_vert_rounded,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ],
                      ),
                    ),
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
                            ProfileHeaderCard(
                              name: displayName,
                              role: 'LANDLORD',
                              bio: displayBio,
                              avatarPath: _profile?.avatarUrl,
                              onTapAvatar: _pickAvatar,
                            ),
                            const SizedBox(height: 22),
                            if (_uiUnits.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Text(
                                  'No units yet. Add a unit from your dashboard to manage tenants here.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              )
                            else
                              ManageUnitsSection(
                                units: _uiUnits,
                                onEditUnit: _openEditUnitSheet,
                                onRemoveUnit: _handleRemoveUnit,
                                onResendAction: _handleResendAction,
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
                            Container(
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
                                  _NotificationTile(
                                    icon: Icons.notifications_none_rounded,
                                    title: 'Push Notifications',
                                    subtitle: 'Maintenance alerts & messages',
                                    value: _pushNotifications,
                                    onChanged: _togglePush,
                                  ),
                                  const Divider(
                                    height: 1,
                                    indent: 56,
                                    color: Color(0xFFF1F5F9),
                                  ),
                                  _NotificationTile(
                                    icon: Icons.mail_outline_rounded,
                                    title: 'Email Summary',
                                    subtitle: 'Weekly performance reports',
                                    value: _emailSummary,
                                    onChanged: _toggleEmail,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 22),
                            SizedBox(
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
                            ),
                            const SizedBox(height: 14),
                            Center(
                              child: Text(
                                'Tenant Trail • Property Management',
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
}

class _NotificationTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _NotificationTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  static const Color _brandGreen = Color(0xFF236138);

  @override
  Widget build(BuildContext context) {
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
}
