import 'package:flutter_test/flutter_test.dart';
import 'package:khodat_app/features/admin/domain/admin_finance_models.dart';
import 'package:khodat_app/features/auth/domain/user.dart';
import 'package:khodat_app/features/payments/domain/payment_models.dart';

void main() {
  test('User.isAdmin detects admin role case-insensitively', () {
    final admin = User.fromJson({
      'id': 1,
      'name': 'Admin',
      'email': 'admin@khodat.com',
      'roles': [
        {'id': 1, 'name': 'admin'},
      ],
      'created_at': '2026-01-01',
    });
    final customer = User.fromJson({
      'id': 2,
      'name': 'Customer',
      'email': 'customer@khodat.com',
      'roles': [],
      'created_at': '2026-01-01',
    });

    expect(admin.isAdmin, isTrue);
    expect(customer.isAdmin, isFalse);
  });

  test('Admin finance models and WalletTransactionRecord parse payloads', () {
    final payment = AdminPaymentItem.fromJson({
      'id': 10,
      'transaction_id': 'TXN123',
      'method': 'admin_manual',
      'amount': '500000.00',
      'status': 'completed',
      'admin_note': 'Nạp tại văn phòng',
      'user': {'name': 'Nguyen Van A', 'phone': '0912345678'},
      'processed_by': {'name': 'Super Admin'},
      'created_at': '2026-12-06T10:00:00Z',
    });
    expect(payment.methodLabel, 'Admin cộng tay');
    expect(payment.amount, 500000);
    expect(payment.processedByName, 'Super Admin');

    final pkg = AdminUserPackageItem.fromJson({
      'id': 5,
      'amount_paid': 600000,
      'started_at': '2026-12-01',
      'expires_at': '2026-12-31',
      'total_days': 30,
      'remaining_days': 15,
      'posts_used': 2,
      'remaining_posts': 'Không giới hạn',
      'status': 'active',
      'prorated_refund_preview': 300000,
      'user': {'name': 'Khách B', 'email': 'b@khodat.com'},
      'posting_package': {'name': 'Gói 1 tháng'},
    });
    expect(pkg.proratedRefundPreview, 300000);
    expect(pkg.remainingDays, 15);

    final tx = WalletTransactionRecord.fromJson({
      'id': 9,
      'type': 'admin_topup',
      'amount': '200000.00',
      'balance_before': '100000.00',
      'balance_after': '300000.00',
      'description': 'Admin cộng tiền thủ công',
      'note': 'Đối soát BIDV',
      'created_at': '2026-12-06T11:00:00Z',
    });
    expect(tx.typeLabel, 'Admin cộng tiền');
    expect(tx.balanceAfter, 300000);
  });
}
