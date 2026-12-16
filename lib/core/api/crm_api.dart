import '../network/api.dart';
import 'app_routes.dart';

/// CRM calendar, deals, segments and tasks against `/api/v1/app/crm/*`.
class CrmApi {
  CrmApi._();

  /// Calendar events.
  static Future<Map<String, dynamic>> calendarEvents({
    Map<String, dynamic>? query,
  }) => Api.one(SalesRoutes.crmCalendarEvents, query: query);

  /// Book an event.
  static Future<Map<String, dynamic>> addCalendarEvent({Object? data}) =>
      Api.post(SalesRoutes.crmCalendarEvents, data: data);

  /// Cancel an event.
  static Future<void> cancelCalendarEvent(Object a0) =>
      Api.delete(SalesRoutes.crmCalendarEventsById(a0));

  /// Mark completed.
  static Future<Map<String, dynamic>> completeCalendarEvent(
    Object a0, {
    Object? data,
  }) => Api.post(SalesRoutes.crmCalendarEventsByIdComplete(a0), data: data);

  /// Mark no-show.
  static Future<Map<String, dynamic>> noShowCalendarEvent(
    Object a0, {
    Object? data,
  }) => Api.post(SalesRoutes.crmCalendarEventsByIdNoShow(a0), data: data);

  /// Add a deal.
  static Future<Map<String, dynamic>> addDeal({Object? data}) =>
      Api.post(SalesRoutes.crmDeals, data: data);

  /// Delete a deal.
  static Future<void> deleteDeal(Object a0) =>
      Api.delete(SalesRoutes.crmDealsById(a0));

  /// Move a deal to a stage.
  static Future<Map<String, dynamic>> moveDeal(Object a0, {Object? data}) =>
      Api.patch(SalesRoutes.crmDealsByIdStage(a0), data: data);

  /// Save a segment.
  static Future<Map<String, dynamic>> addSegment({Object? data}) =>
      Api.post(SalesRoutes.crmSegments, data: data);

  /// Delete a segment.
  static Future<void> deleteSegment(Object a0) =>
      Api.delete(SalesRoutes.crmSegmentsById(a0));

  /// Add a task.
  static Future<Map<String, dynamic>> addTask({Object? data}) =>
      Api.post(SalesRoutes.crmTasks, data: data);

  /// Edit a task.
  static Future<Map<String, dynamic>> updateTask(Object a0, {Object? data}) =>
      Api.patch(SalesRoutes.crmTasksById(a0), data: data);

  /// Delete a task.
  static Future<void> deleteTask(Object a0) =>
      Api.delete(SalesRoutes.crmTasksById(a0));

  /// Done / reopen a task.
  static Future<Map<String, dynamic>> toggleTask(Object a0, {Object? data}) =>
      Api.post(SalesRoutes.crmTasksByIdToggle(a0), data: data);
}
