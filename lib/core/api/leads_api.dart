import 'package:dio/dio.dart';
import '../network/api.dart';
import '../network/dio_client.dart';
import 'app_routes.dart';

/// Leads against `/api/v1/app/leads*` — reads, the lead detail actions and the lead reports. Methods named `list` / `detail` / `analytics` / `priorities` / `sources` return the response body as the backend sent it; the rest go through `Api` (envelope unwrapped).
class LeadsApi {
  LeadsApi._();

  static Dio get _dio => DioClient.laravelDio;

  /// A page of leads. `query` takes the filters the list supports (page, per_page, stage, priority, source, assigned_to, search, followup, …).
  static Future<Map<String, dynamic>> list(Map<String, dynamic> query) async =>
      (await _dio.get(SalesRoutes.leads, queryParameters: query)).data
          as Map<String, dynamic>;

  /// Which Contact details buttons the company shows (Leads Settings on the web): `{ phone_call: true, ivr_call: false, … }`. A missing key = shown.
  static Future<Map<String, dynamic>> contactActions() async {
    final d = (await _dio.get('/leads/contact-actions')).data;
    return Map<String, dynamic>.from((d is Map ? d['data'] : null) as Map? ?? const {});
  }

  /// One lead: `{ lead: {...} }`.
  static Future<Map<String, dynamic>> detail(int id) async =>
      (await _dio.get(SalesRoutes.leadsByLead(id))).data
          as Map<String, dynamic>;

  /// The numbers on the Leads page cards: `{ analytics: {...} }`. `staffId` = whose leads (a person may ask for their own).
  static Future<Map<String, dynamic>> analytics({int? staffId}) async =>
      (await _dio.get(
            SalesRoutes.leadsAnalytics,
            queryParameters: {if (staffId != null) 'staff_id': staffId},
          )).data
          as Map<String, dynamic>;

  /// Filter drawer options.
  static Future<Map<String, dynamic>> priorities() async =>
      (await _dio.get(SalesRoutes.leadsPriorities)).data
          as Map<String, dynamic>;
  static Future<Map<String, dynamic>> sources() async =>
      (await _dio.get(SalesRoutes.leadsSources)).data as Map<String, dynamic>;

  /// Leads as plain rows (page, per_page, assigned_to, search …).
  static Future<List<Map<String, dynamic>>> rows({
    Map<String, dynamic>? query,
  }) => Api.list(SalesRoutes.leads, query: query);

  /// Create a lead.
  static Future<Map<String, dynamic>> create({Object? data}) =>
      Api.post(SalesRoutes.leads, data: data);

  /// Hand several leads to one person: `{lead_ids, staff_id}`.
  static Future<Map<String, dynamic>> bulkAssign({Object? data}) =>
      Api.post(SalesRoutes.leadsBulkAssign, data: data);

  /// Delete several leads: `{lead_ids}`.
  static Future<Map<String, dynamic>> bulkDelete({Object? data}) =>
      Api.post(SalesRoutes.leadsBulkDelete, data: data);

  /// Move (`move`, optionally `assign_to`) or discard (`discard`) held leads: `{ids}`.
  static Future<Map<String, dynamic>> heldAction(String kind, {Object? data}) =>
      Api.post(kind == 'discard' ? SalesRoutes.leadsHeldDiscard : SalesRoutes.leadsHeldMove, data: data);

  /// Leads held for review (Lead review page).
  static Future<Response> held({Map<String, dynamic>? queryParameters}) =>
      Api.raw.get(SalesRoutes.leadsHeld, queryParameters: queryParameters);

  /// Lead activity log.
  static Future<List<Map<String, dynamic>>> logs({
    Map<String, dynamic>? query,
  }) => Api.list(SalesRoutes.leadsLogs, query: query);

  /// Where leads can come from (form dropdown).
  static Future<List<Map<String, dynamic>>> origins({
    Map<String, dynamic>? query,
  }) => Api.list(SalesRoutes.leadsOrigins, query: query);

  /// The lead report with its filters.
  static Future<Map<String, dynamic>> report({Map<String, dynamic>? query}) =>
      Api.one(SalesRoutes.leadsReport, query: query);

  /// Source report.
  static Future<Response> reportSources({
    Map<String, dynamic>? queryParameters,
  }) => Api.raw.get(
    SalesRoutes.leadsReportsSources,
    queryParameters: queryParameters,
  );

  /// Save a report's filters.
  static Future<Map<String, dynamic>> saveReport({Object? data}) =>
      Api.post(SalesRoutes.leadsSavedReports, data: data);

  /// Delete a saved report.
  static Future<void> deleteSavedReport(Object a0) =>
      Api.delete(SalesRoutes.leadsSavedReportsById(a0));

  /// One lead, unwrapped.
  static Future<Map<String, dynamic>> get(
    Object a0, {
    Map<String, dynamic>? query,
  }) => Api.one(SalesRoutes.leadsByLead(a0), query: query);

  /// Delete a lead.
  static Future<void> remove(Object a0) =>
      Api.delete(SalesRoutes.leadsByLead(a0));

  /// Update a lead (stage, fields …).
  static Future<Map<String, dynamic>> update(Object a0, {Object? data}) =>
      Api.put(SalesRoutes.leadsByLead(a0), data: data);

