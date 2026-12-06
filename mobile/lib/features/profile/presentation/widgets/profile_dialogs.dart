import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/network/api_error.dart';
import '../../../../core/network/upload_repository.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/khodat_cached_image.dart';
import '../../../auth/presentation/auth_provider.dart';

/// Edit profile modal dialog with WebP avatar upload and proper controller disposal.
void showEditProfileDialog(BuildContext context, WidgetRef ref) {
  final user = ref.read(authProvider).user;
  showDialog<void>(
    context: context,
    builder: (_) => _EditProfileDialog(
      initialName: user?.name ?? '',
      initialPhone: user?.phone ?? '',
      initialAvatar: user?.avatar,
      initials: user?.initials ?? 'K',
      onUploadAvatar: (file, cancelToken) => ref
          .read(uploadRepositoryProvider)
          .uploadOptimizedImage(
            file,
            directory: 'avatars',
            cancelToken: cancelToken,
          ),
      onSave: (name, phone, avatar) => ref
          .read(authProvider.notifier)
          .updateProfile(name: name, phone: phone, avatar: avatar),
    ),
  );
}

/// Change password dialog with proper TextEditingController lifecycle cleanup.
void showChangePasswordDialog(BuildContext context, WidgetRef ref) {
  showDialog<void>(
    context: context,
    builder: (_) => _ChangePasswordDialog(
      onSubmit: (current, next, confirm) => ref
          .read(authProvider.notifier)
          .changePassword(
            currentPassword: current,
            newPassword: next,
            confirmPassword: confirm,
          ),
    ),
  );
}

class _EditProfileDialog extends StatefulWidget {
  final String initialName;
  final String initialPhone;
  final String? initialAvatar;
  final String initials;
  final Future<String> Function(XFile file, CancelToken cancelToken)
      onUploadAvatar;
  final Future<String?> Function(String name, String phone, String? avatar)
      onSave;

