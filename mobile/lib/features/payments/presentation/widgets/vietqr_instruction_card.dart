import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/khodat_button.dart';
import '../../../../core/widgets/khodat_cached_image.dart';
import '../../../../core/widgets/khodat_card.dart';
import '../../domain/payment_models.dart';

/// Displays generated VietQR code and copyable bank transfer details.
class VietQrInstructionCard extends StatelessWidget {
  final BankTransferInfo info;
  final bool isSepay;
  final bool checkingBalance;
  final VoidCallback onCheckBalance;

  const VietQrInstructionCard({
    super.key,
    required this.info,
    required this.isSepay,
    required this.checkingBalance,
    required this.onCheckBalance,
  });

  void _copy(BuildContext context, String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã sao chép $label: $value'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final qrUrl = info.buildVietQrUrl();

    return KhodatCard(
      padding: const EdgeInsets.all(16),
      borderColor: AppColors.primary.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.qr_code_2_rounded, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isSepay
                      ? 'Quét mã VietQR — Cộng tiền tự động'
                      : 'Thông tin chuyển khoản ngân hàng',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            isSepay
                ? 'Mở ứng dụng ngân hàng bất kỳ, quét mã bên dưới. Tiền sẽ tự cộng vào ví sau 1–3 phút.'
                : 'Chuyển khoản đúng số tiền và nội dung bên dưới để quản trị viên duyệt nạp ví.',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          if (qrUrl != null) ...[
            const SizedBox(height: 14),
            Center(
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: AppRadius.mdAll,
                  border: Border.all(color: AppColors.border),
                ),
                child: KhodatCachedImage(
                  imageUrl: qrUrl,
                  width: 240,
                  height: 280,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          _CopyRow(
            label: 'Ngân hàng',
            value: info.bankName,
            onCopy: null,
          ),
          _CopyRow(
            label: 'Số tài khoản',
            value: info.accountNumber,
            onCopy: () => _copy(context, 'số tài khoản', info.accountNumber),
          ),
          _CopyRow(
            label: 'Chủ tài khoản',
            value: info.accountName,
            onCopy: null,
          ),
          _CopyRow(
            label: 'Số tiền',
            value: formatCurrency(info.amount),
            highlight: true,
            onCopy: () => _copy(context, 'số tiền', '${info.amount}'),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Nội dung chuyển khoản (BẮT BUỘC)',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      SelectableText(
                        info.transferContent,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.filled(
                  onPressed: () =>
                      _copy(context, 'nội dung CK', info.transferContent),
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  tooltip: 'Sao chép nội dung',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          KhodatPrimaryButton(
            label: 'Tôi đã chuyển khoản — Kiểm tra số dư',
            icon: Icons.verified_outlined,
            loading: checkingBalance,
            onPressed: onCheckBalance,
          ),
        ],
      ),
    );
  }
}

class _CopyRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  final VoidCallback? onCopy;

  const _CopyRow({
    required this.label,
    required this.value,
    this.highlight = false,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
                color: highlight ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
          ),
          if (onCopy != null)
            IconButton(
              onPressed: onCopy,
              icon: const Icon(Icons.copy_rounded, size: 17),
              color: AppColors.primary,
              constraints: const BoxConstraints(),
              padding: const EdgeInsets.all(6),
            ),
        ],
      ),
    );
  }
}
