import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/auth_provider.dart';

/// Prompts user to save a valid phone number before using Sepay auto-credit VietQR.
Future<String?> showPhoneRequiredDialog(BuildContext context, WidgetRef ref) {
  return showDialog<String>(
    context: context,
    builder: (_) => _PhoneRequiredDialog(
      onSave: (phone) async {
        final user = ref.read(authProvider).user;
        return ref.read(authProvider.notifier).updateProfile(
              name: user?.name ?? 'Thành viên Khodat.com',
              phone: phone,
            );
      },
    ),
  );
}

class _PhoneRequiredDialog extends StatefulWidget {
  final Future<String?> Function(String phone) onSave;

  const _PhoneRequiredDialog({required this.onSave});

  @override
  State<_PhoneRequiredDialog> createState() => _PhoneRequiredDialogState();
}

class _PhoneRequiredDialogState extends State<_PhoneRequiredDialog> {
  final _phoneCtl = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _phoneCtl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final phone = _phoneCtl.text.trim();
    if (!RegExp(r'^0[35789][0-9]{8}$').hasMatch(phone)) {
      setState(() => _error = 'Nhập SĐT di động Việt Nam hợp lệ (10 số, VD: 0901234567).');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final err = await widget.onSave(phone);
    if (!mounted) return;
    if (err == null) {
      Navigator.pop(context, phone);
    } else {
      setState(() {
        _saving = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Cập nhật số điện thoại'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Nạp tiền VietQR tự động (Sepay) cần số điện thoại trong nội dung chuyển khoản để hệ thống cộng tiền vào đúng ví của bạn trong 1–3 phút.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneCtl,
            autofocus: true,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            decoration: InputDecoration(
              labelText: 'Số điện thoại của bạn',
              hintText: '0901234567',
              prefixIcon: const Icon(Icons.phone_outlined),
              errorText: _error,
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text('Lưu & Tạo QR'),
        ),
      ],
    );
  }
}
