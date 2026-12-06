import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_error.dart';
import '../../../core/security/safe_url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/vietnamese_price_helper.dart';
import '../../../core/widgets/khodat_card.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../core/widgets/youtube_description_view.dart';
import '../../home/presentation/widgets/property_gallery_carousel.dart';
import '../data/consignment_repository.dart';
import '../domain/consignment.dart';
import 'widgets/consignment_action_dialogs.dart';

/// Authenticated owner view for a consignment: status, expiry, quick actions, and history.
class MyConsignmentDetailScreen extends ConsumerStatefulWidget {
  final int consignmentId;
  final Consignment? initialConsignment;

  const MyConsignmentDetailScreen({
    super.key,
    required this.consignmentId,
    this.initialConsignment,
  });

  @override
  ConsumerState<MyConsignmentDetailScreen> createState() =>
      _MyConsignmentDetailScreenState();
}

class _MyConsignmentDetailScreenState
    extends ConsumerState<MyConsignmentDetailScreen> {
  Consignment? _item;
  List<Map<String, dynamic>> _history = const [];
  bool _loading = true;
  bool _busy = false;
  bool _hasChanges = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _item = widget.initialConsignment;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _item == null;
      _error = null;
    });
    try {
      final repo = ref.read(consignmentRepositoryProvider);
      final results = await Future.wait([
        repo.getMyById(widget.consignmentId),
        repo.getHistory(widget.consignmentId).catchError((_) => <Map<String, dynamic>>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _item = results[0] as Consignment;
        _history = results[1] as List<Map<String, dynamic>>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = parseApiError(e);
        _loading = false;
      });
    }
  }

  Future<void> _handleActionError(Object e) async {
    if (!mounted) return;
    if (e is DioException) {
      final code = e.response?.data is Map
          ? e.response?.data['code']?.toString()
          : null;
      final status = e.response?.statusCode;
      if (code == 'no_active_package' ||
          code == 'NO_ACTIVE_PACKAGE' ||
          (status == 403 && parseApiError(e).toLowerCase().contains('gói'))) {
        final goPackages = await showRequirePackageDialog(
          context,
          message: parseApiError(e),
        );
        if (goPackages && mounted) context.push('/packages');
        return;
      }
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(parseApiError(e)),
        backgroundColor: AppColors.error,
      ),
    );
  }

  Future<void> _onUpdatePrice() async {
    final item = _item;
    if (item == null || _busy) return;
    final newPrice = await showUpdatePriceDialog(
      context,
      currentPrice: item.price,
    );
    if (newPrice == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final updated = await ref
          .read(consignmentRepositoryProvider)
          .updatePrice(item.id, newPrice);
      if (!mounted) return;
      _hasChanges = true;
      setState(() {
        _item = updated;
        _busy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cập nhật giá bán thành công!'),
          backgroundColor: AppColors.primaryDark,
        ),
      );
      _load();
    } catch (e) {
      if (mounted) setState(() => _busy = false);
      await _handleActionError(e);
    }
  }

  Future<void> _onEdit() async {
    final item = _item;
    if (item == null || _busy) return;
    final updated = await context.push<Consignment>(
      '/consignments/${item.id}/edit',
      extra: item,
    );
    if (updated != null && mounted) {
      _hasChanges = true;
      setState(() => _item = updated);
      _load();
    }
  }

  Future<void> _onReactivate() async {
    final item = _item;
    if (item == null || _busy) return;
    final confirmed = await showConfirmActionDialog(
      context,
      title: 'Mở lại tin đăng?',
      message:
          'Tin sẽ được kích hoạt bán lại trên sàn tối đa 30 ngày (theo hạn gói đăng bài còn lại của bạn).',
      confirmLabel: 'Mở lại ngay',
    );
    if (!confirmed || !mounted) return;

    setState(() => _busy = true);
    try {
      final updated =
          await ref.read(consignmentRepositoryProvider).reactivate(item.id);
      if (!mounted) return;
      _hasChanges = true;
      setState(() {
        _item = updated;
        _busy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã mở lại tin đăng thành công!'),
          backgroundColor: AppColors.primaryDark,
        ),
      );
      _load();
    } catch (e) {
      if (mounted) setState(() => _busy = false);
      await _handleActionError(e);
    }
  }

  Future<void> _onCancel() async {
    final item = _item;
    if (item == null || _busy) return;
    final confirmed = await showConfirmActionDialog(
      context,
      title: 'Hủy tin ký gửi?',
      message: 'Tin sẽ ngừng hiển thị trên sàn giao dịch và không thể chỉnh sửa tiếp.',
      confirmLabel: 'Xác nhận hủy',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(consignmentRepositoryProvider).cancel(item.id);
      if (!mounted) return;
      _hasChanges = true;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã hủy tin ký gửi.')),
      );
      setState(() => _busy = false);
      _load();
    } catch (e) {
      if (mounted) setState(() => _busy = false);
      await _handleActionError(e);
    }
  }

  Future<void> _onDelete() async {
    final item = _item;
    if (item == null || _busy) return;
    final confirmed = await showConfirmActionDialog(
      context,
      title: 'Xóa tin ký gửi?',
      message:
          'Tin sẽ bị xóa khỏi danh sách của bạn. Nếu tin hợp lệ hoàn lượt, hệ thống sẽ hoàn lại 1 lượt đăng bài.',
      confirmLabel: 'Xóa tin',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(consignmentRepositoryProvider).delete(item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã xóa tin ký gửi.'),
          backgroundColor: AppColors.primaryDark,
        ),
      );
      context.pop(true);
    } catch (e) {
      if (mounted) setState(() => _busy = false);
      await _handleActionError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.pop(_hasChanges);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(item != null ? 'Tin ${item.displayCode}' : 'Chi tiết tin'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            onPressed: () => context.pop(_hasChanges),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _busy ? null : _load,
            ),
          ],
        ),
        body: _loading
            ? ListView(
                padding: const EdgeInsets.all(20),
                children: const [
                  ShimmerBox(width: double.infinity, height: 220, radius: 16),
                  SizedBox(height: 16),
                  ShimmerBox(width: double.infinity, height: 120, radius: 16),
                ],
              )
            : _error != null || item == null
                ? StatePlaceholderView(
                    icon: Icons.error_outline_rounded,
                    title: 'Không tải được chi tiết tin',
                    subtitle: _error ?? 'Không tìm thấy tin ký gửi.',
                    buttonLabel: 'Thử lại',
                    onButtonPressed: _load,
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    color: AppColors.primary,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                      children: [
                        if (item.galleryImages.isNotEmpty) ...[
                          ClipRRect(
                            borderRadius: AppRadius.lgAll,
                            child: PropertyGalleryCarousel(
                              images: item.galleryImages,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        _buildSummaryCard(item),
                        if (item.status == 'rejected' &&
                            item.rejectReason != null &&
                            item.rejectReason!.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.md),
                          _RejectReasonCard(reason: item.rejectReason!),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        _buildActionsCard(item),
                        const SizedBox(height: AppSpacing.md),
                        _buildDetailsCard(item),
                        const SizedBox(height: AppSpacing.md),
                        _HistoryTimelineCard(history: _history),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildSummaryCard(Consignment item) {
    final eff = item.effectiveStatus;
    final days = item.daysRemaining;
    return KhodatCard(
      padding: const EdgeInsets.all(16),
      elevated: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge(status: eff),
              if (item.code != null && item.code!.isNotEmpty)
                Text(
                  item.code!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              if (days != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: days <= 3 ? AppColors.errorSoft : AppColors.infoSoft,
                    borderRadius: AppRadius.pillAll,
                  ),
                  child: Text(
                    days > 0 ? 'Còn $days ngày hiển thị' : 'Hết hạn hôm nay',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: days <= 3 ? AppColors.error : AppColors.info,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(item.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            formatCompactPrice(item.price),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            priceToVietnameseWords(item.price),
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          if (item.minPrice != null && item.minPrice! > 0) ...[
            const SizedBox(height: 6),
            Text(
              'Giá tối thiểu: ${formatCompactPrice(item.minPrice)}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  item.address,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          if (item.expiresAt != null && item.expiresAt!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.event_outlined,
                  size: 15,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 6),
                Text(
                  'Hạn hiển thị: ${formatDate(item.expiresAt)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionsCard(Consignment item) {
    final eff = item.effectiveStatus;
    final canEdit = item.status == 'pending' || item.status == 'rejected';
    final canUpdatePrice =
        (eff == 'approved' || eff == 'selling') && !item.isExpired;
    final canReactivate = eff == 'deactivated' || item.isExpired;
    final canCancel = item.status == 'pending' ||
        item.status == 'approved' ||
        item.status == 'selling';
    final canViewPublic = eff == 'selling' || eff == 'approved';

    return KhodatCard(
      padding: const EdgeInsets.all(14),
      elevated: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Thao tác nhanh',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (canViewPublic)
                OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => context.push(
                            '/property/${Uri.encodeComponent(item.detailSlugOrId)}',
                            extra: item,
                          ),
                  icon: const Icon(Icons.public_rounded, size: 17),
                  label: const Text('Xem trên sàn'),
                ),
              if (canEdit)
                FilledButton.icon(
                  onPressed: _busy ? null : _onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Chỉnh sửa tin'),
                ),
              if (canUpdatePrice)
                FilledButton.icon(
                  onPressed: _busy ? null : _onUpdatePrice,
                  icon: const Icon(Icons.sell_outlined, size: 17),
                  label: const Text('Đổi giá bán'),
                ),
              if (canReactivate)
                FilledButton.icon(
                  onPressed: _busy ? null : _onReactivate,
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('Mở lại tin (30 ngày)'),
                ),
              if (canCancel)
                OutlinedButton.icon(
                  onPressed: _busy ? null : _onCancel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.warning,
                    side: const BorderSide(color: AppColors.warning),
                  ),
                  icon: const Icon(Icons.cancel_outlined, size: 17),
                  label: const Text('Hủy tin'),
                ),
              OutlinedButton.icon(
                onPressed: _busy ? null : _onDelete,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 17),
                label: const Text('Xóa tin'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard(Consignment item) {
    return KhodatCard(
      padding: const EdgeInsets.all(16),
      elevated: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Thông tin chi tiết',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          const SizedBox(height: 10),
          _InfoRow(label: 'SĐT liên hệ', value: item.sellerPhone),
          _InfoRow(label: 'Ngày tạo', value: formatDateTime(item.createdAt)),
          if (item.googleMapLink != null && item.googleMapLink!.isNotEmpty) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => safeLaunchExternalUrl(item.googleMapLink),
              icon: const Icon(Icons.map_outlined, size: 18),
              label: const Text('Mở link Google Maps'),
            ),
          ],
          if (item.description != null && item.description!.isNotEmpty) ...[
            const Divider(height: 24),
            const Text(
              'Mô tả',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            const SizedBox(height: 6),
            YoutubeDescriptionView(
              text: item.description!,
              textStyle: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: AppColors.textPrimary,
              ),
            ),
          ],
          if (item.noteToAdmin != null && item.noteToAdmin!.isNotEmpty) ...[
            const Divider(height: 24),
            const Text(
              'Ghi chú riêng (chỉ bạn thấy)',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              item.noteToAdmin!,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RejectReasonCard extends StatelessWidget {
  final String reason;
  const _RejectReasonCard({required this.reason});

  @override
  Widget build(BuildContext context) {
    return KhodatCard(
      padding: const EdgeInsets.all(14),
      color: AppColors.errorSoft,
      borderColor: AppColors.error.withValues(alpha: 0.35),
      elevated: false,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.report_problem_outlined, color: AppColors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Lý do từ chối duyệt',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.error,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  reason,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryTimelineCard extends StatelessWidget {
  final List<Map<String, dynamic>> history;
  const _HistoryTimelineCard({required this.history});

  @override
  Widget build(BuildContext context) {
    return KhodatCard(
      padding: const EdgeInsets.all(16),
      elevated: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Lịch sử cập nhật',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          const SizedBox(height: 12),
          if (history.isEmpty)
            const Text(
              'Chưa có lịch sử thay đổi nào.',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            )
          else
            ...history.map((h) {
              final status = h['status']?.toString() ?? 'pending';
              final note = h['note']?.toString() ?? '';
              final changedBy = h['changed_by'] is Map
                  ? h['changed_by']['name']?.toString()
                  : null;
              final createdAt = formatDateTime(h['created_at']?.toString());
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              StatusBadge(status: status),
                              Text(
                                createdAt,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          if (note.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              note,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                          if (changedBy != null && changedBy.isNotEmpty)
                            Text(
                              'Bởi: $changedBy',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
