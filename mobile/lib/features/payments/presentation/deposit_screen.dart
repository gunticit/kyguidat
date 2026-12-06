import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/api_config.dart';
import '../../../core/config/store_policy_config.dart';
import '../../../core/network/api_error.dart';
import '../../../core/security/safe_url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/vietnamese_price_helper.dart';
import '../../../core/widgets/khodat_button.dart';
import '../../../core/widgets/khodat_card.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../auth/presentation/auth_provider.dart';
import '../data/payment_repository.dart';
import '../domain/payment_models.dart';
import 'widgets/phone_required_dialog.dart';
import 'widgets/vietqr_instruction_card.dart';

/// Wallet Deposit screen: Sepay Auto VietQR, Manual Bank Transfer, and Payment History.
class DepositScreen extends ConsumerStatefulWidget {
  final int initialTab;

  const DepositScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<DepositScreen> createState() => _DepositScreenState();
}

class _DepositScreenState extends ConsumerState<DepositScreen>
    with SingleTickerProviderStateMixin {
  static const _quickAmounts = <int>[
    50000,
    100000,
    200000,
    500000,
    1000000,
    2000000,
  ];
  static const _statusFilters = <(String, String)>[
    ('', 'Tất cả'),
    ('completed', 'Thành công'),
    ('pending', 'Chờ xử lý'),
    ('failed', 'Thất bại'),
  ];

  late final TabController _tabCtl;
  final _amountCtl = TextEditingController(text: '200.000');
  final _historyScrollCtl = ScrollController();

  CancelToken? _historyCancelToken;
  String _method = 'sepay';
  bool _creating = false;
  bool _checkingBalance = false;
  BankTransferInfo? _generatedInfo;

  List<PaymentRecord> _history = const [];
  String _statusFilter = '';
  int _page = 1;
  bool _hasMore = false;
  bool _loadingHistory = false;
  bool _loadingMore = false;
  String? _historyError;

  @override
  void initState() {
    super.initState();
    _tabCtl = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
    _historyScrollCtl.addListener(_onHistoryScroll);
    _loadHistory();
  }

  @override
  void dispose() {
    _historyCancelToken?.cancel();
    _tabCtl.dispose();
    _amountCtl.dispose();
    _historyScrollCtl.dispose();
    super.dispose();
  }

  void _onHistoryScroll() {
    if (!_hasMore || _loadingMore || _loadingHistory) return;
    if (_historyScrollCtl.position.pixels >=
        _historyScrollCtl.position.maxScrollExtent - 240) {
      _loadMoreHistory();
    }
  }

  Future<void> _loadHistory() async {
    _historyCancelToken?.cancel();
    final token = CancelToken();
    _historyCancelToken = token;

    setState(() {
      _loadingHistory = true;
      _historyError = null;
      _page = 1;
    });
    try {
      final res = await ref.read(paymentRepositoryProvider).getList(
            status: _statusFilter.isEmpty ? null : _statusFilter,
            page: 1,
            cancelToken: token,
          );
      if (!mounted) return;
      setState(() {
        _history = res.items.map(PaymentRecord.fromJson).toList();
        _hasMore = res.hasMore;
        _loadingHistory = false;
      });
    } catch (e) {
      if (e is DioException && e.type == DioExceptionType.cancel) return;
      if (!mounted) return;
      setState(() {
        _historyError = parseApiError(e);
        _loadingHistory = false;
      });
    }
  }

  Future<void> _loadMoreHistory() async {
    setState(() => _loadingMore = true);
    final next = _page + 1;
    try {
      final res = await ref.read(paymentRepositoryProvider).getList(
            status: _statusFilter.isEmpty ? null : _statusFilter,
            page: next,
          );
      if (!mounted) return;
      setState(() {
        _page = next;
        _history = [..._history, ...res.items.map(PaymentRecord.fromJson)];
        _hasMore = res.hasMore;
        _loadingMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _createDeposit() async {
    final amount = parsePriceDigits(_amountCtl.text)?.round() ?? 0;
    if (amount < 10000 || amount > 100000000) {
      _snack('Số tiền nạp phải từ 10.000 đ đến 100.000.000 đ.', isError: true);
      return;
    }

    String? phone = ref.read(authProvider).user?.phone?.trim();
    if (_method == 'sepay' &&
        (phone == null || !RegExp(r'^0[35789][0-9]{8}$').hasMatch(phone))) {
      phone = await showPhoneRequiredDialog(context, ref);
      if (phone == null || !mounted) return;
    }

    setState(() => _creating = true);
    try {
      final repo = ref.read(paymentRepositoryProvider);
      final data = await repo.createBankTransfer(amount, method: _method);
      if (!mounted) return;

      final bankMap = data['bank_info'] is Map
          ? Map<String, dynamic>.from(data['bank_info'] as Map)
          : data;
      final content = _method == 'sepay' && phone != null
          ? BankTransferInfo.buildSepayContent(phone, amount)
          : bankMap['transfer_content']?.toString();

      setState(() {
        _generatedInfo = BankTransferInfo.fromJson(
          bankMap,
          overrideContent: content,
          overrideAmount: amount,
        );
        _creating = false;
      });
      _loadHistory();
    } catch (e) {
      if (!mounted) return;
      setState(() => _creating = false);
      _snack(parseApiError(e), isError: true);
    }
  }

  Future<void> _checkBalance() async {
    final before = ref.read(authProvider).user?.walletBalance ?? 0;
    setState(() => _checkingBalance = true);
    await Future.wait([
      ref.read(authProvider.notifier).refreshUser(),
      _loadHistory(),
    ]);
    if (!mounted) return;
    final after = ref.read(authProvider).user?.walletBalance ?? 0;
    setState(() => _checkingBalance = false);
    if (after > before) {
      _snack('Đã cộng ${formatCurrency(after - before)} vào ví của bạn!');
    } else {
      _snack('Chưa thấy biến động mới. Giao dịch VietQR thường duyệt trong 1–3 phút.');
    }
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted || msg.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.error : AppColors.primaryDark,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final balance = ref.watch(authProvider).user?.walletBalance ?? 0;

    if (StorePolicyConfig.isStoreSafePaymentsMode) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Số dư & Lịch sử giao dịch')),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: KhodatCard(
                padding: const EdgeInsets.all(16),
                color: AppColors.primaryDark,
                elevated: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.account_balance_wallet_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Số dư tài khoản hiện tại',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                formatCurrency(balance),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: _checkingBalance ? null : _checkBalance,
                          icon: const Icon(
                            Icons.refresh_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Số dư và lịch sử giao dịch được đồng bộ tự động trên toàn bộ tài khoản Khodat.com của bạn.',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => safeLaunchPhone(ApiConfig.supportHotline),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54),
                      ),
                      icon: const Icon(Icons.support_agent_outlined, size: 17),
                      label: const Text(
                        'Liên hệ CSKH (${ApiConfig.supportHotline})',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(child: _buildHistoryTab()),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Nạp tiền vào ví'),
        bottom: TabBar(
          controller: _tabCtl,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'Nạp tiền VietQR'),
            Tab(text: 'Lịch sử nạp'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtl,
        children: [
          _buildDepositTab(balance),
          _buildHistoryTab(),
        ],
      ),
    );
  }

  Widget _buildDepositTab(double balance) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
      children: [
        KhodatCard(
          padding: const EdgeInsets.all(16),
          color: AppColors.primaryDark,
          elevated: false,
          child: Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_rounded,
                color: Colors.white,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Số dư ví hiện tại',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    Text(
                      formatCurrency(balance),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _checkingBalance ? null : _checkBalance,
                icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                tooltip: 'Cập nhật số dư',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        KhodatCard(
          padding: const EdgeInsets.all(16),
          elevated: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Phương thức nạp tiền',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _MethodChip(
                      title: 'VietQR Tự động',
                      subtitle: 'Sepay • 1–3 phút',
                      icon: Icons.qr_code_scanner_rounded,
                      selected: _method == 'sepay',
                      onTap: () => setState(() {
                        _method = 'sepay';
                        _generatedInfo = null;
                      }),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MethodChip(
                      title: 'Chuyển khoản',
                      subtitle: 'Duyệt thủ công',
                      icon: Icons.account_balance_outlined,
                      selected: _method == 'bank_transfer',
                      onTap: () => setState(() {
                        _method = 'bank_transfer';
                        _generatedInfo = null;
                      }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Chọn nhanh số tiền',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _quickAmounts.map((amt) {
                  return ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _amountCtl,
                    builder: (_, val, __) {
                      final current = parsePriceDigits(val.text)?.round();
                      final active = current == amt;
                      return ChoiceChip(
                        label: Text(formatCurrency(amt)),
                        selected: active,
                        showCheckmark: false,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.surface,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: active ? Colors.white : AppColors.textPrimary,
                        ),
                        onSelected: (_) {
                          _amountCtl.text = formatDigitsWithDots('$amt');
                        },
                      );
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Hoặc nhập số tiền (tối thiểu 10.000 đ)',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _amountCtl,
                keyboardType: TextInputType.number,
                inputFormatters: [_DepositAmountFormatter()],
                decoration: const InputDecoration(
                  hintText: '200.000',
                  suffixText: 'đ',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
              ),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _amountCtl,
                builder: (_, val, __) {
                  final words =
                      priceToVietnameseWords(parsePriceDigits(val.text));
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
              ),
              const SizedBox(height: AppSpacing.md),
              KhodatPrimaryButton(
                label: 'Tạo mã QR nạp tiền',
                icon: Icons.qr_code_2_rounded,
                loading: _creating,
                onPressed: _createDeposit,
              ),
            ],
          ),
        ),
        if (_generatedInfo != null) ...[
          const SizedBox(height: AppSpacing.md),
          VietQrInstructionCard(
            info: _generatedInfo!,
            isSepay: _method == 'sepay',
            checkingBalance: _checkingBalance,
            onCheckBalance: _checkBalance,
          ),
        ],
      ],
    );
  }

  Widget _buildHistoryTab() {
    return Column(
      children: [
        SizedBox(
          height: 50,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: _statusFilters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final (value, label) = _statusFilters[i];
              final selected = _statusFilter == value;
              return ChoiceChip(
                label: Text(label),
                selected: selected,
                showCheckmark: false,
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.surface,
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.textSecondary,
                ),
                onSelected: (_) {
                  setState(() => _statusFilter = value);
                  _loadHistory();
                },
              );
            },
          ),
        ),
        Expanded(
          child: _loadingHistory
              ? ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: 4,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, __) => const ShimmerBox(
                    width: double.infinity,
                    height: 82,
                    radius: AppRadius.md,
                  ),
                )
              : _historyError != null
                  ? StatePlaceholderView(
                      icon: Icons.error_outline_rounded,
                      title: 'Không tải được lịch sử nạp tiền',
                      subtitle: _historyError!,
                      buttonLabel: 'Thử lại',
                      onButtonPressed: _loadHistory,
                    )
                  : _history.isEmpty
                      ? const StatePlaceholderView(
                          icon: Icons.receipt_long_outlined,
                          title: 'Chưa có giao dịch nạp tiền',
                          subtitle:
                              'Các giao dịch VietQR hoặc chuyển khoản của bạn sẽ hiển thị tại đây.',
                        )
                      : RefreshIndicator(
                          onRefresh: _loadHistory,
                          color: AppColors.primary,
                          child: ListView.separated(
                            controller: _historyScrollCtl,
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                            itemCount: _history.length + (_loadingMore ? 1 : 0),
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              if (i >= _history.length) {
                                return const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }
                              return _PaymentHistoryTile(record: _history[i]);
                            },
                          ),
                        ),
        ),
      ],
    );
  }
}

class _MethodChip extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _MethodChip({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.mdAll,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : AppColors.surface,
          borderRadius: AppRadius.mdAll,
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: selected ? AppColors.primary : AppColors.textMuted,
              size: 20,
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: selected ? AppColors.primaryDark : AppColors.textPrimary,
              ),
            ),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentHistoryTile extends StatelessWidget {
  final PaymentRecord record;
  const _PaymentHistoryTile({required this.record});

  @override
  Widget build(BuildContext context) {
    return KhodatCard(
      padding: const EdgeInsets.all(14),
      elevated: false,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: AppRadius.mdAll,
            ),
            child: const Icon(
              Icons.account_balance_wallet_outlined,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.methodLabel,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  record.transactionId,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  formatDateTime(record.createdAt),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '+${formatCurrency(record.amount)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 6),
              StatusBadge(status: record.status, compact: true),
            ],
          ),
        ],
      ),
    );
  }
}

class _DepositAmountFormatter extends TextInputFormatter {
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
