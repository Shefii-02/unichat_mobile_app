import '../network/api.dart';
import 'app_routes.dart';

/// Lead installment plans and payments against `/api/v1/app/installments*`.
class InstallmentsApi {
  InstallmentsApi._();

  /// A lead's installment plan.
  static Future<Map<String, dynamic>> forLead(
    Object a0, {
    Map<String, dynamic>? query,
  }) => Api.one(SalesRoutes.leadsByLeadInstallments(a0), query: query);

  /// Create a plan.
  static Future<Map<String, dynamic>> createPlan(Object a0, {Object? data}) =>
      Api.post(SalesRoutes.leadsByLeadInstallmentsPlan(a0), data: data);

  /// Change due date / amount.
  static Future<Map<String, dynamic>> update(Object a0, {Object? data}) =>
      Api.patch(SalesRoutes.installmentsById(a0), data: data);

  /// Record a payment.
  static Future<Map<String, dynamic>> pay(Object a0, {Object? data}) =>
      Api.post(SalesRoutes.installmentsByIdPay(a0), data: data);

  /// Log a follow-up.
  static Future<Map<String, dynamic>> followUp(Object a0, {Object? data}) =>
      Api.post(SalesRoutes.installmentsByIdFollowup(a0), data: data);

  /// Waive an installment.
  static Future<Map<String, dynamic>> waive(Object a0, {Object? data}) =>
      Api.post(SalesRoutes.installmentsByIdWaive(a0), data: data);

  /// Reverse a payment.
  static Future<Map<String, dynamic>> reversePayment(
    Object a0, {
    Object? data,
  }) => Api.post(
    SalesRoutes.installmentsPaymentsByPaymentIdReverse(a0),
    data: data,
  );
}
