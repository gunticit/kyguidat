import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khodat_app/core/config/api_config.dart';
import 'package:khodat_app/core/network/api_error.dart';
import 'package:khodat_app/core/network/json_helpers.dart';
import 'package:khodat_app/core/network/paginated_response.dart';
import 'package:khodat_app/core/network/upload_repository.dart';
import 'package:khodat_app/core/security/safe_url_launcher.dart';
import 'package:khodat_app/core/utils/formatters.dart';
import 'package:khodat_app/core/utils/vietnamese_price_helper.dart';
import 'package:khodat_app/core/widgets/status_badge.dart';
import 'package:khodat_app/core/widgets/youtube_description_view.dart';
import 'package:khodat_app/features/auth/domain/user.dart';
import 'package:khodat_app/features/chatbot/data/chatbot_repository.dart';
import 'package:khodat_app/features/consignments/domain/consignment.dart';
import 'package:khodat_app/features/consignments/domain/posting_quota.dart';
import 'package:khodat_app/features/consignments/domain/property_labels.dart';
import 'package:khodat_app/features/dashboard/data/dashboard_repository.dart';
import 'package:khodat_app/features/home/domain/public_search_filter.dart';
import 'package:khodat_app/features/home/presentation/widgets/map_cluster_helper.dart';
import 'package:khodat_app/features/home/presentation/widgets/map_property_popup.dart';
import 'package:khodat_app/features/packages/domain/posting_package_models.dart';
import 'package:khodat_app/features/payments/domain/payment_models.dart';
import 'package:khodat_app/features/support/domain/support_models.dart';