  /// A lead's call / follow-up log.
  static Future<List<Map<String, dynamic>>> activities(
    Object a0, {
    Map<String, dynamic>? query,
  }) => Api.list(SalesRoutes.leadsByLeadActivities(a0), query: query);

  /// Log a call / follow-up.
  static Future<Map<String, dynamic>> addActivity(Object a0, {Object? data}) =>
      Api.post(SalesRoutes.leadsByLeadActivities(a0), data: data);

  /// Assign a lead to someone.
  static Future<Map<String, dynamic>> assign(Object a0, {Object? data}) =>
      Api.post(SalesRoutes.leadsByLeadAssign(a0), data: data);

  /// Campaigns a lead received.
  static Future<Response> campaigns(
    Object a0, {
    Map<String, dynamic>? queryParameters,
  }) => Api.raw.get(
    SalesRoutes.leadsByLeadCampaigns(a0),
    queryParameters: queryParameters,
  );

  /// Set a lead's categories.
  static Future<Map<String, dynamic>> setCategories(
    Object a0, {
    Object? data,
  }) => Api.put(SalesRoutes.leadsByLeadCategories(a0), data: data);

  /// Take an unassigned lead.
  static Future<Map<String, dynamic>> claim(Object a0, {Object? data}) =>
      Api.post(SalesRoutes.leadsByLeadClaim(a0), data: data);

  /// A lead's timeline.
  static Future<Map<String, dynamic>> events(
    Object a0, {
    Map<String, dynamic>? query,
  }) => Api.one(SalesRoutes.leadsByLeadEvents(a0), query: query);

  /// Add a note.
  static Future<Map<String, dynamic>> addNote(Object a0, {Object? data}) =>
      Api.post(SalesRoutes.leadsByLeadNotes(a0), data: data);

  /// Set or clear the referrer contact.
  static Future<Map<String, dynamic>> setReferrer(Object a0, {Object? data}) =>
      Api.put(SalesRoutes.leadsByLeadReferrer(a0), data: data);

  /// Star / un-star a lead.
  static Future<Map<String, dynamic>> setStar(Object a0, {Object? data}) =>
      Api.put(SalesRoutes.leadsByLeadStar(a0), data: data);

  /// The lead's WhatsApp chat.
  static Future<Response> waChat(
    Object a0, {
    Map<String, dynamic>? queryParameters,
  }) => Api.raw.get(
    SalesRoutes.leadsByLeadWaChat(a0),
    queryParameters: queryParameters,
  );

  /// Send a WhatsApp message to the lead.
  static Future<Map<String, dynamic>> sendWaChat(Object a0, {Object? data}) =>
      Api.post(SalesRoutes.leadsByLeadWaChatSend(a0), data: data);

  /// Send a photo / video / document, or (voice: true) a voice note, to the lead's WhatsApp chat. [replyTo] is the WhatsApp id of the message answered.
  static Future<Response> sendWaChatMedia(Object a0, {required String path, required String filename, required String chatId, required int sessionId, bool voice = false, String? replyTo, String? caption}) async =>
      Api.raw.post(
        SalesRoutes.leadsByLeadWaChatSendMedia(a0),
        data: FormData.fromMap({
          'file': await MultipartFile.fromFile(path, filename: filename),
          'chat_id': chatId,
          'session_id': sessionId,
          if (voice) 'voice': 1,
          if (replyTo != null && replyTo.isNotEmpty) 'reply_to': replyTo,
          if (caption != null && caption.isNotEmpty) 'caption': caption,
        }),
      );

  /// React to a message in the lead's WhatsApp chat; an empty emoji removes the reaction.
  static Future<Map<String, dynamic>> reactWaChat(Object a0, {Object? data}) =>
      Api.post(SalesRoutes.leadsByLeadWaChatReact(a0), data: data);

  /// The real file of one WhatsApp Chat message (bytes + its type) — for the old / large ones the thread list leaves out.
  static Future<Response> waChatMedia(Object a0, {required Map<String, dynamic> queryParameters}) =>
      Api.raw.get(SalesRoutes.leadsByLeadWaChatMedia(a0), queryParameters: queryParameters, options: Options(responseType: ResponseType.bytes));

  /// Catalog listings (lead form).
  static Future<List<Map<String, dynamic>>> listings({
    Map<String, dynamic>? query,
  }) => Api.list(SalesRoutes.listings, query: query);
}

/// Lead categories against `/api/v1/app/lead-categories*`.
class LeadCategoriesApi {
  LeadCategoriesApi._();

  /// Lead categories.
  static Future<Map<String, dynamic>> list({Map<String, dynamic>? query}) =>
      Api.one(SalesRoutes.leadCategories, query: query);

  /// Add a category.
  static Future<Map<String, dynamic>> create({Object? data}) =>
      Api.post(SalesRoutes.leadCategories, data: data);

  /// Edit a category.
  static Future<Map<String, dynamic>> update(Object a0, {Object? data}) =>
      Api.put(SalesRoutes.leadCategoriesByCategory(a0), data: data);

  /// Delete a category.
  static Future<void> remove(Object a0) =>
      Api.delete(SalesRoutes.leadCategoriesByCategory(a0));
}
