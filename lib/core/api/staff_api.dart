import '../network/api.dart';
import 'app_routes.dart';

/// Staff lookups the sales screens use (pickers, assignment availability).
class StaffApi {
  StaffApi._();

  /// Staff list.
  static Future<List<Map<String, dynamic>>> list({
    Map<String, dynamic>? query,
  }) => Api.list(CompanyAdminRoutes.staff, query: query);

  /// Who is available for assignment.
  static Future<List<Map<String, dynamic>>> availability({
    Map<String, dynamic>? query,
  }) => Api.list(CompanyAdminRoutes.staffAvailability, query: query);
}