void main() {
  group('Kho Đất Phase 1 — Config & Formatters', () {
    test('uses khodat.com production endpoints, brand name, slogan and hotline', () {
      expect(ApiConfig.appName, 'Khodat.com');
      expect(ApiConfig.appSlogan, 'Siêu cò môi giới bất động sản');
      expect(ApiConfig.supportHotline, '0704183239');
      expect(ApiConfig.enableAiQuickPost, isFalse);
      expect(ApiConfig.backendBaseUrl, 'https://backend.khodat.com/api');
      expect(ApiConfig.publicApiBaseUrl, 'https://backend.khodat.com/api');
      expect(ApiConfig.privacyPolicyUrl, 'https://khodat.com/chinh-sach-bao-mat');
    });

    test('formatCompactPrice formats Vietnamese billions and millions', () {
      expect(formatCompactPrice(2500000000), '2,5 tỷ');
      expect(formatCompactPrice(4000000000), '4 tỷ');
      expect(formatCompactPrice(850000000), '850 triệu');
      expect(formatCompactPrice(0), 'Thỏa thuận');
    });

    test('normalizeImageUrl filters blob URLs and resolves relative paths', () {
      expect(normalizeImageUrl('blob:https://app.khodat.com/123'), isNull);
      expect(normalizeImageUrl(''), isNull);
      expect(
        normalizeImageUrl('https://storage.khodat.com/khodat/a.webp'),
        'https://storage.khodat.com/khodat/a.webp',
      );
      expect(
        normalizeImageUrl('consignments/photo.webp'),
        'https://storage.khodat.com/khodat/consignments/photo.webp',
      );
    });
  });

  group('Kho Đất Phase 1 — Models & Pagination', () {
    test('PaginatedResponse parses Laravel LengthAwarePaginator', () {
      final raw = {
        'success': true,
        'data': {
          'current_page': 1,
          'last_page': 3,
          'total': 35,
          'per_page': 15,
          'data': [
            {
              'id': 10,
              'order_number': 102,
              'code': 'KG20260501ABCD',
              'title': 'Đất nền Long Thành',
              'address': 'Long Thành, Đồng Nai',
              'province': 'Đồng Nai',
              'ward': 'Long Thành',
              'price': '2500000000',
              'latitude': '10.78',
              'longitude': '106.95',
              'status': 'selling',
              'images': ['https://storage.khodat.com/khodat/1.webp'],
              'created_at': '2026-05-01T10:00:00Z',
            },
          ],
        },
      };

      final parsed = PaginatedResponse.fromJson(raw, Consignment.fromJson);
      expect(parsed.items.length, 1);
      expect(parsed.hasMore, isTrue);
      expect(parsed.total, 35);
      expect(parsed.items.first.price, 2500000000);
      expect(parsed.items.first.displayCode, '#102');
      expect(parsed.items.first.hasValidCoordinates, isTrue);
      expect(parsed.items.first.locationSummary, 'Long Thành, Đồng Nai');
    });

    test('PaginatedResponse parses Go API Gateway meta shape', () {
      final raw = {
        'success': true,
        'data': [
          {
            'id': 2,
            'title': 'Đất sào Lâm Đồng',
            'address': 'Bảo Lộc, Lâm Đồng',
            'price': 1800000000,
            'status': 'approved',
            'created_at': '2026-05-01T10:00:00Z',
          },
        ],
        'meta': {'current_page': 1, 'total_pages': 2, 'total': 20, 'per_page': 12},
      };

      final parsed = PaginatedResponse.fromJson(raw, Consignment.fromJson);
      expect(parsed.items.length, 1);
      expect(parsed.hasMore, isTrue);
      expect(parsed.items.first.title, 'Đất sào Lâm Đồng');
    });

    test('DashboardOverview parses nested wallet and string decimal balance', () {
      final overview = DashboardOverview.fromJson({
        'wallet': {'balance': '1250000.00', 'frozen_balance': '0'},
        'consignments': {'total': 8, 'pending': 1, 'selling': 5, 'sold': 2},
        'payments': {'total_deposited': '2000000', 'pending': 0},
        'support': {'open_tickets': 1},
      });

      expect(overview.walletBalance, 1250000);
      expect(overview.totalConsignments, 8);
      expect(overview.sellingConsignments, 5);
      expect(overview.openTickets, 1);
    });

    test('User parses roles and wallet balance safely', () {
      final user = User.fromJson({
        'id': 1,
        'name': 'Nguyễn Văn An',
        'email': 'an@khodat.com',
        'phone': '0901234567',
        'wallet': {'balance': '500000.00'},
        'roles': [
          {'name': 'customer'},
        ],
        'free_posts_remaining': 2,
        'created_at': '2026-05-01T00:00:00Z',
      });

      expect(user.initials, 'NA');
      expect(user.walletBalance, 500000);
      expect(user.freePostsRemaining, 2);
      expect(user.roles, ['customer']);
    });
  });

  group('Kho Đất Phase 2 — Map Clustering, Filters & Labels', () {
    Consignment makeProp(int id, double? lat, double? lng) => Consignment(
          id: id,
          orderNumber: id,
          title: 'Đất nền số $id',
          address: 'Đồng Nai',
          price: 1500000000,
          sellerPhone: '0901234567',
          status: 'selling',
          latitude: lat,
          longitude: lng,
          createdAt: '2026-05-01T00:00:00Z',
        );

    test('buildMapClusters clusters nearby points at low zoom and splits at high zoom', () {
      final props = [
        makeProp(1, 10.780, 106.950),
        makeProp(2, 10.782, 106.952),
        makeProp(3, 11.940, 108.450), // Đà Lạt (far away)
        makeProp(4, null, null), // invalid coords ignored
      ];

      final lowZoom = buildMapClusters(props, 8.0);
      expect(lowZoom.length, 2);
      expect(lowZoom.any((n) => n.isCluster && n.count == 2), isTrue);

      final highZoom = buildMapClusters(props, 16.0);
      expect(highZoom.length, 3);
      expect(highZoom.every((n) => !n.isCluster), isTrue);
    });

    test('PublicSearchFilter serializes website query parameters accurately', () {
      const filter = PublicSearchFilter(
        search: 'Long Thành',
        province: 'Đồng Nai',
        district: 'Xã Bình Sơn',
        priceRange: '1000-2000',
        propertyType: 'dat_nen',
        houseOnLand: 'co',
        floorAreaRange: '100-200',
        direction: 'dong_nam',
        sort: 'price_asc',
      );

      final params = filter.toQueryParameters();
      expect(filter.activeFilterCount, 8);
      expect(params['province'], 'Đồng Nai');
      expect(params['district'], 'Xã Bình Sơn');
      expect(params['price_range'], '1000-2000');
      expect(params['floor_area_range'], '100-200');
      expect(params['direction'], 'dong_nam');
    });

    test('PropertyLabels maps directions, land types, area/frontage ranges, and strips HTML', () {
      expect(PropertyLabels.directionLabel('dong-nam'), 'Đông Nam');
      expect(PropertyLabels.landTypeLabel('dat_sao'), 'Đất sào');
      expect(PropertyLabels.areaRangeLabel('1000_10000'), '1.000 m² - 01 héc ta');
      expect(PropertyLabels.areaRangeLabel('10000_50000'), '01 héc ta - dưới 5 héc ta');
      expect(PropertyLabels.areaRangeLabel('tren_50000'), 'Từ 5 héc ta trở lên');
      expect(PropertyLabels.frontageLabel('20-50'), '20m - 50m');
      expect(PropertyLabels.frontageLabel('50+'), 'Trên 50m');
      expect(PropertyLabels.stripHtml('<p>Đất đẹp<br/>sổ hồng riêng</p>'),
          'Đất đẹp\nsổ hồng riêng');
    });

    test('extractYoutubeVideoId and extractYoutubeLinks parse YouTube URLs', () {
      expect(
        extractYoutubeVideoId('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
        'dQw4w9WgXcQ',
      );
      expect(
        extractYoutubeVideoId('https://youtu.be/dQw4w9WgXcQ?si=abc'),
        'dQw4w9WgXcQ',
      );
      expect(
        extractYoutubeVideoId('https://youtube.com/shorts/dQw4w9WgXcQ'),
        'dQw4w9WgXcQ',
      );
      expect(isValidYoutubeUrl('https://google.com'), isFalse);

      final links = extractYoutubeLinks(
        'Đất đẹp xem video tại https://youtu.be/dQw4w9WgXcQ và https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      );
      expect(links.length, 1);
      expect(links.first.$2, 'dQw4w9WgXcQ');
    });

    test('ProvinceItem parses nested wards list cleanly', () {
      final province = ProvinceItem.fromJson({
        'name': 'Đồng Nai',
        'slug': 'dong-nai',
        'wards': [
          {'name': 'Xã Bình Sơn'},
          {'name': 'Phường Trảng Dài'},
        ],
      });
      expect(province.name, 'Đồng Nai');
      expect(province.wards, ['Xã Bình Sơn', 'Phường Trảng Dài']);
    });
  });

  testWidgets('StatusBadge renders Vietnamese status label', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StatusBadge(status: 'selling'),
        ),
      ),
    );
    expect(find.text('Đang bán'), findsOneWidget);
  });

  testWidgets('MapPropertyPopup renders property specs and triggers detail CTA',
      (tester) async {
    var tapped = false;
    const sample = Consignment(
      id: 7,
      orderNumber: 88,
      title: 'Đất vườn thổ cư Long Thành',
      address: 'Xã Bình Sơn, Đồng Nai',
      price: 2200000000,
      sellerPhone: '0901234567',
      status: 'selling',
      areaDimensions: '10x25m',
      residentialArea: 100,
      landDirections: ['dong_nam'],
      createdAt: '2026-05-01T00:00:00Z',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MapPropertyPopup(
            property: sample,
            onClose: () {},
            onViewDetail: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Mã: #88'), findsOneWidget);
    expect(find.text('2,2 tỷ'), findsOneWidget);
    expect(find.text('Hướng: Đông Nam'), findsOneWidget);
    await tester.tap(find.text('Xem chi tiết bất động sản'));
    expect(tapped, isTrue);
  });

  group('Kho Đất Hardening — Security, Crash Safety & Edge Cases', () {
    test('extractJsonMap unwraps nested data and rejects HTML/non-Map payloads',
        () {
      expect(
        extractJsonMap({
          'success': true,
          'data': {'id': 42, 'name': 'Kho Đất'},
        }),
        {'id': 42, 'name': 'Kho Đất'},
      );

      expect(
        extractJsonMap(
          {
            'success': true,
            'data': {'id': 42},
          },
          unwrapData: false,
        ),
        {
          'success': true,
          'data': {'id': 42},
        },
      );

      expect(
        () => extractJsonMap('<html><body>502 Bad Gateway</body></html>'),
        throwsA(isA<FormatException>()),
      );
      expect(() => extractJsonMap(null), throwsA(isA<FormatException>()));
      expect(() => extractJsonMap([1, 2, 3]), throwsA(isA<FormatException>()));
    });

    test('extractJsonList handles wrapped lists, raw lists, and HTML safely',
        () {
      expect(
        extractJsonList({
          'data': [
            {'id': 1},
            'invalid-row',
            {'id': 2},
          ],
        }),
        [
          {'id': 1},
          {'id': 2},
        ],
      );
      expect(
        extractJsonList([
          {'name': 'Đồng Nai'},
        ]),
        [
          {'name': 'Đồng Nai'},
        ],
      );
      expect(extractJsonList('<html>502</html>'), isEmpty);
      expect(extractJsonList(null), isEmpty);
    });

    test('parseSafeWebUri allows http/https and blocks dangerous schemes', () {
      expect(
        parseSafeWebUri('https://khodat.com/bat-dong-san/dat-nen')?.host,
        'khodat.com',
      );
      expect(
        parseSafeWebUri('https://maps.app.goo.gl/abc123')?.scheme,
        'https',
      );
      expect(parseSafeWebUri('http://example.com/a')?.scheme, 'http');

      expect(parseSafeWebUri('javascript:alert(1)'), isNull);
      expect(parseSafeWebUri('file:///etc/passwd'), isNull);
      expect(parseSafeWebUri('intent://scan/#Intent;end'), isNull);
      expect(parseSafeWebUri('tel:0901234567'), isNull);
      expect(parseSafeWebUri('   '), isNull);
      expect(parseSafeWebUri('not a valid url with spaces'), isNull);
    });

    test('parseSafeTelUri sanitizes phone numbers and rejects invalid input',
        () {
      expect(parseSafeTelUri('0901 234 567')?.toString(), 'tel:0901234567');
      expect(
        parseSafeTelUri('+84 (901) 234-567')?.toString(),
        'tel:+84901234567',
      );
      expect(parseSafeTelUri('123'), isNull);
      expect(parseSafeTelUri('abc'), isNull);
      expect(parseSafeTelUri(null), isNull);
    });

    test('parseApiError handles FormatException and cancelled Dio requests',
        () {
      expect(
        parseApiError(const FormatException('Phản hồi không hợp lệ')),
        'Phản hồi không hợp lệ',
      );
      final cancelErr = DioException(
        requestOptions: RequestOptions(path: '/public/consignments'),
        type: DioExceptionType.cancel,
      );
      expect(parseApiError(cancelErr), isEmpty);
    });

    test('buildMapClusters handles identical duplicate coordinates safely', () {
      const p1 = Consignment(
        id: 101,
        title: 'Lô A',
        address: 'Long Thành, Đồng Nai',
        price: 1500000000,
        sellerPhone: '0901234567',
        status: 'selling',
        latitude: 10.78,
        longitude: 106.95,
        createdAt: '2026-05-01T00:00:00Z',
      );
      const p2 = Consignment(
        id: 102,
        title: 'Lô B',
        address: 'Long Thành, Đồng Nai',
        price: 1600000000,
        sellerPhone: '0901234567',
        status: 'selling',
        latitude: 10.78,
        longitude: 106.95,
        createdAt: '2026-05-01T00:00:00Z',
      );

      final clustered = buildMapClusters([p1, p2], 10.0);
      expect(clustered.length, 1);
      expect(clustered.first.isCluster, isTrue);
      expect(clustered.first.count, 2);
      expect(clustered.first.center.latitude, 10.78);
      expect(clustered.first.center.longitude, 106.95);

      final unclustered = buildMapClusters([p1, p2], 16.0);
      expect(unclustered.length, 2);
      expect(unclustered.every((n) => !n.isCluster), isTrue);
    });
  });

  group('Kho Đất Phase 3 — Price Words, Upload Security & Quota', () {
    test('priceToVietnameseWords converts VND amounts accurately', () {
      expect(
        priceToVietnameseWords(2500000000),
        'Hai tỷ năm trăm triệu đồng',
      );
      expect(
        priceToVietnameseWords(1450000000),
        'Một tỷ bốn trăm năm mươi triệu đồng',
      );
      expect(
        priceToVietnameseWords(850000000),
        'Tám trăm năm mươi triệu đồng',
      );
      expect(priceToVietnameseWords(0), isEmpty);
      expect(formatDigitsWithDots('2500000000'), '2.500.000.000');
      expect(parsePriceDigits('2.500.000.000'), 2500000000);
    });

    test('UploadRepository.validateImageMeta blocks oversized and unsafe files',
        () {
      expect(
        UploadRepository.validateImageMeta(
          filename: 'land.jpg',
          byteLength: 1024 * 500,
        ),
        isNull,
      );
      expect(
        UploadRepository.validateImageMeta(
          filename: 'payload.svg',
          byteLength: 1024,
        ),
        isNotNull,
      );
      expect(
        UploadRepository.validateImageMeta(
          filename: 'huge.png',
          byteLength: UploadRepository.maxImageBytes + 1,
        ),
        isNotNull,
      );
      expect(
        UploadRepository.validateImageMeta(
          filename: 'empty.jpg',
          byteLength: 0,
        ),
        isNotNull,
      );
    });

    test('PostingQuota parses active unlimited package and free posts', () {
      final quota = PostingQuota.fromJson({
        'free_posts_remaining': 2,
        'package_posts_remaining': 0,
        'total_remaining': 2,
        'can_post': true,
        'active_package': {
          'name': 'Gói 6 tháng',
          'expires_at': '31/12/2026',
          'remaining_days': 90,
          'post_limit': -1,
        },
        'total_consignments': 5,
      });

      expect(quota.canPost, isTrue);
      expect(quota.isUnlimited, isTrue);
      expect(quota.activePackageName, 'Gói 6 tháng');
      expect(quota.activePackageRemainingDays, 90);
      expect(quota.freePostsRemaining, 2);
    });
  });

  group('Kho Đất Phase 4 — VietQR Sepay & Posting Packages', () {
    test('BankTransferInfo builds valid VietQR URL and Sepay transfer content',
        () {
      expect(BankTransferInfo.resolveVietQrBankCode('Vietcombank'), 'VCB');
      expect(BankTransferInfo.resolveVietQrBankCode('MB Bank'), 'MB');
      expect(
        BankTransferInfo.buildSepayContent('0901 234 567', 500000),
        'KHODAT 0901234567 500000',
      );

      final info = BankTransferInfo.fromJson(
        {
          'bank_name': 'Vietcombank',
          'account_number': '0123456789',
          'account_name': 'CONG TY KHO DAT',
          'amount': 500000,
        },
        overrideContent: 'KHODAT 0901234567 500000',
      );

      final qrUrl = info.buildVietQrUrl();
      expect(qrUrl, isNotNull);
      final parsed = Uri.parse(qrUrl!);
      expect(parsed.scheme, 'https');
      expect(parsed.host, 'img.vietqr.io');
      expect(parsed.path, '/image/VCB-0123456789-compact2.png');
      expect(parsed.queryParameters['amount'], '500000');
      expect(parsed.queryParameters['addInfo'], 'KHODAT 0901234567 500000');
    });

    test('PostingPackageModel and CurrentPackageSummary parse backend payload',
        () {
      final pkg = PostingPackageModel.fromJson({
        'id': 3,
        'name': 'Gói 6 tháng VIP',
        'slug': 'goi-6-thang',
        'duration_months': 6,
        'price': '499000',
        'original_price': '600000',
        'discount_percentage': 17,
        'post_limit': -1,
        'priority_support': true,
        'is_popular': true,
        'features': ['Đăng không giới hạn', 'Duyệt ưu tiên'],
      });
      expect(pkg.isUnlimited, isTrue);
      expect(pkg.isPopular, isTrue);
      expect(pkg.price, 499000);
      expect(pkg.features.length, 2);

      final current = CurrentPackageSummary.fromJson({
        'success': true,
        'data': {
          'package_name': 'Gói 6 tháng VIP',
          'expires_at': '31/12/2026',
          'remaining_days': 120,
        },
        'free_posts_remaining': 0,
        'can_post': true,
      });
      expect(current.hasActivePackage, isTrue);
      expect(current.remainingDays, 120);
      expect(current.canPost, isTrue);
    });
  });

  group('Kho Đất Phase 5 — Realtime Support & AI Chatbot', () {
    test('SupportTicketModel and SupportMessageModel parse REST & Socket shapes',
        () {
      final ticket = SupportTicketModel.fromJson({
        'id': 12,
        'ticket_number': 'TK20261128AB12',
        'subject': 'Kiểm tra giao dịch nạp ví',
        'category': 'payment',
        'priority': 'high',
        'status': 'in_progress',
        'created_at': '2026-11-28T09:00:00Z',
        'messages': [
          {
            'id': 1,
            'user_id': 5,
            'message': 'Xin kiểm tra giao dịch TXN123',
            'is_admin': false,
            'created_at': '2026-11-28T09:01:00Z',
          },
        ],
      });
      expect(ticket.ticketNumber, 'TK20261128AB12');
      expect(ticket.categoryLabel, 'Thanh toán / Ví');
      expect(ticket.messages.length, 1);

      final socketMsg = SupportMessageModel.fromJson({
        'ticketId': 12,
        'message': 'Admin đã kiểm tra xong ạ',
        'userName': 'Admin Kho Đất',
        'isAdmin': true,
        'timestamp': '2026-11-28T09:02:00Z',
      });
      expect(socketMsg.isAdmin, isTrue);
      expect(socketMsg.senderName, 'Admin Kho Đất');
    });

    test('ChatbotReply extracts native slug from both /dat/ and /bat-dong-san/',
        () {
      final reply = ChatbotReply.fromJson({
        'is_property_query': true,
        'reply': 'Em gợi ý 2 lô đất phù hợp ạ:',
        'consignments': [
          {
            'id': 88,
            'title': 'Đất nền Long Thành',
            'price': 1850000000,
            'price_display': '1.9 tỷ',
            'address': 'Long Thành, Đồng Nai',
            'area': '5x20m',
            'url': 'https://khodat.com/dat/dat-nen-long-thanh-88',
          },
          {
            'id': 99,
            'title': 'Đất vườn Bảo Lộc',
            'price': 2100000000,
            'price_display': '2.1 tỷ',
            'url': 'https://khodat.com/bat-dong-san/dat-vuon-bao-loc-99',
          },
        ],
      });

      expect(reply.isPropertyQuery, isTrue);
      expect(reply.consignments.length, 2);
      expect(reply.consignments[0].detailSlugOrId, 'dat-nen-long-thanh-88');
      expect(reply.consignments[1].detailSlugOrId, 'dat-vuon-bao-loc-99');
    });
  });
}
