import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/admin_finance_models.dart';

Future<String?> showAdminNoteDialog(
  BuildContext context, {
  required String title,
  required String subtitle,
  required String confirmLabel,
  required bool requiredNote,
  Color confirmColor = AppColors.primary,
}) {
  final ctl = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        String? err;
        return AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(subtitle, style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 12),
              TextField(
                controller: ctl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: requiredNote ? 'Lý do *' : 'Ghi chú (tùy chọn)',
                  errorText: err,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: confirmColor),
              onPressed: () {
                final txt = ctl.text.trim();
                if (requiredNote && txt.length < 2) {
                  setState(() => err = 'Vui lòng nhập lý do');
                  return;
                }
                Navigator.pop(ctx, txt);
              },
              child: Text(confirmLabel),
            ),
          ],
        );
      },
    ),
  );
}

Future<({int amount, String note})?> showAdminTopupDialog(
  BuildContext context, {
  required String customerName,
  required double currentBalance,
}) {
  final amountCtl = TextEditingController(text: '100000');
  final noteCtl = TextEditingController();
  String? err;

  return showDialog<({int amount, String note})>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Text('Cộng tiền vào ví khách'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$customerName • Số dư: ${formatCurrency(currentBalance)}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [50000, 100000, 200000, 500000, 1000000].map((v) {
                  return ActionChip(
                    label: Text(formatCurrency(v)),
                    onPressed: () => amountCtl.text = '$v',
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Số tiền cộng (VNĐ) *',
                  suffixText: 'đ',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Ghi chú đối soát *',
                  hintText: 'VD: Khách CK trực tiếp BIDV...',
                ),
              ),
              if (err != null) ...[
                const SizedBox(height: 8),
                Text(err!, style: const TextStyle(color: AppColors.error, fontSize: 12)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Đóng')),
          FilledButton(
            onPressed: () {
              final amt = int.tryParse(amountCtl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
              final note = noteCtl.text.trim();
              if (amt < 1000) {
                setState(() => err = 'Số tiền tối thiểu 1.000 đ');
                return;
              }
              if (note.length < 2) {
                setState(() => err = 'Vui lòng nhập ghi chú đối soát');
                return;
              }
              Navigator.pop(ctx, (amount: amt, note: note));
            },
            child: const Text('Xác nhận cộng tiền'),
          ),
        ],
      ),
    ),
  );
}

Future<({String refundMode, String reason})?> showCancelPackageDialog(
  BuildContext context,
  AdminUserPackageItem item,
) {
  String mode = 'prorated';
  final reasonCtl = TextEditingController();
  String? err;

  return showDialog<({String refundMode, String reason})>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Text('Hủy gói của khách'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${item.userName} • ${item.packageName}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              Text(
                'Đã trả: ${formatCurrency(item.amountPaid)} • Còn ${item.remainingDays}/${item.totalDays} ngày',
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 10),
              RadioGroup<String>(
                groupValue: mode,
                onChanged: (v) {
                  if (v != null) setState(() => mode = v);
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RadioListTile<String>(
                      contentPadding: EdgeInsets.zero,
                      value: 'prorated',
                      title: const Text('Hoàn theo ngày còn lại', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      subtitle: Text('Hoàn: ${formatCurrency(item.proratedRefundPreview)} (làm tròn 1.000đ)', style: const TextStyle(fontSize: 12)),
                    ),
                    RadioListTile<String>(
                      contentPadding: EdgeInsets.zero,
                      value: 'full',
                      title: const Text('Hoàn toàn phần', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      subtitle: Text('Hoàn: ${formatCurrency(item.amountPaid)}', style: const TextStyle(fontSize: 12)),
                    ),
                    const RadioListTile<String>(
                      contentPadding: EdgeInsets.zero,
                      value: 'none',
                      title: Text('Không hoàn tiền', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      subtitle: Text('Hoàn: 0 đ', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: reasonCtl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Lý do hủy gói *',
                  errorText: err,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Đóng')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              final r = reasonCtl.text.trim();
              if (r.length < 2) {
                setState(() => err = 'Vui lòng nhập lý do hủy');
                return;
              }
              Navigator.pop(ctx, (refundMode: mode, reason: r));
            },
            child: const Text('Xác nhận hủy'),
          ),
        ],
      ),
    ),
  );
}
