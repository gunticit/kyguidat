import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/khodat_button.dart';
import '../../../core/widgets/khodat_card.dart';
import '../data/auth_repository.dart';

/// Two-step password recovery screen (`POST /auth/forgot-password` & `/auth/reset-password`).
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();
  final _emailCtl = TextEditingController();
  final _tokenCtl = TextEditingController();
  final _passwordCtl = TextEditingController();
  final _confirmCtl = TextEditingController();

  bool _codeSent = false;
  bool _loading = false;
  bool _obscure = true;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _emailCtl.dispose();
    _tokenCtl.dispose();
    _passwordCtl.dispose();
    _confirmCtl.dispose();
    super.dispose();
  }

  Future<void> _sendResetEmail() async {
    if (!_emailFormKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .forgotPassword(_emailCtl.text.trim());
      if (!mounted) return;
      setState(() {
        _loading = false;
        _codeSent = true;
        _info =
            'Đã gửi hướng dẫn & mã xác nhận đến ${_emailCtl.text.trim()}. Vui lòng kiểm tra hộp thư (kể cả mục Spam).';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = parseApiError(e);
      });
    }
  }

  Future<void> _submitReset() async {
    if (!_resetFormKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).resetPassword(
            email: _emailCtl.text.trim(),
            token: _tokenCtl.text.trim(),
            password: _passwordCtl.text,
            passwordConfirmation: _confirmCtl.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đặt lại mật khẩu thành công! Hãy đăng nhập lại.'),
          backgroundColor: AppColors.primaryDark,
        ),
      );
      context.go('/login');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = parseApiError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Quên mật khẩu'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: KhodatLogo(height: 32)),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    _codeSent ? 'Đặt lại mật khẩu mới' : 'Khôi phục mật khẩu',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.displayMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _codeSent
                        ? 'Nhập mã xác nhận từ email và mật khẩu mới của bạn.'
                        : 'Nhập email đã đăng ký tài khoản Khodat.com để nhận mã đặt lại mật khẩu.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  KhodatCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_info != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: AppRadius.mdAll,
                            ),
                            child: Text(
                              _info!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        if (_error != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.errorSoft,
                              borderRadius: AppRadius.mdAll,
                            ),
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.error,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        if (!_codeSent)
                          Form(
                            key: _emailFormKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Email đăng ký',
                                  style: Theme.of(context).textTheme.labelLarge,
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _emailCtl,
                                  keyboardType: TextInputType.emailAddress,
                                  decoration: const InputDecoration(
                                    hintText: 'email@khodat.com',
                                    prefixIcon: Icon(Icons.mail_outline_rounded),
                                  ),
                                  validator: (v) => (v == null || !v.contains('@'))
                                      ? 'Vui lòng nhập email hợp lệ'
                                      : null,
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                KhodatPrimaryButton(
                                  label: 'Gửi mã khôi phục',
                                  loading: _loading,
                                  onPressed: _sendResetEmail,
                                ),
                                const SizedBox(height: 8),
                                TextButton(
                                  onPressed: _loading
                                      ? null
                                      : () => setState(() => _codeSent = true),
                                  child: const Text('Đã có mã đặt lại mật khẩu?'),
                                ),
                              ],
                            ),
                          )
                        else
                          Form(
                            key: _resetFormKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextFormField(
                                  controller: _emailCtl,
                                  keyboardType: TextInputType.emailAddress,
                                  decoration: const InputDecoration(
                                    labelText: 'Email',
                                    prefixIcon: Icon(Icons.mail_outline_rounded),
                                  ),
                                  validator: (v) => (v == null || !v.contains('@'))
                                      ? 'Vui lòng nhập email hợp lệ'
                                      : null,
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _tokenCtl,
                                  decoration: const InputDecoration(
                                    labelText: 'Mã xác nhận (Token từ email)',
                                    prefixIcon: Icon(Icons.vpn_key_outlined),
                                  ),
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? 'Vui lòng nhập mã xác nhận'
                                          : null,
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _passwordCtl,
                                  obscureText: _obscure,
                                  decoration: InputDecoration(
                                    labelText: 'Mật khẩu mới (tối thiểu 8 ký tự)',
                                    prefixIcon:
                                        const Icon(Icons.lock_outline_rounded),
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscure
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                      ),
                                      onPressed: () =>
                                          setState(() => _obscure = !_obscure),
                                    ),
                                  ),
                                  validator: (v) => (v == null || v.length < 8)
                                      ? 'Mật khẩu tối thiểu 8 ký tự'
                                      : null,
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _confirmCtl,
                                  obscureText: _obscure,
                                  decoration: const InputDecoration(
                                    labelText: 'Xác nhận mật khẩu mới',
                                    prefixIcon: Icon(Icons.lock_outline_rounded),
                                  ),
                                  validator: (v) => v != _passwordCtl.text
                                      ? 'Mật khẩu xác nhận không khớp'
                                      : null,
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                KhodatPrimaryButton(
                                  label: 'Đặt lại mật khẩu',
                                  loading: _loading,
                                  onPressed: _submitReset,
                                ),
                                const SizedBox(height: 8),
                                TextButton(
                                  onPressed: _loading
                                      ? null
                                      : () => setState(() {
                                            _codeSent = false;
                                            _error = null;
                                          }),
                                  child: const Text('Gửi lại email khác'),
                                ),
                              ],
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
      ),
    );
  }
}
