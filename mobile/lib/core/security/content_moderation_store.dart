import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/consignments/domain/consignment.dart';

/// Persisted local content-moderation state supporting Apple Guideline 1.2 & Google Play UGC rules.
class ContentModerationState {
  final Set<int> hiddenPropertyIds;
  final Set<String> blockedSellerPhones;
  final Set<int> reportedPropertyIds;

  const ContentModerationState({
    this.hiddenPropertyIds = const {},
    this.blockedSellerPhones = const {},
    this.reportedPropertyIds = const {},
  });

  int get totalHiddenRules =>
      hiddenPropertyIds.length + blockedSellerPhones.length;

  /// Returns true if a listing should be immediately hidden from feeds and maps.
  bool isHidden(Consignment item) {
    if (hiddenPropertyIds.contains(item.id)) return true;
    final seller = normalizePhoneDigits(item.sellerPhone);
    if (seller.isNotEmpty && blockedSellerPhones.contains(seller)) return true;
    final consigner = normalizePhoneDigits(item.consignerPhone ?? '');
    if (consigner.isNotEmpty && blockedSellerPhones.contains(consigner)) {
      return true;
    }
    return false;
  }

  ContentModerationState copyWith({
    Set<int>? hiddenPropertyIds,
    Set<String>? blockedSellerPhones,
    Set<int>? reportedPropertyIds,
  }) {
    return ContentModerationState(
      hiddenPropertyIds: hiddenPropertyIds ?? this.hiddenPropertyIds,
      blockedSellerPhones: blockedSellerPhones ?? this.blockedSellerPhones,
      reportedPropertyIds: reportedPropertyIds ?? this.reportedPropertyIds,
    );
  }

  static String normalizePhoneDigits(String raw) =>
      raw.replaceAll(RegExp(r'[^0-9]'), '');
}

class ContentModerationNotifier extends StateNotifier<ContentModerationState> {
  static const _hiddenIdsKey = 'khodat_hidden_property_ids_v1';
  static const _blockedPhonesKey = 'khodat_blocked_seller_phones_v1';
  static const _reportedIdsKey = 'khodat_reported_property_ids_v1';

  final SharedPreferences? _injectedPrefs;

  ContentModerationNotifier({SharedPreferences? prefs})
      : _injectedPrefs = prefs,
        super(const ContentModerationState()) {
    load();
  }

  Future<SharedPreferences?> _getPrefs() async {
    if (_injectedPrefs != null) return _injectedPrefs;
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  Future<void> load() async {
    final prefs = await _getPrefs();
    if (prefs == null) return;
    final hiddenIds = (prefs.getStringList(_hiddenIdsKey) ?? const [])
        .map(int.tryParse)
        .whereType<int>()
        .toSet();
    final blockedPhones =
        (prefs.getStringList(_blockedPhonesKey) ?? const []).toSet();
    final reportedIds = (prefs.getStringList(_reportedIdsKey) ?? const [])
        .map(int.tryParse)
        .whereType<int>()
        .toSet();
    state = ContentModerationState(
      hiddenPropertyIds: hiddenIds,
      blockedSellerPhones: blockedPhones,
      reportedPropertyIds: reportedIds,
    );
  }

  Future<void> _persist() async {
    final prefs = await _getPrefs();
    if (prefs == null) return;
    await Future.wait([
      prefs.setStringList(
        _hiddenIdsKey,
        state.hiddenPropertyIds.map((e) => e.toString()).toList(),
      ),
      prefs.setStringList(
        _blockedPhonesKey,
        state.blockedSellerPhones.toList(),
      ),
      prefs.setStringList(
        _reportedIdsKey,
        state.reportedPropertyIds.map((e) => e.toString()).toList(),
      ),
    ]);
  }

  Future<void> hideProperty(int propertyId) async {
    state = state.copyWith(
      hiddenPropertyIds: {...state.hiddenPropertyIds, propertyId},
    );
    await _persist();
  }

  Future<void> unhideProperty(int propertyId) async {
    final next = Set<int>.from(state.hiddenPropertyIds)..remove(propertyId);
    state = state.copyWith(hiddenPropertyIds: next);
    await _persist();
  }

  Future<void> blockSellerPhone(String rawPhone) async {
    final normalized = ContentModerationState.normalizePhoneDigits(rawPhone);
    if (normalized.length < 7) return;
    state = state.copyWith(
      blockedSellerPhones: {...state.blockedSellerPhones, normalized},
    );
    await _persist();
  }

  Future<void> unblockSellerPhone(String phone) async {
    final next = Set<String>.from(state.blockedSellerPhones)..remove(phone);
    state = state.copyWith(blockedSellerPhones: next);
    await _persist();
  }

  Future<void> markReported(int propertyId) async {
    state = state.copyWith(
      reportedPropertyIds: {...state.reportedPropertyIds, propertyId},
    );
    await _persist();
  }

  Future<void> clearAll() async {
    state = const ContentModerationState();
    await _persist();
  }
}

final contentModerationProvider =
    StateNotifierProvider<ContentModerationNotifier, ContentModerationState>(
  (ref) => ContentModerationNotifier(),
);
