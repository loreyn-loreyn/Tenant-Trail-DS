import 'package:material_ui/material_ui.dart';

import '../../../../backend/models/enums.dart';
import '../../../../core/theme/timeline_styles.dart';

class MaintenanceRequest {
  final String id;
  final String tenantName;
  final String unitAndProperty;
  final String priority;
  final Urgency? urgency;
  final String title;
  final String description;
  final String avatarInitials;

  const MaintenanceRequest({
    required this.id,
    required this.tenantName,
    required this.unitAndProperty,
    required this.priority,
    this.urgency,
    required this.title,
    required this.description,
    required this.avatarInitials,
  });
}

class PendingRequestsSection extends StatelessWidget {
  final List<MaintenanceRequest> requests;
  final Set<String> processingRequestIds;
  final VoidCallback onViewAllPressed;
  final ValueChanged<MaintenanceRequest> onApprove;
  final ValueChanged<MaintenanceRequest> onDecline;

  const PendingRequestsSection({
    super.key,
    required this.requests,
    this.processingRequestIds = const <String>{},
    required this.onViewAllPressed,
    required this.onApprove,
    required this.onDecline,
  });

  static const Color _brandGreen = Color(0xFF236138);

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
                'Pending Requests',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: _brandGreen,
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: onViewAllPressed,
              style: TextButton.styleFrom(
                foregroundColor: _brandGreen,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'View All',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        if (requests.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  color: _brandGreen,
                  size: 36,
                ),
                SizedBox(height: 8),
                Text(
                  'All caught up! No pending requests.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF615E56),
                  ),
                ),
              ],
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: requests.length,
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final item = requests[index];

              return _RequestCard(
                request: item,
                isProcessing: processingRequestIds.contains(item.id),
                onApprove: () => onApprove(item),
                onDecline: () => onDecline(item),
              );
            },
          ),
      ],
    );
  }
}

class _RequestCard extends StatelessWidget {
  final MaintenanceRequest request;
  final bool isProcessing;
  final VoidCallback onApprove;
  final VoidCallback onDecline;

  const _RequestCard({
    required this.request,
    required this.isProcessing,
    required this.onApprove,
    required this.onDecline,
  });

  static const Color _brandGreen = Color(0xFF236138);

  @override
  Widget build(BuildContext context) {
    final priorityColor = request.urgency?.color ?? const Color(0xFF615E56);

    final priorityIcon = switch (request.urgency) {
      Urgency.high => Icons.priority_high_rounded,
      Urgency.mid => Icons.drag_handle_rounded,
      Urgency.low => Icons.keyboard_double_arrow_down_rounded,
      null => Icons.info_outline_rounded,
    };

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: priorityColor, width: 3)),
        ),
        padding: const EdgeInsets.fromLTRB(13, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 21,
                  backgroundColor: const Color(0xFFE8F3EC),
                  child: Text(
                    request.avatarInitials,
                    style: const TextStyle(
                      fontFamily: 'Manrope',
                      fontWeight: FontWeight.w700,
                      color: _brandGreen,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.tenantName,
                        style: const TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        request.unitAndProperty,
                        style: const TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF615E56),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: priorityColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(priorityIcon, size: 14, color: priorityColor),
                      const SizedBox(width: 4),
                      Text(
                        request.priority,
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: priorityColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            Text(
              request.title,
              style: const TextStyle(
                fontFamily: 'Manrope',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),

            if (request.description.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                request.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 13,
                  height: 1.4,
                  color: Color(0xFF615E56),
                ),
              ),
            ],

            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 40,
                    child: TextButton(
                      onPressed: isProcessing ? null : onApprove,
                      style: TextButton.styleFrom(
                        backgroundColor: const Color(0xFFE6F0EA),
                        foregroundColor: _brandGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Approve',
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 40,
                    child: TextButton(
                      onPressed: isProcessing ? null : onDecline,
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: const Color(0xFF334155),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Decline',
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            if (isProcessing) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(color: _brandGreen, minHeight: 2),
            ],
          ],
        ),
      ),
    );
  }
}
