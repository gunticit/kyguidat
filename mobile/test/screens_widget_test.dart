import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khodat_app/core/widgets/khodat_button.dart';
import 'package:khodat_app/core/widgets/status_badge.dart';
import 'package:khodat_app/features/auth/presentation/forgot_password_screen.dart';
import 'package:khodat_app/features/auth/presentation/register_screen.dart';
import 'package:khodat_app/features/dashboard/data/dashboard_repository.dart';
import 'package:khodat_app/features/dashboard/presentation/widgets/wallet_hero_card.dart';
import 'package:khodat_app/features/profile/presentation/legal_document_screen.dart';
import 'package:khodat_app/features/support/presentation/create_ticket_screen.dart';

void main() {
  group('Store Compliance Widget Tests', () {
    testWidgets('RegisterScreen requires EULA/Privacy consent before submission',
        (tester) async {
      tester.view.physicalSize = const Size(500, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: RegisterScreen()),
        ),
      );

      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(5));

      await tester.enterText(fields.at(0), 'Nguyễn Văn An');
      await tester.enterText(fields.at(1), 'an@khodat.com');
      await tester.enterText(fields.at(2), '0901234567');
      await tester.enterText(fields.at(3), 'secret123');
      await tester.enterText(fields.at(4), 'secret123');

      final submitBtn = find.byType(KhodatPrimaryButton);
      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pump();

      expect(
        find.textContaining('Vui lòng đồng ý với Điều khoản sử dụng'),
        findsOneWidget,
      );

      // Checking EULA consent checkbox clears the consent warning immediately.
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      expect(
        find.textContaining('Vui lòng đồng ý với Điều khoản sử dụng'),
        findsNothing,
      );
    });

    testWidgets('LegalDocumentScreen renders Privacy, Terms, and Account Deletion offline',
        (tester) async {
      for (final entry in const [
        (LegalDocumentType.privacy, 'Không theo dõi quảng cáo'),
        (LegalDocumentType.terms, 'KHÔNG KHOAN NHƯỢNG'),
        (LegalDocumentType.accountDeletion, 'Dữ liệu bị xóa vĩnh viễn'),
      ]) {
        await tester.pumpWidget(
          MaterialApp(home: LegalDocumentScreen(type: entry.$1)),
        );
        expect(find.textContaining(entry.$2), findsOneWidget);
      }
    });

    testWidgets('WalletHeroCard switches labels cleanly in Store-Safe mode',
        (tester) async {
      const overview = DashboardOverview(walletBalance: 1500000);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WalletHeroCard(
              overview: overview,
              storeSafeMode: false,
              onDepositTap: () {},
              onPackagesTap: () {},
            ),
          ),
        ),
      );
      expect(find.text('Nạp VietQR'), findsOneWidget);
      expect(find.text('Gói đăng bài'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WalletHeroCard(
              overview: overview,
              storeSafeMode: true,
              onDepositTap: () {},
              onPackagesTap: () {},
            ),
          ),
        ),
      );
      expect(find.text('Lịch sử GD'), findsOneWidget);
      expect(find.text('Gói của tôi'), findsOneWidget);
      expect(find.text('Nạp VietQR'), findsNothing);
    });

    testWidgets('ForgotPasswordScreen toggles cleanly to token reset form',
        (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: ForgotPasswordScreen()),
        ),
      );

      expect(find.text('Khôi phục mật khẩu'), findsOneWidget);
      await tester.tap(find.text('Đã có mã đặt lại mật khẩu?'));
      await tester.pump();

      expect(find.text('Đặt lại mật khẩu mới'), findsOneWidget);
      expect(find.text('Mã xác nhận (Token từ email)'), findsOneWidget);
    });

    testWidgets('CreateTicketScreen validates empty required fields',
        (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: CreateTicketScreen()),
        ),
      );

      final submitBtn = find.text('Gửi yêu cầu hỗ trợ');
      await tester.scrollUntilVisible(
        submitBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(submitBtn);
      await tester.pump();

      await tester.scrollUntilVisible(
        find.text('Vui lòng nhập tiêu đề'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Vui lòng nhập tiêu đề'), findsOneWidget);
    });

    testWidgets('StatusBadge renders all consignment, payment, and ticket labels',
        (tester) async {
      const cases = <String, String>{
        'pending': 'Chờ duyệt',
        'selling': 'Đang bán',
        'deactivated': 'Đã tắt',
        'completed': 'Thành công',
        'waiting_reply': 'Chờ phản hồi',
        'resolved': 'Đã giải quyết',
        'active': 'Đang hoạt động',
        'expired': 'Hết hạn',
      };

      for (final entry in cases.entries) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: StatusBadge(status: entry.key)),
          ),
        );
        expect(find.text(entry.value), findsOneWidget);
      }
    });
  });
}
