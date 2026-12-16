import 'package:dio/dio.dart';
import '../network/api.dart';
import 'app_routes.dart';

/// Lead assignment queue, auto-assign rules and working hours against `/api/v1/app/lead-assignments*`.
class LeadAssignmentsApi {
  LeadAssignmentsApi._();

  /// The assignment queue (status filter).
  static Future<List<Map<String, dynamic>>> list({
    Map<String, dynamic>? query,
  }) => Api.list(SalesRoutes.leadAssignments, query: query);

  /// Queue counters.
  static Future<Map<String, dynamic>> stats({Map<String, dynamic>? query}) =>
      Api.one(SalesRoutes.leadAssignmentsStats, query: query);

  /// Accept an offered lead.
  static Future<Map<String, dynamic>> accept(Object a0, {Object? data}) =>
      Api.post(SalesRoutes.leadAssignmentsByIdAccept(a0), data: data);

  /// Decline an offered lead.
  static Future<Map<String, dynamic>> decline(Object a0, {Object? data}) =>
      Api.post(SalesRoutes.leadAssignmentsByIdDecline(a0), data: data);

  /// Mark an assignment done.
  static Future<Map<String, dynamic>> complete(Object a0, {Object? data}) =>
      Api.post(SalesRoutes.leadAssignmentsByIdComplete(a0), data: data);

  /// Transfer to someone else.
  static Future<Map<String, dynamic>> transfer(Object a0, {Object? data}) =>
      Api.post(SalesRoutes.leadAssignmentsByIdTransfer(a0), data: data);

  /// Auto-assign rules.
  static Future<Map<String, dynamic>> rules({Map<String, dynamic>? query}) =>
      Api.one(SalesRoutes.leadAssignmentRules, query: query);

  /// Save the rules.
  static Future<Map<String, dynamic>> saveRules({Object? data}) =>
      Api.post(SalesRoutes.leadAssignmentRules, data: data);

  /// Working hours + holidays.
  static Future<Map<String, dynamic>> workingHours({
    Map<String, dynamic>? query,
  }) => Api.one(HrRoutes.workingHours, query: query);

  /// Save working hours.
  static Future<Response> saveWorkingHours({Object? data}) =>
      Api.raw.put(HrRoutes.workingHours, data: data);

  /// Add a holiday.
  static Future<Map<String, dynamic>> addHoliday({Object? data}) =>
      Api.post(HrRoutes.workingHoursHolidays, data: data);
}
