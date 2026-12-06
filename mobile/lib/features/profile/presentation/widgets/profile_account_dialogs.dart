import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/api_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/khodat_button.dart';
import '../../../auth/presentation/auth_provider.dart';
import 'profile_dialogs.dart';

Future<void> showLogoutDialog(BuildContext context, WidgetRef ref) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Đăng xuất'),
      content:
          const Text('Bạn có chắc chắn muốn đăng xuất khỏi tài khoản này?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Hủy'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Đăng xuất'),
        ),
      ],
    ),
  );
  if (confirmed == true) {
    await ref.read(authProvider.notifier).logout();
    if (context.mounted) context.go('/explore');
  }
}

void showDeleteAccountDialog(BuildContext context, WidgetRef ref) {
  showDialog<void>(
    context: context,
    builder: (_) => _DeleteAccountDialog(
      onDelete: ({String? password, String? confirm}) => ref
          .read(authProvider.notifier)
          .deleteAccount(password: password, confirm: confirm),
      onViewPolicy: () => context.push('/legal/account-deletion'),
      onDeleted: () {
        if (context.mounted) context.go('/explore');
      },
    ),
  );
}

class _DeleteAccountDialog extends StatefulWidget {
  final Future<String?> Function({String? password, String? confirm}) onDelete;
  final VoidCallback onViewPolicy;
  final VoidCallback onDeleted;

  const _DeleteAccountDialog({
    required this.onDelete,
    required this.onViewPolicy,
    required this.onDeleted,
  });

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _passCtl = TextEditingController();
  bool _socialAccountMode = false;
  String? _errorMsg;
  bool _loading = false;

  @override
  void dispose() {
    _passCtl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final input = _passCtl.text.trim();
    if (_socialAccountMode) {
      if (input.toUpperCase() != 'XOA' && input.toUpperCase() != 'DELETE') {
        setState(() => _errorMsg = 'Vui lòng gõ chính xác "XOA" để xác nhận');
        return;
      }
    } else if (input.isEmpty) {
      setState(() => _errorMsg = 'Vui lòng nhập mật khẩu để xác nhận');
      return;
    }

    setState(() {
      _loading = true;
      _errorMsg = null;
    });
    final err = _socialAccountMode
        ? await widget.onDelete(confirm: input.toUpperCase())
        : await widget.onDelete(password: _passCtl.text);
    if (!mounted) return;
    if (err == null) {
      Navigator.pop(context);
      widget.onDeleted();
    } else {
      setState(() {
        _loading = false;
        _errorMsg = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 22),
          SizedBox(width: 8),
          Text('Xóa tài khoản'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.errorSoft,
                borderRadius: AppRadius.mdAll,
              ),
              child: const Text(
                'Hành động này không thể hoàn tác. Dữ liệu sẽ bị xóa vĩnh viễn ngay lập tức:\n'
                '• Hồ sơ cá nhân, email, SĐT, ảnh đại diện\n'
                '• Toàn bộ tin ký gửi & ví tài khoản\n'
                '• Mọi phiên đăng nhập trên thiết bị khác',
                style: TextStyle(
                  color: AppColors.error,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_errorMsg != null) ProfileDialogErrorBanner(_errorMsg!),
            TextField(
              controller: _passCtl,
              obscureText: !_socialAccountMode,
              decoration: InputDecoration(
                labelText: _socialAccountMode
                    ? 'Gõ XOA để xác nhận xóa vĩnh viễn'
                    : 'Nhập mật khẩu để xác nhận',
                prefixIcon: Icon(
                  _socialAccountMode
                      ? Icons.verified_user_outlined
                      : Icons.lock_outline_rounded,
                ),
              ),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: _loading
                  ? null
                  : () {
                      _passCtl.clear();
                      setState(() {
                        _socialAccountMode = !_socialAccountMode;
                        _errorMsg = null;
                      });
                    },
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: Text(
                _socialAccountMode
                    ? 'Xác nhận bằng mật khẩu tài khoản'
                    : 'Tài khoản đăng nhập Google/Facebook/Zalo?',
                style: const TextStyle(fontSize: 12.5),
              ),
            ),
            TextButton(
              onPressed: _loading
                  ? null
                  : () {
                      Navigator.pop(context);
                      widget.onViewPolicy();
                    },
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: const Text(
                'Xem chi tiết Chính sách xóa tài khoản',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          onPressed: _loading ? null : _submit,
          child: _loading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text('Xóa vĩnh viễn'),
        ),
      ],
    );
  }
}

void showAboutKhodatDialog(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const KhodatLogo(height: 32),
          const SizedBox(height: 14),
          Text(
            ApiConfig.appName,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          const Text(
            'Phiên bản ${ApiConfig.appVersion}',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 14),
          const Text(
            ApiConfig.appSlogan,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.5, height: 1.45),
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 10),
          const _InfoLine(Icons.phone_outlined, ApiConfig.supportHotline),
          const SizedBox(height: 6),
          const _InfoLine(Icons.mail_outline_rounded, ApiConfig.supportEmail),
          const SizedBox(height: 6),
          const _InfoLine(Icons.language_rounded, 'khodat.com'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Đóng'),
        ),
      ],
    ),
  );
}

class _InfoLine extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoLine(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style:
                const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}
