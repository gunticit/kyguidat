import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/json_helpers.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository(ref.read(dioProvider));
});

/// Typed overview matching `DashboardService::getOverview`.
class DashboardOverview {
  final double walletBalance;
  final double frozenBalance;
  final int totalConsignments;
  final int pendingConsignments;
  final int sellingConsignments;
  final int soldConsignments;
  final double totalDeposited;
  final int pendingPayments;
  final int openTickets;

  const DashboardOverview({
    this.walletBalance = 0,
    this.frozenBalance = 0,
    this.totalConsignments = 0,
    this.pendingConsignments = 0,
    this.sellingConsignments = 0,
    this.soldConsignments = 0,
    this.totalDeposited = 0,
    this.pendingPayments = 0,
    this.openTickets = 0,
  });

  factory DashboardOverview.fromJson(Map<String, dynamic> json) {
    final wallet =
        json['wallet'] is Map ? Map<String, dynamic>.from(json['wallet']) : {};
    final consignments = json['consignments'] is Map
        ? Map<String, dynamic>.from(json['consignments'])
        : {};
    final payments = json['payments'] is Map
        ? Map<String, dynamic>.from(json['payments'])
        : {};
    final support = json['support'] is Map
        ? Map<String, dynamic>.from(json['support'])
        : {};

    return DashboardOverview(
      walletBalance: _toDouble(wallet['balance']),
      frozenBalance: _toDouble(wallet['frozen_balance']),
      totalConsignments: _toInt(consignments['total']),
      pendingConsignments: _toInt(consignments['pending']),
      sellingConsignments: _toInt(consignments['selling']),
      soldConsignments: _toInt(consignments['sold']),
      totalDeposited: _toDouble(payments['total_deposited']),
      pendingPayments: _toInt(payments['pending']),
      openTickets: _toInt(support['open_tickets']),
    );
  }

  static int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? 0;
    return 0;
  }

  static double _toDouble(dynamic v) {
    if (v is double) return v;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? 0;
    return 0;
  }
}

class DashboardRepository {
  final Dio _dio;

  DashboardRepository(this._dio);

  Future<DashboardOverview> getOverview() async {
    final response = await _dio.get('/dashboard');
    return DashboardOverview.fromJson(extractJsonMap(response.data));
  }

  Future<Map<String, dynamic>> getStats() async {
    final response = await _dio.get('/dashboard/stats');
    return extractJsonMap(response.data);
  }

  Future<List<Map<String, dynamic>>> getRecentActivities({
    int limit = 10,
  }) async {
    final response = await _dio.get(
      '/dashboard/recent-activities',
      queryParameters: {'limit': limit},
    );
    return extractJsonList(response.data);
  }
}
