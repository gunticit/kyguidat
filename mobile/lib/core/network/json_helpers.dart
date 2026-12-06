/// Crash-safe JSON extraction helpers protecting against non-JSON responses
/// (e.g., Nginx 502 HTML pages, empty bodies, or malformed payloads).
Map<String, dynamic> extractJsonMap(
  dynamic raw, {
  bool unwrapData = true,
}) {
  if (raw is! Map) {
    throw const FormatException('Dữ liệu phản hồi từ máy chủ không hợp lệ.');
  }
  final root = Map<String, dynamic>.from(raw);
  if (unwrapData && root['data'] is Map) {
    return Map<String, dynamic>.from(root['data'] as Map);
  }
  return root;
}

/// Safely extracts a list of maps from `{ data: [...] }` or `[...]`.
List<Map<String, dynamic>> extractJsonList(dynamic raw) {
  final dynamic listCandidate = raw is Map ? raw['data'] : raw;
  if (listCandidate is! List) return const [];
  return listCandidate
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();
}
