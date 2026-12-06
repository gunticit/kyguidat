import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/api_config.dart';
import '../../../core/security/content_moderation_store.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/khodat_button.dart';
import '../../../core/widgets/khodat_cached_image.dart';
import '../../../core/widgets/khodat_card.dart';
import '../../auth/presentation/auth_provider.dart';
import 'widgets/profile_account_dialogs.dart';
import 'widgets/profile_dialogs.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  void _showHiddenContentDialog(BuildContext context, WidgetRef ref) {
    final moderation = ref.read(contentModerationProvider);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tin & người bán đã ẩn'),
        content: Text(
          moderation.totalHiddenRules == 0
              ? 'Bạn chưa ẩn tin đăng hoặc chặn người bán nào.'
              : 'Đang ẩn ${moderation.hiddenPropertyIds.length} tin đăng và '
                  'chặn ${moderation.blockedSellerPhones.length} người bán khỏi danh sách & bản đồ.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đóng'),
          ),
          if (moderation.totalHiddenRules > 0)
            FilledButton(
              onPressed: () async {
                await ref.read(contentModerationProvider.notifier).clearAll();
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Đã khôi phục hiển thị toàn bộ tin đã ẩn.'),
                    ),
                  );
                }
              },
              child: const Text('Khôi phục tất cả'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final moderation = ref.watch(contentModerationProvider);
    final user = authState.user;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Tài khoản')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (!authState.isAuthenticated)
            KhodatCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const KhodatLogo(height: 32),
                  const SizedBox(height: 14),
                  Text(
                    'Đăng nhập vào ${ApiConfig.appName}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Quản lý bài ký gửi, ví tiền, gói đăng bài và nhận hỗ trợ trực tiếp.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  KhodatPrimaryButton(
                    label: 'Đăng nhập',
                    onPressed: () => context.push('/login?from=/profile'),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => context.push('/register?from=/profile'),
                      child: const Text('Tạo tài khoản mới'),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            KhodatCard(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => showEditProfileDialog(context, ref),
                    child: _UserAvatar(
                      avatarUrl: normalizeImageUrl(user!.avatar),
                      initials: user.initials,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user.email,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                        ),
                        if (user.phone != null && user.phone!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            user.phone!,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => showEditProfileDialog(context, ref),
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: AppColors.primary,
                    ),
                    tooltip: 'Chỉnh sửa hồ sơ',
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            KhodatCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              elevated: false,
              child: Column(
                children: [
                  _ProfileTile(
                    icon: Icons.person_outline_rounded,
                    color: AppColors.primary,
                    label: 'Chỉnh sửa thông tin & ảnh đại diện',
                    onTap: () => showEditProfileDialog(context, ref),
                  ),
                  const Divider(indent: 56),
                  _ProfileTile(
                    icon: Icons.lock_outline_rounded,
                    color: AppColors.info,
                    label: 'Đổi mật khẩu',
                    onTap: () => showChangePasswordDialog(context, ref),
                  ),
                  const Divider(indent: 56),
                  _ProfileTile(
                    icon: Icons.support_agent_outlined,
                    color: AppColors.warning,
                    label: 'Trung tâm hỗ trợ trực tuyến',
                    onTap: () => context.push('/support'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          KhodatCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            elevated: false,
            child: Column(
              children: [
                _ProfileTile(
                  icon: Icons.home_outlined,
                  color: AppColors.primary,
                  label: 'Trang chủ',
                  onTap: () => context.go('/explore'),
                ),
                const Divider(indent: 56),
                _ProfileTile(
                  icon: Icons.visibility_off_outlined,
                  color: AppColors.textSecondary,
                  label: moderation.totalHiddenRules > 0
                      ? 'Tin & người bán đã ẩn (${moderation.totalHiddenRules})'
                      : 'Tin & người bán đã ẩn',
                  onTap: () => _showHiddenContentDialog(context, ref),
                ),
                const Divider(indent: 56),
                _ProfileTile(
                  icon: Icons.privacy_tip_outlined,
                  color: AppColors.primary,
                  label: 'Chính sách bảo mật',
                  onTap: () => context.push('/legal/privacy'),
                ),
                const Divider(indent: 56),
                _ProfileTile(
                  icon: Icons.description_outlined,
                  color: AppColors.textSecondary,
                  label: 'Điều khoản & Quy tắc cộng đồng',
                  onTap: () => context.push('/legal/terms'),
                ),
                const Divider(indent: 56),
                _ProfileTile(
                  icon: Icons.manage_accounts_outlined,
                  color: AppColors.textSecondary,
                  label: 'Chính sách xóa tài khoản',
                  onTap: () => context.push('/legal/account-deletion'),
                ),
                const Divider(indent: 56),
                _ProfileTile(
                  icon: Icons.info_outline_rounded,
                  color: AppColors.textSecondary,
                  label: 'Về ứng dụng ${ApiConfig.appName}',
                  onTap: () => showAboutKhodatDialog(context),
                ),
              ],
            ),
          ),
          if (authState.isAuthenticated) ...[
            const SizedBox(height: AppSpacing.md),
            KhodatCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              elevated: false,
              child: Column(
                children: [
                  _ProfileTile(
                    icon: Icons.logout_rounded,
                    color: AppColors.error,
                    label: 'Đăng xuất',
                    destructive: true,
                    onTap: () => showLogoutDialog(context, ref),
                  ),
                  const Divider(indent: 56),
                  _ProfileTile(
                    icon: Icons.delete_forever_outlined,
                    color: AppColors.error,
                    label: 'Xóa tài khoản',
                    destructive: true,
                    onTap: () => showDeleteAccountDialog(context, ref),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          const Center(
            child: Text(
              '${ApiConfig.appName} v${ApiConfig.appVersion} • khodat.com',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final bool destructive;
  final VoidCallback onTap;

  const _ProfileTile({
    required this.icon,
    required this.color,
    required this.label,
    this.destructive = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: AppRadius.smAll,
              ),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: destructive ? AppColors.error : AppColors.textPrimary,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _UserAvatar extends StatelessWidget {
  final String? avatarUrl;
  final String initials;

  const _UserAvatar({required this.avatarUrl, required this.initials});

  @override
  Widget build(BuildContext context) {
    if (avatarUrl != null) {
      return ClipOval(
        child: KhodatCachedImage(
          imageUrl: avatarUrl,
          width: 60,
          height: 60,
        ),
      );
    }
    return CircleAvatar(
      radius: 30,
      backgroundColor: AppColors.primarySoft,
      child: Text(
        initials,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: AppColors.primaryDark,
        ),
      ),
    );
  }
}
