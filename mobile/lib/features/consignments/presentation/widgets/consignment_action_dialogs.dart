import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/vietnamese_price_helper.dart';

/// Quick update-price dialog with automatic controller disposal and live Vietnamese words.
Future<double?> showUpdatePriceDialog(
  BuildContext context, {
  required double currentPrice,
}) {
  return showDialog<double>(
    context: context,
    builder: (_) => _UpdatePriceDialog(currentPrice: currentPrice),
  );
}

/// Confirmation dialog when backend rejects action due to missing active package.
Future<bool> showRequirePackageDialog(
  BuildContext context, {
  required String message,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Cần gói đăng bài hoạt động'),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Để sau'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Xem gói đăng bài'),
        ),
      ],
    ),
  );
  return result == true;
}

Future<bool> showConfirmActionDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: AppColors.error)
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result == true;
}

class _UpdatePriceDialog extends StatefulWidget {
  final double currentPrice;

  const _UpdatePriceDialog({required this.currentPrice});

  @override
  State<_UpdatePriceDialog> createState() => _UpdatePriceDialogState();
}

class _UpdatePriceDialogState extends State<_UpdatePriceDialog> {
  late final TextEditingController _priceCtl;
  String? _error;

  @override
  void initState() {
    super.initState();
    _priceCtl = TextEditingController(
      text: widget.currentPrice > 0
          ? formatDigitsWithDots('${widget.currentPrice.round()}')
          : '',
    );
  }

  @override
  void dispose() {
    _priceCtl.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = parsePriceDigits(_priceCtl.text);
    if (parsed == null || parsed < 1000000) {
      setState(() => _error = 'Giá bán tối thiểu là 1.000.000 đ.');
      return;
    }
    Navigator.pop(context, parsed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Cập nhật giá bán'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _priceCtl,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [_DotFormatter()],
            decoration: InputDecoration(
              labelText: 'Giá mới (VNĐ)',
              suffixText: 'đ',
              errorText: _error,
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _priceCtl,
            builder: (_, val, __) {
              final words = priceToVietnameseWords(parsePriceDigits(val.text));
              if (words.isEmpty) return const SizedBox.shrink();
              return Text(
                words,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryDark,
                ),
              );
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Cập nhật'),
        ),
      ],
    );
  }
}

class _DotFormatter extends TextInputFormatter {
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
