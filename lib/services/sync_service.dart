import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;

import '../data/database_helper.dart';

class SyncService {
  static const String apiBaseUrl = 'https://example.com';
  static const String reportsEndpoint = '$apiBaseUrl/daily-reports';

  final Connectivity _connectivity = Connectivity();

  Future<bool> _isOnline() async {
    final List<ConnectivityResult> results =
        await _connectivity.checkConnectivity();
    return results.any((result) => result != ConnectivityResult.none);
  }

  /// Returns the number of reports successfully synced.
  Future<int> syncPendingReports() async {
    if (!await _isOnline()) {
      return 0;
    }

    final List<Map<String, dynamic>> pendingReports =
        await DatabaseHelper.getPendingReports();

    int syncedCount = 0;

    for (final report in pendingReports) {
      try {
        final http.Response response = await http.post(
          Uri.parse(reportsEndpoint),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(report),
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          await DatabaseHelper.updateReportSyncStatus(
            reportId: report['id'] as String,
            syncStatus: 'synced',
          );
          syncedCount++;
        } else {
          // Server rejected the report; leave it pending and continue.
          // In production, log the status code and body here.
        }
      } catch (_) {
        // Network or serialization failure; keep the report pending so it
        // is retried on the next sync attempt.
      }
    }

    return syncedCount;
  }
}
