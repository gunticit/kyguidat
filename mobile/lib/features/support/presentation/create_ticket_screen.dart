import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/khodat_button.dart';
import '../../../core/widgets/khodat_card.dart';
import '../data/support_repository.dart';

/// Create new Support Ticket form (`POST /supports`).
class CreateTicketScreen extends ConsumerStatefulWidget {
  const CreateTicketScreen({super.key});

  @override
  ConsumerState<CreateTicketScreen> createState() => _CreateTicketScreenState();
}

class _CreateTicketScreenState extends ConsumerState<CreateTicketScreen> {
  static const _categories = <(String, String)>[
    ('general', 'Hỗ trợ chung'),
    ('consignment', 'Tin ký gửi'),
    ('payment', 'Thanh toán / Ví'),
    ('account', 'Tài khoản'),
    ('other', 'Khác'),
  ];
  static const _priorities = <(String, String)>[
    ('low', 'Thấp'),
    ('medium', 'Trung bình'),
    ('high', 'Cao'),
    ('urgent', 'Khẩn cấp'),
  ];

  final _formKey = GlobalKey<FormState>();
  final _subjectCtl = TextEditingController();
  final _messageCtl = TextEditingController();
  String _category = 'general';
  String _priority = 'medium';
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _subjectCtl.dispose();
    _messageCtl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final created = await ref.read(supportRepositoryProvider).create({
        'subject': _subjectCtl.text.trim(),
        'category': _category,
        'priority': _priority,
        'message': _messageCtl.text.trim(),
      });
      if (!mounted) return;
      final id = int.tryParse(created['id']?.toString() ?? '');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã gửi yêu cầu hỗ trợ thành công!'),
          backgroundColor: AppColors.primaryDark,
        ),
      );
      context.pop(id);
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
      appBar: AppBar(title: const Text('Tạo yêu cầu hỗ trợ')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
            children: [
              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.errorSoft,
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: AppColors.error, fontSize: 13),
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
                    Text(
                      'Tiêu đề vấn đề *',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _subjectCtl,
                      maxLength: 255,
                      decoration: const InputDecoration(
                        hintText: 'VD: Hỗ trợ kiểm tra giao dịch nạp ví VietQR',
                        counterText: '',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Vui lòng nhập tiêu đề'
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Danh mục',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _categories.map((entry) {
                        final (val, label) = entry;
                        final selected = _category == val;
                        return ChoiceChip(
                          label: Text(label),
                          selected: selected,
                          showCheckmark: false,
                          selectedColor: AppColors.primary,
                          backgroundColor: AppColors.surface,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? Colors.white
                                : AppColors.textPrimary,
                          ),
                          onSelected: (_) => setState(() => _category = val),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Mức độ ưu tiên',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _priorities.map((entry) {
                        final (val, label) = entry;
                        final selected = _priority == val;
                        return ChoiceChip(
                          label: Text(label),
                          selected: selected,
                          showCheckmark: false,
                          selectedColor: AppColors.primary,
                          backgroundColor: AppColors.surface,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? Colors.white
                                : AppColors.textPrimary,
                          ),
                          onSelected: (_) => setState(() => _priority = val),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Nội dung chi tiết *',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _messageCtl,
                      maxLines: 5,
                      maxLength: 5000,
                      decoration: const InputDecoration(
                        hintText:
                            'Mô tả rõ mã tin / mã giao dịch hoặc vấn đề bạn cần hỗ trợ...',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Vui lòng nhập nội dung'
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              KhodatPrimaryButton(
                label: 'Gửi yêu cầu hỗ trợ',
                icon: Icons.send_rounded,
                loading: _submitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
