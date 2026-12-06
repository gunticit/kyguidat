import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/json_helpers.dart';

final chatbotRepositoryProvider = Provider<ChatbotRepository>((ref) {
  return ChatbotRepository(ref.read(publicDioProvider));
});

/// Property recommendation returned by `POST /api/public/chatbot`.
class ChatbotPropertyCardData {
  final int? id;
  final String title;
  final double price;
  final String priceDisplay;
  final String address;
  final String area;
  final String? featuredImage;
  final String? url;

  const ChatbotPropertyCardData({
    this.id,
    required this.title,
    required this.price,
    required this.priceDisplay,
    required this.address,
    required this.area,
    this.featuredImage,
    this.url,
  });

  /// Extracts slug or ID from `/dat/{slug}` or `/bat-dong-san/{slug}` for native in-app navigation.
  String? get detailSlugOrId {
    if (url != null && url!.isNotEmpty) {
      final parsed = Uri.tryParse(url!);
      if (parsed != null && parsed.pathSegments.isNotEmpty) {
        final segs = parsed.pathSegments.where((s) => s.isNotEmpty).toList();
        if (segs.length >= 2 &&
            (segs[segs.length - 2] == 'dat' ||
                segs[segs.length - 2] == 'bat-dong-san')) {
          return segs.last;
        }
      }
    }
    return id?.toString();
  }

  factory ChatbotPropertyCardData.fromJson(Map<String, dynamic> json) {
    return ChatbotPropertyCardData(
      id: int.tryParse(json['id']?.toString() ?? ''),
      title: json['title']?.toString() ?? 'Bất động sản Kho Đất',
      price: double.tryParse(json['price']?.toString() ?? '0') ?? 0,
      priceDisplay: json['price_display']?.toString() ?? 'Liên hệ',
      address: json['address']?.toString() ??
          '${json['ward'] ?? ''} ${json['province'] ?? ''}'.trim(),
      area: json['area']?.toString() ?? '',
      featuredImage: json['featured_image']?.toString(),
      url: json['url']?.toString(),
    );
  }
}

class ChatbotReply {
  final bool isPropertyQuery;
  final String reply;
  final List<ChatbotPropertyCardData> consignments;

  const ChatbotReply({
    required this.isPropertyQuery,
    required this.reply,
    this.consignments = const [],
  });

  factory ChatbotReply.fromJson(Map<String, dynamic> json) {
    final rawList = json['consignments'];
    final cards = rawList is List
        ? rawList
            .whereType<Map>()
            .map(
              (e) => ChatbotPropertyCardData.fromJson(
                Map<String, dynamic>.from(e),
              ),
            )
            .toList()
        : const <ChatbotPropertyCardData>[];

    return ChatbotReply(
      isPropertyQuery: json['is_property_query'] == true,
      reply: json['reply']?.toString() ??
          'Em chưa tìm thấy thông tin phù hợp, anh/chị thử mô tả khu vực và tầm giá cụ thể hơn nhé.',
      consignments: cards,
    );
  }
}

class ChatbotRepository {
  final Dio _publicDio;

  ChatbotRepository(this._publicDio);

  Future<ChatbotReply> ask({
    required String text,
    required String guestId,
    CancelToken? cancelToken,
  }) async {
    final response = await _publicDio.post(
      '/public/chatbot',
      data: {
        'text': text,
        'guest_id': guestId,
      },
      cancelToken: cancelToken,
      options: Options(receiveTimeout: const Duration(seconds: 45)),
    );
    return ChatbotReply.fromJson(extractJsonMap(response.data));
  }
}
