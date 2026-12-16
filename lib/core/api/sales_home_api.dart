import 'package:dio/dio.dart';
import '../network/dio_client.dart';
import 'app_routes.dart';

/// The Sales Home against `/api/v1/app/sales/*`.
class SalesHomeApi {
  SalesHomeApi._();
  static Dio get _dio => DioClient.laravelDio;

  /// The stat cards, in display order. Each: `{key, title, tint, wide, display, primary{label,value}, secondary{label,value}, caption, redirect{route, query}}`.
  static Future<List<Map<String, dynamic>>> dashboard() async {
    final body = (await _dio.get(SalesRoutes.salesDashboard)).data;
    final cards =
        (body is Map
                ? (body['data'] is Map ? body['data']['cards'] : body['cards'])
                : null)
            as List? ??
        const [];
    return cards
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
  }

  /// One page of a Home list. `tab`: hot | tasks | followups | installments. For `tasks`, `scope`: overdue | today | done.
  static Future<Map<String, dynamic>> feed(
    String tab, {
    int offset = 0,
    int limit = 10,
    String? scope,
  }) async {
    final res = await _dio.get(
      SalesRoutes.salesFeed,
      queryParameters: {
        'tab': tab,
        'offset': offset,
        'limit': limit,
        if (scope != null) 'scope': scope,
      },
    );
    return res.data as Map<String, dynamic>;
  }
}
