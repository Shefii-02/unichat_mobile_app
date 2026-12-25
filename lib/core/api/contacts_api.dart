import 'package:dio/dio.dart';
import '../network/api.dart';
import 'app_routes.dart';

/// Contacts, labels, blacklist and a contact's conversations.
class ContactsApi {
  ContactsApi._();

  /// Contacts.
  static Future<List<Map<String, dynamic>>> list({
    Map<String, dynamic>? query,
  }) => Api.list(SalesRoutes.contacts, query: query);

  /// Add a contact.
  static Future<Map<String, dynamic>> create({Object? data}) =>
      Api.post(SalesRoutes.contacts, data: data);

  /// Edit a contact.
  static Future<Map<String, dynamic>> update(Object a0, {Object? data}) =>
      Api.put(SalesRoutes.contactsByContact(a0), data: data);

  /// Set a contact's labels.
  static Future<Map<String, dynamic>> setLabels(Object a0, {Object? data}) =>
      Api.post(SalesRoutes.contactsByContactLabels(a0), data: data);

  /// The contact's WhatsApp labels — one block per WA Chat number it has a chat on (labels, the ones applied, any error for that number).
  static Future<Map<String, dynamic>> waLabels(Object a0) async {
    final r = await Api.raw.get('/contacts/$a0/wa-labels');
    return (r.data as Map).cast<String, dynamic>();
  }

  /// Make the chat on one number carry exactly [labelIds] (new names are created first); the change goes to WhatsApp itself.
  static Future<Map<String, dynamic>> setWaLabels(Object a0, {required int sessionId, required List<String> labelIds, List<String> newNames = const []}) =>
      Api.post('/contacts/$a0/wa-labels', data: {'session_id': sessionId, 'label_ids': labelIds, if (newNames.isNotEmpty) 'new_names': newNames});

  /// A contact's conversations.
  static Future<Response> conversations(
    Object a0, {
    Map<String, dynamic>? queryParameters,
  }) => Api.raw.get(
    SalesRoutes.conversationsContactByContact(a0),
    queryParameters: queryParameters,
  );

  /// Labels.
  static Future<List<Map<String, dynamic>>> labels({
    Map<String, dynamic>? query,
  }) => Api.list(WaChatRoutes.labels, query: query);

  /// Add a label.
  static Future<Map<String, dynamic>> addLabel({Object? data}) =>
      Api.post(WaChatRoutes.labels, data: data);

  /// Edit a label.
  static Future<Map<String, dynamic>> updateLabel(Object a0, {Object? data}) =>
      Api.put(WaChatRoutes.labelsByLabel(a0), data: data);

  /// Delete a label.
  static Future<void> deleteLabel(Object a0) =>
      Api.delete(WaChatRoutes.labelsByLabel(a0));

  /// Add to the blacklist.
  static Future<Map<String, dynamic>> block({Object? data}) =>
      Api.post(WaChatRoutes.blacklist, data: data);

  /// Remove from the blacklist.
  static Future<void> unblock(Object a0) =>
      Api.delete(WaChatRoutes.blacklistById(a0));
}
