/// Generic pagination wrapper supporting both Laravel LengthAwarePaginator
/// (`{ data: { current_page, data: [...], last_page, total } }`)
/// and Go API Gateway (`{ data: [...], meta: { current_page, last_page, total } }`).
class PaginatedResponse<T> {
  final List<T> items;
  final int currentPage;
  final int lastPage;
  final int total;
  final int perPage;

  const PaginatedResponse({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
    required this.perPage,
  });

  bool get hasMore => currentPage < lastPage;

  factory PaginatedResponse.fromJson(
    dynamic raw,
    T Function(Map<String, dynamic> json) fromItem,
  ) {
    if (raw is! Map<String, dynamic>) {
      return const PaginatedResponse(
        items: [],
        currentPage: 1,
        lastPage: 1,
        total: 0,
        perPage: 15,
      );
    }

    final dataField = raw['data'];
    final metaField = raw['meta'];

    List<dynamic> rawList = const [];
    int currentPage = 1;
    int lastPage = 1;
    int total = 0;
    int perPage = 15;

    if (dataField is Map<String, dynamic> && dataField['data'] is List) {
      // Laravel LengthAwarePaginator shape
      rawList = dataField['data'] as List<dynamic>;
      currentPage = _toInt(dataField['current_page'], 1);
      lastPage = _toInt(dataField['last_page'], 1);
      total = _toInt(dataField['total'], rawList.length);
      perPage = _toInt(dataField['per_page'], 15);
    } else if (dataField is List) {
      // Go API Gateway or PublicConsignmentController shape
      rawList = dataField;
      if (metaField is Map<String, dynamic>) {
        currentPage = _toInt(metaField['current_page'] ?? metaField['page'], 1);
        lastPage = _toInt(metaField['last_page'] ?? metaField['total_pages'], 1);
        total = _toInt(metaField['total'], rawList.length);
        perPage = _toInt(metaField['per_page'] ?? metaField['limit'], 15);
      } else {
        total = _toInt(raw['total'], rawList.length);
      }
    }

    final parsed = <T>[];
    for (final entry in rawList) {
      if (entry is Map<String, dynamic>) {
        parsed.add(fromItem(entry));
      }
    }

    return PaginatedResponse<T>(
      items: parsed,
      currentPage: currentPage,
      lastPage: lastPage < 1 ? 1 : lastPage,
      total: total,
      perPage: perPage,
    );
  }

  static int _toInt(dynamic v, int fallback) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }
}
