import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/api_config.dart';
import '../../../core/config/store_policy_config.dart';
import '../../../core/network/api_error.dart';
import '../../../core/security/safe_url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/vietnamese_price_helper.dart';
import '../../../core/widgets/khodat_button.dart';
import '../../../core/widgets/khodat_card.dart';
import '../../../core/widgets/youtube_description_view.dart';
import '../../auth/presentation/auth_provider.dart';
import '../data/consignment_repository.dart';
import '../domain/consignment.dart';
import '../domain/posting_quota.dart';
import 'widgets/ai_quick_post_card.dart';
import 'widgets/consignment_image_picker.dart';

/// Create or Edit consignment screen aligned with `StoreConsignmentRequest`.
class CreateEditConsignmentScreen extends ConsumerStatefulWidget {
  final int? consignmentId;
  final Consignment? initialConsignment;

  const CreateEditConsignmentScreen({
    super.key,
    this.consignmentId,
    this.initialConsignment,
  });

  bool get isEditing => consignmentId != null;

  @override
  ConsumerState<CreateEditConsignmentScreen> createState() =>
      _CreateEditConsignmentScreenState();
}

class _CreateEditConsignmentScreenState
    extends ConsumerState<CreateEditConsignmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtl = TextEditingController();
  final _addressCtl = TextEditingController();
  final _priceCtl = TextEditingController();
  final _phoneCtl = TextEditingController();
  final _mapLinkCtl = TextEditingController();
  final _youtubeLinkCtl = TextEditingController();
  final _descCtl = TextEditingController();
  final _noteCtl = TextEditingController();

  List<String> _images = const [];
  PostingQuota? _quota;
  bool _loadingInit = false;
  bool _submitting = false;
  bool _phoneLocked = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final userPhone = (ref.read(authProvider).user?.phone ?? '').trim();
    if (userPhone.isNotEmpty) {
      _phoneLocked = true;
    }
    if (widget.initialConsignment != null) {
      _fillFromConsignment(widget.initialConsignment!);
      if (_phoneLocked) _phoneCtl.text = userPhone;
    } else if (userPhone.isNotEmpty) {
      _phoneCtl.text = userPhone;
    }
    _initData();
  }

  @override
  void dispose() {
    _titleCtl.dispose();
    _addressCtl.dispose();
    _priceCtl.dispose();
    _phoneCtl.dispose();
    _mapLinkCtl.dispose();
    _youtubeLinkCtl.dispose();
    _descCtl.dispose();
    _noteCtl.dispose();
    super.dispose();
  }

  void _fillFromConsignment(Consignment c) {
    _titleCtl.text = c.title;
    _addressCtl.text = c.address;
    if (c.price > 0) _priceCtl.text = formatDigitsWithDots('${c.price.round()}');
    final userPhone = (ref.read(authProvider).user?.phone ?? '').trim();
    _phoneCtl.text = userPhone.isNotEmpty ? userPhone : c.sellerPhone;
    _mapLinkCtl.text = c.googleMapLink ?? '';
    final rawDesc = c.description ?? '';
    _descCtl.text = rawDesc;
    final ytLinks = extractYoutubeLinks(rawDesc);
    if (ytLinks.isNotEmpty && _youtubeLinkCtl.text.isEmpty) {
      _youtubeLinkCtl.text = ytLinks.first.$1;
    }
    _noteCtl.text = c.noteToAdmin ?? '';
    _images = List<String>.from(c.galleryImages);
  }

  Future<void> _initData() async {
    final repo = ref.read(consignmentRepositoryProvider);
    setState(() => _loadingInit = true);
    try {
      if (widget.isEditing && widget.initialConsignment == null) {
        final detail = await repo.getMyById(widget.consignmentId!);
        if (!mounted) return;
        _fillFromConsignment(detail);
      } else if (!widget.isEditing) {
        final rawQuota = await repo.getPostingQuota();
        if (!mounted) return;
        _quota = PostingQuota.fromJson(rawQuota);
      }
    } catch (_) {
      // Non-blocking: user can still fill form; server validates quota on submit.
    } finally {
      if (mounted) setState(() => _loadingInit = false);
    }
  }

  void _applyAiParsed(Map<String, dynamic> parsed) {
    if (parsed['title'] != null && parsed['title'].toString().isNotEmpty) {
      _titleCtl.text = parsed['title'].toString();
    }
    if (parsed['address'] != null && parsed['address'].toString().isNotEmpty) {
      _addressCtl.text = parsed['address'].toString();
    }
    if (parsed['price'] != null) {
      final p = num.tryParse(parsed['price'].toString());
      if (p != null && p > 0) {
        _priceCtl.text = formatDigitsWithDots('${p.round()}');
      }
    }
    if (!_phoneLocked &&
        parsed['seller_phone'] != null &&
        parsed['seller_phone'].toString().isNotEmpty) {
      _phoneCtl.text = parsed['seller_phone'].toString();
    }
    if (parsed['google_map_link'] != null &&
        parsed['google_map_link'].toString().isNotEmpty) {
      _mapLinkCtl.text = parsed['google_map_link'].toString();
    }
    if (parsed['description'] != null &&
        parsed['description'].toString().isNotEmpty) {
      _descCtl.text = parsed['description'].toString();
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final price = parsePriceDigits(_priceCtl.text);

    if (price == null || price < 1000000) {
      setState(() => _error = 'Giá tối thiểu là 1.000.000 đ.');
      return;
    }

    final mapLink = _mapLinkCtl.text.trim();
    if (mapLink.isNotEmpty && parseSafeWebUri(mapLink) == null) {
      setState(() => _error = 'Link Google Maps phải bắt đầu bằng https:// hoặc http://.');
      return;
    }

    final youtubeLink = _youtubeLinkCtl.text.trim();
    if (youtubeLink.isNotEmpty && !isValidYoutubeUrl(youtubeLink)) {
      setState(
        () => _error = 'Link video YouTube không hợp lệ (VD: https://youtu.be/... hoặc https://youtube.com/watch?v=...).',
      );
      return;
    }

    var finalDescription = _descCtl.text.trim();
    if (youtubeLink.isNotEmpty && !finalDescription.contains(youtubeLink)) {
      finalDescription = finalDescription.isEmpty
          ? youtubeLink
          : '$finalDescription\n\nVideo YouTube: $youtubeLink';
    }

    final userPhone = (ref.read(authProvider).user?.phone ?? '').trim();
    final finalPhone =
        (_phoneLocked && userPhone.isNotEmpty) ? userPhone : _phoneCtl.text.trim();

    setState(() {
      _submitting = true;
      _error = null;
    });

    final payload = <String, dynamic>{
      'title': _titleCtl.text.trim(),
      'address': _addressCtl.text.trim(),
      'price': price.round(),
      'seller_phone': finalPhone,
      if (mapLink.isNotEmpty) 'google_map_link': mapLink,
      if (finalDescription.isNotEmpty) 'description': finalDescription,
      if (_noteCtl.text.trim().isNotEmpty) 'note_to_admin': _noteCtl.text.trim(),
      'images': _images,
    };

    try {
      final repo = ref.read(consignmentRepositoryProvider);
      final saved = widget.isEditing
          ? await repo.update(widget.consignmentId!, payload)
          : await repo.create(payload);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditing
                ? 'Cập nhật tin ký gửi thành công!'
                : 'Đăng tin ký gửi thành công! Đang chờ kiểm duyệt.',
          ),
          backgroundColor: AppColors.primaryDark,
        ),
      );
      context.pop(saved);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = parseApiError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Chỉnh sửa tin ký gửi' : 'Đăng tin ký gửi'),
      ),
      body: _loadingInit
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: [
                    if (!widget.isEditing && _quota != null) ...[
                      _QuotaBanner(
                        quota: _quota!,
                        onBuyPackage: () => context.push('/packages'),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    if (ApiConfig.enableAiQuickPost && !widget.isEditing) ...[
                      AiQuickPostCard(onParsed: _applyAiParsed),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    if (_error != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.errorSoft,
                          borderRadius: AppRadius.mdAll,
                          border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    KhodatCard(
                      padding: const EdgeInsets.all(16),
                      elevated: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _FieldLabel('Tiêu đề tin đăng *'),
                          TextFormField(
                            controller: _titleCtl,
                            maxLength: 255,
                            decoration: const InputDecoration(
                              hintText: 'VD: Đất nền 5x20m thổ cư sổ riêng Long Thành',
                              counterText: '',
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Vui lòng nhập tiêu đề'
                                : null,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const _FieldLabel('Địa chỉ bất động sản *'),
                          TextFormField(
                            controller: _addressCtl,
                            maxLength: 500,
                            decoration: const InputDecoration(
                              hintText: 'Đường, Xã/Phường, Tỉnh/Thành phố',
                              prefixIcon: Icon(Icons.location_on_outlined),
                              counterText: '',
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Vui lòng nhập địa chỉ'
                                : null,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const _FieldLabel('Giá (VNĐ) *'),
                          TextFormField(
                            controller: _priceCtl,
                            keyboardType: TextInputType.number,
                            inputFormatters: [_ThousandsSeparatorFormatter()],
                            decoration: const InputDecoration(
                              hintText: 'VD: 2.500.000.000',
                              suffixText: 'đ',
                              prefixIcon: Icon(Icons.payments_outlined),
                            ),
                            validator: (v) {
                              final parsed = parsePriceDigits(v ?? '');
                              if (parsed == null || parsed < 1000000) {
                                return 'Giá tối thiểu là 1.000.000 đ';
                              }
                              return null;
                            },
                          ),
                          _PriceWordsPreview(controller: _priceCtl),
                          const SizedBox(height: AppSpacing.md),
                          const _FieldLabel('Số điện thoại liên hệ *'),
                          TextFormField(
                            controller: _phoneCtl,
                            readOnly: _phoneLocked,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(11),
                            ],
                            decoration: InputDecoration(
                              hintText: '0901234567',
                              prefixIcon: const Icon(Icons.phone_outlined),
                              suffixIcon: _phoneLocked
                                  ? const Tooltip(
                                      message:
                                          'Số điện thoại đăng ký tài khoản không thể thay đổi',
                                      child: Icon(
                                        Icons.lock_outline_rounded,
                                        size: 18,
                                        color: AppColors.textMuted,
                                      ),
                                    )
                                  : null,
                              fillColor: _phoneLocked
                                  ? AppColors.surfaceMuted
                                  : null,
                              helperText: _phoneLocked
                                  ? 'Sử dụng số điện thoại đã đăng ký tài khoản (không thể thay đổi)'
                                  : null,
                            ),
                            validator: (v) {
                              final cleaned = (v ?? '').trim();
                              if (!RegExp(r'^[0-9]{10,11}$').hasMatch(cleaned)) {
                                return 'Số điện thoại phải gồm 10-11 chữ số';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const _FieldLabel('Link vị trí Google Maps (tùy chọn)'),
                          TextFormField(
                            controller: _mapLinkCtl,
                            keyboardType: TextInputType.url,
                            decoration: const InputDecoration(
                              hintText: 'https://maps.app.goo.gl/...',
                              prefixIcon: Icon(Icons.map_outlined),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const _FieldLabel('Link video YouTube (tùy chọn)'),
                          TextFormField(
                            controller: _youtubeLinkCtl,
                            keyboardType: TextInputType.url,
                            decoration: const InputDecoration(
                              hintText: 'https://youtu.be/... hoặc https://youtube.com/watch?v=...',
                              prefixIcon: Icon(
                                Icons.smart_display_outlined,
                                color: Color(0xFFFF0000),
                              ),
                              helperText: 'Video sẽ được hiển thị trong phần mô tả bài viết',
                            ),
                            validator: (v) {
                              final trimmed = (v ?? '').trim();
                              if (trimmed.isEmpty) return null;
                              if (!isValidYoutubeUrl(trimmed)) {
                                return 'Link video YouTube không hợp lệ';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const _FieldLabel('Mô tả chi tiết bất động sản'),
                          TextFormField(
                            controller: _descCtl,
                            maxLines: 5,
                            maxLength: 10000,
                            decoration: const InputDecoration(
                              hintText:
                                  'Diện tích, pháp lý, mặt tiền, đường trước đất, hướng, tiện ích... (Có thể dán trực tiếp link video YouTube)',
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const _FieldLabel('Ghi chú riêng (chỉ người gửi thấy)'),
                          TextFormField(
                            controller: _noteCtl,
                            maxLines: 2,
                            maxLength: 2000,
                            decoration: const InputDecoration(
                              hintText: 'Lưu ý cá nhân của bạn (chỉ người gửi mới nhìn thấy)...',
                              counterText: '',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    KhodatCard(
                      padding: const EdgeInsets.all(16),
                      elevated: false,
                      child: ConsignmentImagePicker(
                        imageUrls: _images,
                        onChanged: (next) => setState(() => _images = next),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    KhodatPrimaryButton(
                      label: widget.isEditing ? 'Lưu thay đổi' : 'Gửi tin ký gửi',
                      icon: widget.isEditing
                          ? Icons.save_outlined
                          : Icons.send_rounded,
                      loading: _submitting,
                      onPressed: (!widget.isEditing && _quota?.canPost == false)
                          ? null
                          : _submit,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text, style: Theme.of(context).textTheme.labelLarge),
    );
  }
}

class _PriceWordsPreview extends StatelessWidget {
  final TextEditingController controller;
  const _PriceWordsPreview({required this.controller});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (_, value, __) {
        final parsed = parsePriceDigits(value.text);
        final words = priceToVietnameseWords(parsed);
        if (words.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 6, left: 4),
          child: Text(
            words,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryDark,
            ),
          ),
        );
      },
    );
  }
}

class _QuotaBanner extends StatelessWidget {
  final PostingQuota quota;
  final VoidCallback onBuyPackage;

  const _QuotaBanner({required this.quota, required this.onBuyPackage});

  @override
  Widget build(BuildContext context) {
    final canPost = quota.canPost;
    final bgColor = canPost ? AppColors.surface : AppColors.warningSoft;
    final borderColor = canPost
        ? AppColors.border
        : AppColors.warning.withValues(alpha: 0.45);

    final String subtitle;
    if (canPost) {
      if (quota.isUnlimited) {
        subtitle =
            'Gói ${quota.activePackageName} • Không giới hạn tin (còn ${quota.activePackageRemainingDays ?? 0} ngày)';
      } else if (quota.activePackageName != null) {
        subtitle =
            'Gói ${quota.activePackageName} • Còn ${quota.packagePostsRemaining} lượt đăng (còn ${quota.activePackageRemainingDays ?? 0} ngày)';
      } else {
        subtitle = 'Còn ${quota.totalRemaining} lượt đăng tin khả dụng';
      }
    } else {
      subtitle = StorePolicyConfig.isStoreSafePaymentsMode
          ? 'Tài khoản chưa có gói đăng tin hoạt động. Liên hệ CSKH ${ApiConfig.supportHotline} để được hỗ trợ.'
          : 'Bạn chưa có gói đăng tin hoặc đã hết lượt. Vui lòng mua gói để tiếp tục.';
    }

    return KhodatCard(
      padding: const EdgeInsets.all(14),
      color: bgColor,
      borderColor: borderColor,
      elevated: false,
      child: Row(
        children: [
          Icon(
            canPost
                ? Icons.verified_outlined
                : Icons.warning_amber_rounded,
            color: canPost ? AppColors.primary : AppColors.warning,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  canPost ? 'Hạn mức đăng tin khả dụng' : 'Hết lượt đăng tin',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (!canPost)
            FilledButton(
              onPressed: onBuyPackage,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                minimumSize: Size.zero,
              ),
              child: const Text('Mua gói', style: TextStyle(fontSize: 12)),
            ),
        ],
      ),
    );
  }
}

class _ThousandsSeparatorFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final formatted = formatDigitsWithDots(newValue.text);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
