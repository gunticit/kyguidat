import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_error.dart';
import '../../../../core/security/content_moderation_store.dart';
import '../../../../core/security/safe_url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/khodat_button.dart';
import '../../../auth/presentation/auth_provider.dart';
import '../../../consignments/domain/consignment.dart';
import '../../../support/data/support_repository.dart';

/// Result returned when user reports or hides a listing.
class ReportListingResult {
  final bool hidden;
  final bool blockedSeller;
  final bool submittedToServer;

  const ReportListingResult({
    this.hidden = false,
    this.blockedSeller = false,
    this.submittedToServer = false,
  });
}

/// Modal sheet enabling users to report abusive/scam listings and hide/block sellers (Apple 1.2 / Play UGC).
Future<ReportListingResult?> showReportListingSheet(
  BuildContext context, {
  required Consignment property,
}) {
  return showModalBottomSheet<ReportListingResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _ReportListingSheet(property: property),
  );
}

class _ReportListingSheet extends ConsumerStatefulWidget {
  final Consignment property;

  const _ReportListingSheet({required this.property});

  @override
  ConsumerState<_ReportListingSheet> createState() =>
      _ReportListingSheetState();
}

class _ReportListingSheetState extends ConsumerState<_ReportListingSheet> {
  static const _reasons = <String>[
    'Thông tin giả mạo / Có dấu hiệu lừa đảo',
    'Giá bán hoặc pháp lý không đúng sự thật',
    'Tin trùng lặp / Spam',
    'Nội dung phản cảm / Vi phạm pháp luật',
    'Bất động sản đã bán nhưng vẫn hiển thị',
  ];

  final _noteCtl = TextEditingController();
  String _selectedReason = _reasons.first;
  bool _hideListing = true;
  bool _blockSeller = false;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _noteCtl.dispose();
    super.dispose();
  }

  String get _sellerPhone {
    final p = widget.property;
    final raw = (p.consignerPhone?.trim().isNotEmpty == true)
        ? p.consignerPhone!
        : p.sellerPhone;
    return ContentModerationState.normalizePhoneDigits(raw);
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });

    final moderation = ref.read(contentModerationProvider.notifier);
    final isAuth = ref.read(authProvider).isAuthenticated;
    final p = widget.property;
    final note = _noteCtl.text.trim();
    var sentToServer = false;

    try {
      if (isAuth) {
        final subject = '[Báo cáo vi phạm] Tin ${p.displayCode} - $_selectedReason';
        final body = StringBuffer()
          ..writeln('Báo cáo tin bất động sản vi phạm từ ứng dụng Khodat.com:')
          ..writeln('- Mã tin: ${p.displayCode} (ID: ${p.id})')
          ..writeln('- Tiêu đề: ${p.title}')
          ..writeln('- Lý do: $_selectedReason');
        if (note.isNotEmpty) {
          body.writeln('- Ghi chú bổ sung: $note');
        }
        await ref.read(supportRepositoryProvider).create({
          'subject': subject.length > 250 ? subject.substring(0, 250) : subject,
          'category': 'consignment',
          'priority': 'high',
          'message': body.toString(),
        });
        sentToServer = true;
      }

      await moderation.markReported(p.id);
      if (_hideListing) {
        await moderation.hideProperty(p.id);
      }
      if (_blockSeller && _sellerPhone.length >= 7) {
        await moderation.blockSellerPhone(_sellerPhone);
      }

      if (!mounted) return;
      Navigator.pop(
        context,
        ReportListingResult(
          hidden: _hideListing || _blockSeller,
          blockedSeller: _blockSeller,
          submittedToServer: sentToServer,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = parseApiError(e);
      });
    }
  }

  Future<void> _sendGuestEmail() async {
    final p = widget.property;
    await safeLaunchEmail(
      ApiConfig.supportEmail,
      subject: '[Báo cáo tin vi phạm] ${p.displayCode}',
      body: 'Mã tin: ${p.displayCode} (ID: ${p.id})\n'
          'Tiêu đề: ${p.title}\n'
          'Lý do: $_selectedReason\n'
          'Ghi chú: ${_noteCtl.text.trim()}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAuth = ref.watch(authProvider).isAuthenticated;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: AppRadius.pillAll,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.flag_outlined, color: AppColors.error),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Báo cáo tin ${widget.property.displayCode}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Khodat.com cam kết xử lý báo cáo vi phạm trong vòng 24 giờ và gỡ bỏ các tin giả mạo/lừa đảo.',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.errorSoft,
                  borderRadius: AppRadius.smAll,
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.error, fontSize: 12.5),
                ),
              ),
              const SizedBox(height: 10),
            ],
            RadioGroup<String>(
              groupValue: _selectedReason,
              onChanged: (val) {
                if (!_submitting && val != null) {
                  setState(() => _selectedReason = val);
                }
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: _reasons
                    .map(
                      (reason) => RadioListTile<String>(
                        value: reason,
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        activeColor: AppColors.primary,
                        title: Text(
                          reason,
                          style: const TextStyle(fontSize: 13.5),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteCtl,
              maxLines: 2,
              maxLength: 500,
              decoration: const InputDecoration(
                hintText: 'Chi tiết thêm (tùy chọn)...',
                counterText: '',
              ),
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              value: _hideListing,
              dense: true,
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.primary,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text(
                'Ẩn tin này khỏi danh sách và bản đồ ngay lập tức',
                style: TextStyle(fontSize: 13),
              ),
              onChanged: _submitting
                  ? null
                  : (v) => setState(() => _hideListing = v ?? true),
            ),
            if (_sellerPhone.length >= 7)
              CheckboxListTile(
                value: _blockSeller,
                dense: true,
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.error,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                  'Chặn tất cả tin đăng từ người bán này',
                  style: TextStyle(fontSize: 13),
                ),
                onChanged: _submitting
                    ? null
                    : (v) => setState(() => _blockSeller = v ?? false),
              ),
            const SizedBox(height: 12),
            KhodatPrimaryButton(
              label: isAuth ? 'Gửi báo cáo vi phạm' : 'Xác nhận báo cáo & Ẩn tin',
              icon: Icons.flag_rounded,
              loading: _submitting,
              onPressed: _submit,
            ),
            if (!isAuth) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _submitting ? null : _sendGuestEmail,
                icon: const Icon(Icons.mail_outline_rounded, size: 18),
                label: const Text('Gửi thêm email tới BQT (adkhodat@gmail.com)'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
