import 'package:material_ui/material_ui.dart';

enum UnitFilter { all, withOpenIssues, noOpenIssues }

enum TenancyStatus { occupied, pendingInvite, vacant, unknown }

class PropertyUnit {
  final String id;
  final String name;
  final String? unitNumber;
  final String? nickname;
  final String address;
  final String imagePath;
  final int? tenantCount;
  final int openIssues;
  final TenancyStatus tenancyStatus;

  const PropertyUnit({
    required this.id,
    required this.name,
    this.unitNumber,
    this.nickname,
    required this.address,
    required this.imagePath,
    required this.tenantCount,
    required this.openIssues,
    this.tenancyStatus = TenancyStatus.unknown,
  });
}

class MyUnitsSection extends StatelessWidget {
  final List<PropertyUnit> units;
  final VoidCallback onFilterPressed;
  final ValueChanged<PropertyUnit> onUnitPressed;
  final bool isFiltered;

  const MyUnitsSection({
    super.key,
    required this.units,
    required this.onFilterPressed,
    required this.onUnitPressed,
    this.isFiltered = false,
  });

  static const Color _brandGreen = Color(0xFF236138);
  static const Color _darkText = Color(0xFF1E293B);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'My Units',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: _brandGreen,
                ),
              ),
            ),
            IconButton(
              onPressed: onFilterPressed,
              style: IconButton.styleFrom(
                backgroundColor: isFiltered
                    ? _brandGreen.withValues(alpha: 0.12)
                    : Colors.transparent,
              ),
              icon: Icon(
                Icons.filter_list_rounded,
                color: isFiltered ? _brandGreen : _darkText,
                size: 22,
              ),
              tooltip: 'Filter units',
            ),
          ],
        ),

        const SizedBox(height: 12),

        if (units.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Center(
              child: Text(
                isFiltered
                    ? 'No units match the selected filter.'
                    : 'No units added yet.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 14,
                  color: Color(0xFF615E56),
                ),
              ),
            ),
          )
        else
          SizedBox(
            height: 255,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: units.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                final unit = units[index];

                return _UnitCard(unit: unit, onTap: () => onUnitPressed(unit));
              },
            ),
          ),
      ],
    );
  }
}

class _UnitCard extends StatelessWidget {
  final PropertyUnit unit;
  final VoidCallback onTap;

  const _UnitCard({required this.unit, required this.onTap});

  static const Color _darkText = Color(0xFF1E293B);
  static const Color _brandGreen = Color(0xFF236138);
  static const Color _issueOrange = Color(0xFFC85A28);

  String get _tenancyLabel {
    switch (unit.tenancyStatus) {
      case TenancyStatus.occupied:
        return 'Occupied';
      case TenancyStatus.pendingInvite:
        return 'Pending Invite';
      case TenancyStatus.vacant:
        return 'Vacant';
      case TenancyStatus.unknown:
        return 'Status unavailable';
    }
  }

  Color get _tenancyColor {
    switch (unit.tenancyStatus) {
      case TenancyStatus.occupied:
        return _brandGreen;
      case TenancyStatus.pendingInvite:
        return _issueOrange;
      case TenancyStatus.vacant:
      case TenancyStatus.unknown:
        return const Color(0xFF615E56);
    }
  }

  IconData get _tenancyIcon {
    switch (unit.tenancyStatus) {
      case TenancyStatus.occupied:
        return Icons.check_circle_outline_rounded;
      case TenancyStatus.pendingInvite:
        return Icons.schedule_rounded;
      case TenancyStatus.vacant:
        return Icons.person_off_outlined;
      case TenancyStatus.unknown:
        return Icons.info_outline_rounded;
    }
  }

  String get _tenantLabel {
    final count = unit.tenantCount;

    if (count == null) {
      return 'Tenant count unavailable';
    }

    return count == 1 ? '1 Tenant' : '$count Tenants';
  }

  String get _issueLabel {
    if (unit.openIssues == 0) {
      return 'No Open Issues';
    }

    return unit.openIssues == 1
        ? '1 Open Issue'
        : '${unit.openIssues} Open Issues';
  }

  @override
  Widget build(BuildContext context) {
    final nickname = unit.nickname?.trim() ?? '';

    final issueColor = unit.openIssues > 0 ? _issueOrange : _brandGreen;

    return SizedBox(
      width: 240,
      child: Material(
        color: Colors.white.withValues(alpha: 0.85),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFE5EBE4)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: double.infinity,
                    height: 120,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          unit.imagePath,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) {
                            return Container(
                              color: const Color(0xFFE8F1EC),
                              child: const Icon(
                                Icons.apartment_rounded,
                                size: 50,
                                color: _brandGreen,
                              ),
                            );
                          },
                        ),

                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [Color(0x44000000), Colors.transparent],
                            ),
                          ),
                        ),

                        Positioned(
                          left: 8,
                          bottom: 8,
                          right: 8,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Color.alphaBlend(
                                  _tenancyColor.withValues(alpha: 0.10),
                                  Colors.white,
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _tenancyIcon,
                                    size: 13,
                                    color: _tenancyColor,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      _tenancyLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: 'Manrope',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: _tenancyColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: Text(
                        unit.unitNumber ?? unit.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: _brandGreen,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: _brandGreen,
                    ),
                  ],
                ),

                if (nickname.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    nickname,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _darkText,
                    ),
                  ),
                ],

                const SizedBox(height: 5),

                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: Color(0xFF615E56),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        unit.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 12,
                          color: Color(0xFF615E56),
                        ),
                      ),
                    ),
                  ],
                ),

                const Spacer(),

                const Divider(height: 18, color: Color(0xFFEAECE9)),

                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.people_alt_outlined,
                            size: 15,
                            color: _brandGreen,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              _tenantLabel,
                              maxLines: 2,
                              style: const TextStyle(
                                fontFamily: 'Manrope',
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: _darkText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 8),

                    Flexible(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Icon(
                            unit.openIssues > 0
                                ? Icons.error_outline_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 14,
                            color: issueColor,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              _issueLabel,
                              maxLines: 2,
                              style: TextStyle(
                                fontFamily: 'Manrope',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: issueColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