  const _EditProfileDialog({
    required this.initialName,
    required this.initialPhone,
    required this.initialAvatar,
    required this.initials,
    required this.onUploadAvatar,
    required this.onSave,
  });

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  final _picker = ImagePicker();
  late final TextEditingController _nameCtl;
  late final TextEditingController _phoneCtl;
  CancelToken? _uploadCancelToken;
  String? _avatarUrl;
  String? _errorMsg;
  bool _uploadingAvatar = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _nameCtl = TextEditingController(text: widget.initialName);
    _phoneCtl = TextEditingController(text: widget.initialPhone);
    _avatarUrl = widget.initialAvatar;
  }

  @override
  void dispose() {
    _uploadCancelToken?.cancel();
    _nameCtl.dispose();
    _phoneCtl.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    if (_uploadingAvatar || _loading) return;
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      _uploadCancelToken?.cancel();
      final token = CancelToken();
      _uploadCancelToken = token;

      setState(() {
        _uploadingAvatar = true;
        _errorMsg = null;
      });
      final uploadedUrl = await widget.onUploadAvatar(picked, token);
      if (!mounted) return;
      setState(() {
        _avatarUrl = uploadedUrl;
        _uploadingAvatar = false;
      });
    } catch (e) {
      if (e is DioException && e.type == DioExceptionType.cancel) return;
      if (!mounted) return;
      setState(() {
        _uploadingAvatar = false;
        _errorMsg = parseApiError(e);
      });
    }
  }

  Future<void> _submit() async {
    if (_nameCtl.text.trim().isEmpty) {
      setState(() => _errorMsg = 'Vui lòng nhập họ và tên');
      return;
    }
    setState(() {
      _loading = true;
      _errorMsg = null;
    });
    final err = await widget.onSave(
      _nameCtl.text.trim(),
      _phoneCtl.text.trim(),
      _avatarUrl,
    );
    if (!mounted) return;
    if (err == null) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cập nhật hồ sơ thành công')),
      );
    } else {
      setState(() {
        _loading = false;
        _errorMsg = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final normalizedAvatar = normalizeImageUrl(_avatarUrl);

    return AlertDialog(
      title: const Text('Chỉnh sửa hồ sơ'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_errorMsg != null) ProfileDialogErrorBanner(_errorMsg!),
            GestureDetector(
              onTap: _pickAvatar,
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  ClipOval(
                    child: SizedBox(
                      width: 78,
                      height: 78,
                      child: _uploadingAvatar
                          ? const ColoredBox(
                              color: AppColors.primarySoft,
                              child: Center(
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                            )
                          : normalizedAvatar != null
                              ? KhodatCachedImage(
                                  imageUrl: normalizedAvatar,
                                  width: 78,
                                  height: 78,
                                )
                              : ColoredBox(
                                  color: AppColors.primarySoft,
                                  child: Center(
                                    child: Text(
                                      widget.initials,
                                      style: const TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                                  ),
                                ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Chạm để đổi ảnh đại diện',
              style: TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nameCtl,
              decoration: const InputDecoration(
                labelText: 'Họ và tên',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneCtl,
              readOnly: widget.initialPhone.trim().isNotEmpty,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Số điện thoại',
                hintText: '0901234567',
                prefixIcon: const Icon(Icons.phone_outlined),
                suffixIcon: widget.initialPhone.trim().isNotEmpty
                    ? const Icon(
                        Icons.lock_outline_rounded,
                        size: 18,
                        color: AppColors.textMuted,
                      )
                    : null,
                fillColor: widget.initialPhone.trim().isNotEmpty
                    ? AppColors.surfaceMuted
                    : null,
                helperText: widget.initialPhone.trim().isNotEmpty
                    ? 'Số điện thoại đã đăng ký không thể thay đổi'
                    : null,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: (_loading || _uploadingAvatar)
              ? null
              : () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: (_loading || _uploadingAvatar) ? null : _submit,
          child: _loading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text('Lưu thay đổi'),
        ),
      ],
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  final Future<String?> Function(String current, String next, String confirm)
      onSubmit;

  const _ChangePasswordDialog({required this.onSubmit});

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _currentCtl = TextEditingController();
  final _newCtl = TextEditingController();
  final _confirmCtl = TextEditingController();
  String? _errorMsg;
  bool _loading = false;

  @override
  void dispose() {
    _currentCtl.dispose();
    _newCtl.dispose();
    _confirmCtl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_currentCtl.text.isEmpty || _newCtl.text.isEmpty) {
      setState(() => _errorMsg = 'Vui lòng nhập đầy đủ thông tin');
      return;
    }
    if (_newCtl.text.length < 8) {
      setState(() => _errorMsg = 'Mật khẩu mới tối thiểu 8 ký tự');
      return;
    }
    if (_newCtl.text != _confirmCtl.text) {
      setState(() => _errorMsg = 'Mật khẩu xác nhận không khớp');
      return;
    }
    setState(() {
      _loading = true;
      _errorMsg = null;
    });
    final err = await widget.onSubmit(
      _currentCtl.text,
      _newCtl.text,
      _confirmCtl.text,
    );
    if (!mounted) return;
    if (err == null) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đổi mật khẩu thành công')),
      );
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
      title: const Text('Đổi mật khẩu'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_errorMsg != null) ProfileDialogErrorBanner(_errorMsg!),
            TextField(
              controller: _currentCtl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Mật khẩu hiện tại',
                prefixIcon: Icon(Icons.lock_outline_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _newCtl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Mật khẩu mới (tối thiểu 8 ký tự)',
                prefixIcon: Icon(Icons.lock_outline_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _confirmCtl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Xác nhận mật khẩu mới',
                prefixIcon: Icon(Icons.lock_outline_rounded),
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
          onPressed: _loading ? null : _submit,
          child: const Text('Đổi mật khẩu'),
        ),
      ],
    );
  }
}

class ProfileDialogErrorBanner extends StatelessWidget {
  final String message;

  const ProfileDialogErrorBanner(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.errorSoft,
        borderRadius: AppRadius.smAll,
      ),
      child: Text(
        message,
        style: const TextStyle(color: AppColors.error, fontSize: 13),
      ),
    );
  }
}
