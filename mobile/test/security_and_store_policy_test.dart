import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khodat_app/core/config/store_policy_config.dart';
import 'package:khodat_app/core/network/api_error.dart';
import 'package:khodat_app/core/security/content_moderation_store.dart';
import 'package:khodat_app/core/security/safe_url_launcher.dart';
import 'package:khodat_app/features/consignments/domain/consignment.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Store Policy Compliance — Payment Mode Resolver', () {
    test('defaults to Store-Safe mode on iOS (Apple 3.1.1 / 3.1.3b)', () {
      expect(
        StorePolicyConfig.resolveStoreSafePayments(
          platform: TargetPlatform.iOS,
          isWeb: false,
        ),
        isTrue,
      );
    });

    test('defaults to full VietQR checkout on Android and Web', () {
      expect(
        StorePolicyConfig.resolveStoreSafePayments(
          platform: TargetPlatform.android,
          isWeb: false,
        ),
        isFalse,
      );
      expect(
        StorePolicyConfig.resolveStoreSafePayments(
          platform: TargetPlatform.iOS,
          isWeb: true,
        ),
        isFalse,
      );
    });

    test('honors explicit dart-define STORE_SAFE_PAYMENTS overrides', () {
      expect(
        StorePolicyConfig.resolveStoreSafePayments(
          platform: TargetPlatform.android,
          isWeb: false,
          overrideFlag: 'true',
        ),
        isTrue,
      );
      expect(
        StorePolicyConfig.resolveStoreSafePayments(
          platform: TargetPlatform.iOS,
          isWeb: false,
          overrideFlag: 'false',
        ),
        isFalse,
      );
    });
  });

  group('UGC Content Moderation Store — Apple 1.2 & Play UGC', () {
    Consignment sampleItem({
      required int id,
      String sellerPhone = '0901234567',
      String? consignerPhone,
    }) {
      return Consignment(
        id: id,
        title: 'BĐS #$id',
        address: 'Đồng Nai',
        price: 1500000000,
        sellerPhone: sellerPhone,
        consignerPhone: consignerPhone,
        status: 'selling',
        createdAt: '2026-05-01T00:00:00Z',
      );
    }

    test('hides, blocks sellers, persists to SharedPreferences, and restores',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = ContentModerationNotifier(prefs: prefs);
      await store.load();

      final p1 = sampleItem(id: 10, sellerPhone: '0901 234 567');
      final p2 = sampleItem(id: 11, sellerPhone: '0988777666');
      final p3 = sampleItem(
        id: 12,
        sellerPhone: '0911222333',
        consignerPhone: '0901-234-567',
      );

      expect(store.state.isHidden(p1), isFalse);

      await store.hideProperty(11);
      await store.markReported(11);
      expect(store.state.isHidden(p2), isTrue);
      expect(store.state.reportedPropertyIds.contains(11), isTrue);

      await store.blockSellerPhone('0901 234 567');
      expect(store.state.isHidden(p1), isTrue);
      expect(store.state.isHidden(p3), isTrue);
      expect(store.state.totalHiddenRules, 2);

      // Verify persistence across cold app restarts.
      final restored = ContentModerationNotifier(prefs: prefs);
      await restored.load();
      expect(restored.state.isHidden(p1), isTrue);
      expect(restored.state.isHidden(p2), isTrue);
      expect(restored.state.isHidden(p3), isTrue);

      await restored.unhideProperty(11);
      expect(restored.state.isHidden(p2), isFalse);

      await restored.clearAll();
      expect(restored.state.totalHiddenRules, 0);
      expect(restored.state.isHidden(p1), isFalse);
    });
  });

  group('Safe Mailto Launcher & Consignment Domain Edge Cases', () {
    test('parseSafeMailtoUri validates email and encodes subject/body', () {
      final uri = parseSafeMailtoUri(
        'adkhodat@gmail.com',
        subject: 'Báo cáo tin #10',
        body: 'Nội dung kiểm tra',
      );
      expect(uri, isNotNull);
      expect(uri!.scheme, 'mailto');
      expect(uri.path, 'adkhodat@gmail.com');
      expect(uri.queryParameters['subject'], 'Báo cáo tin #10');

      expect(parseSafeMailtoUri('not-an-email'), isNull);
      expect(parseSafeMailtoUri('javascript:alert(1)'), isNull);
      expect(parseSafeMailtoUri(''), isNull);
    });

    test('Consignment filters invalid coords, base64/blob images, and expiry',
        () {
      final expired = Consignment.fromJson({
        'id': 50,
        'title': 'Đất hết hạn',
        'address': 'Long Thành',
        'price': 1200000000,
        'seller_phone': '0901234567',
        'status': 'selling',
        'latitude': 0.0,
        'longitude': 0.0,
        'images': [
          'data:image/png;base64,abc',
          'blob:https://app.khodat.com/uuid',
          'consignments/valid.webp',
        ],
        'expires_at': '2020-01-01T00:00:00Z',
        'created_at': '2019-12-01T00:00:00Z',
      });

      expect(expired.hasValidCoordinates, isFalse);
      expect(expired.isExpired, isTrue);
      expect(expired.effectiveStatus, 'deactivated');
      expect(
        expired.galleryImages,
        ['https://storage.khodat.com/khodat/consignments/valid.webp'],
      );
    });

    test('parseApiError maps 422 validation errors and HTTP statuses accurately',
        () {
      final req = RequestOptions(path: '/consignments');
      final err422 = DioException(
        requestOptions: req,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: req,
          statusCode: 422,
          data: {
            'errors': {
              'title': ['Tiêu đề là bắt buộc'],
              'price': ['Giá tối thiểu là 1,000,000đ'],
            },
          },
        ),
      );
      expect(
        parseApiError(err422),
        'Tiêu đề là bắt buộc\nGiá tối thiểu là 1,000,000đ',
      );

      final err429 = DioException(
        requestOptions: req,
        type: DioExceptionType.badResponse,
        response: Response(requestOptions: req, statusCode: 429),
      );
      expect(parseApiError(err429), contains('quá nhanh'));

      final errTimeout = DioException(
        requestOptions: req,
        type: DioExceptionType.receiveTimeout,
      );
      expect(parseApiError(errTimeout), contains('quá thời gian'));
    });
  });
}
