import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/khodat_card.dart';
import '../../data/consignment_repository.dart';

/// Collapsible AI Quick Post parser card (`POST /consignments/parse-quick-post`).
/// Users paste raw Zalo/Facebook text to auto-fill title, address, price, phone, and map link.
class AiQuickPostCard extends ConsumerStatefulWidget {
  final void Function(Map<String, dynamic> parsed) onParsed;

  const AiQuickPostCard({super.key, required this.onParsed});

  @override
  ConsumerState<AiQuickPostCard> createState() => _AiQuickPostCardState();
}

class _AiQuickPostCardState extends ConsumerState<AiQuickPostCard> {
  final _rawTextCtl = TextEditingController();
  bool _expanded = true;
  bool _parsing = false;
  String? _error;
  String? _successMsg;

  @override
  void dispose() {
    _rawTextCtl.dispose();
    super.dispose();
  }

  Future<void> _parseText() async {
    final text = _rawTextCtl.text.trim();
    if (text.length < 15) {
      setState(() => _error = 'Vui lòng dán nội dung tin rao ít nhất 15 ký tự.');
      return;
    }

    setState(() {
      _parsing = true;
      _error = null;
      _successMsg = null;
    });

    try {
      final parsed =
          await ref.read(consignmentRepositoryProvider).parseQuickPost(text);
      if (!mounted) return;
      widget.onParsed(parsed);
      setState(() {
        _parsing = false;
        _successMsg =
            'AI đã tự điền thông tin vào biểu mẫu. Hãy kiểm tra lại trước khi gửi.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _parsing = false;
        _error = parseApiError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return KhodatCard(
      padding: EdgeInsets.zero,
      borderColor: AppColors.primary.withValues(alpha: 0.3),
      color: AppColors.primarySoft.withValues(alpha: 0.45),
      elevated: false,
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: AppRadius.lgAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: AppRadius.smAll,
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AI Đăng tin nhanh',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Dán tin từ Zalo/Facebook để AI tự tách các trường',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.primaryDark,
                  ),
                ],
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _rawTextCtl,
                    maxLines: 4,
                    maxLength: 5000,
                    decoration: const InputDecoration(
                      hintText:
                          'VD: Chính chủ bán đất nền 5x20m thổ cư 100%, xã Bình Sơn, Long Thành, Đồng Nai. Giá 1 tỷ 850 triệu. SĐT 0901234567...',
                      fillColor: AppColors.surface,
                      counterText: '',
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                  if (_successMsg != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.primary,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _successMsg!,
                            style: const TextStyle(
                              color: AppColors.primaryDark,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _rawTextCtl,
                    builder: (_, value, __) => Row(
                      children: [
                        if (value.text.isNotEmpty)
                          TextButton(
                            onPressed: _parsing
                                ? null
                                : () {
                                    _rawTextCtl.clear();
                                    setState(() {
                                      _error = null;
                                      _successMsg = null;
                                    });
                                  },
                            child: const Text('Xóa nội dung'),
                          ),
                        const Spacer(),
                        FilledButton.icon(
                          onPressed: _parsing ? null : _parseText,
                          icon: _parsing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.auto_fix_high_rounded,
                                  size: 18,
                                ),
                          label: Text(
                            _parsing ? 'Đang phân tích...' : 'Phân tích bằng AI',
                          ),
                        ),
                      ],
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
