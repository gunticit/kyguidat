import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Soft tinted status pill for consignment / payment / ticket statuses.
class StatusBadge extends StatelessWidget {
  final String status;
  final bool compact;

  const StatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = _resolve(status);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.smAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  static (String, Color, Color) _resolve(String status) {
    return switch (status) {
      'pending' => ('Chờ duyệt', AppColors.pending, AppColors.pendingBg),
      'approved' => ('Đã duyệt', AppColors.approved, AppColors.approvedBg),
      'selling' => ('Đang bán', AppColors.selling, AppColors.sellingBg),
      'sold' => ('Đã bán', AppColors.sold, AppColors.soldBg),
      'rejected' => ('Từ chối', AppColors.rejected, AppColors.rejectedBg),
      'cancelled' => ('Đã hủy', AppColors.cancelled, AppColors.cancelledBg),
      'deactivated' => ('Đã tắt', AppColors.deactivated, AppColors.deactivatedBg),
      'completed' => ('Thành công', AppColors.success, AppColors.successSoft),
      'failed' => ('Thất bại', AppColors.error, AppColors.errorSoft),
      'open' => ('Đang mở', AppColors.info, AppColors.infoSoft),
      'in_progress' => ('Đang xử lý', AppColors.warning, AppColors.warningSoft),
      'waiting_reply' => ('Chờ phản hồi', AppColors.info, AppColors.infoSoft),
      'resolved' => ('Đã giải quyết', AppColors.success, AppColors.successSoft),
      'closed' => ('Đã đóng', AppColors.textSecondary, AppColors.surfaceMuted),
      'active' => ('Đang hoạt động', AppColors.success, AppColors.successSoft),
      'expired' => ('Hết hạn', AppColors.error, AppColors.errorSoft),
      _ => (status, AppColors.textSecondary, AppColors.surfaceMuted),
    };
  }
}
