import 'package:dio/dio.dart';
import '../network/api.dart';
import '../network/dio_client.dart';
import 'routes/sales_routes.dart';

/// Every API call of the Sales Home, in one file (`/api/v1/app/sales/*`; the base URL already ends in `/app`):
///   [SalesHomeApi]  the stat cards
///   [SalesMeApi]    "for me": hot leads · tasks · follow-ups · installments — the signed-in person's OWN items, `offset` + `limit` (server cap 30)
///   [SalesTeamApi]  "for team": the control panel and one drill-down list per kind — team heads only (403 for anyone else), `limit` cap 50
/// The older combined `/sales/feed?tab=` and `/home/sales/team/list?kind=` are still served for apps already installed; this app uses the split routes below.

// ── paths ──────────────────────────────────────────────────────────────────
class SalesMeRoutes {
  SalesMeRoutes._();

  static const hotLeads = '/sales/me/hot-leads'; // GET
  static const tasks = '/sales/me/tasks'; // GET scope=overdue|today|done
  static const followUps = '/sales/me/follow-ups'; // GET
  static const installments = '/sales/me/installments'; // GET
  static const myLeads = '/sales/my_leads'; // GET filter=… (the My leads page)
}

class SalesTeamRoutes {
  SalesTeamRoutes._();

  static const panel = '/sales/team'; // GET — control panel

  /// The drill-down lists behind each Team card.
  static const kinds = [
    'leads',
    'unassigned',
    'pending',
    'overdue',
    'followups',
    'activity',
    'converted',
    'lost',
    'new',
  ];

  /// GET — [kind] is one of [kinds].
  static String list(String kind) => '/sales/team/$kind';
}

/// The filters of the My leads page, grouped as the page shows them: (filter key, label).
class MyLeadsFilters {
  MyLeadsFilters._();

  static const leads = [
    ('all', 'All'),
    ('new', 'New'),
    ('contacted', 'Contacted'),
    ('follow_ups', 'Follow-ups'),
    ('missed', 'Missed'),
    ('called', 'Called'),
    ('won', 'Converted'),
    ('lost', 'Lost'),
    ('transferred', 'Transferred'),
    ('starred', 'Starred'),
    ('assigned_today', 'Assigned today'),
  ];
  static const installments = [
    ('installments_missed', 'Missed'),
    ('installments_upcoming', 'Upcoming'),
  ];
  static const tasks = [
    ('tasks_missed', 'Missed'),
    ('tasks_pending', 'Pending'),
    ('tasks_upcoming', 'Upcoming'),
  ];

  /// The Home stat card (by its `key`) → the filter it opens.
  static const byCard = {
    'my_leads': 'all',
    'new_leads': 'new',
    'followups': 'follow_ups',
    'missed': 'missed',
    'called': 'called',
    'closed': 'won',
    'lost': 'lost',
    'transferred': 'transferred',
  };
}

// ── response ───────────────────────────────────────────────────────────────
/// One page of a Sales Home list: the rows, whether a next page exists, and (Tasks only) the Overdue / Today / Done totals.
class SalesPage {
  const SalesPage({
    required this.items,
    required this.hasMore,
    this.counts,
    this.total,
    this.kind,
  });

  final List<Map<String, dynamic>> items;
  final bool hasMore;
  final Map<String, int>? counts;

  /// My leads page only: how many rows the filter has in all (null when not known yet), and what the rows are: lead | installment | task.
  final int? total;
  final String? kind;

  factory SalesPage.fromJson(Object? body) {
    final m = body is Map ? body : const {};
    final c = m['counts'];
    return SalesPage(
      items:
          (m['items'] as List? ?? const [])
              .whereType<Map>()
              .map((e) => e.cast<String, dynamic>())
              .toList(),
      hasMore: m['has_more'] == true,
      total: m['total'] is num ? (m['total'] as num).toInt() : null,
      kind: m['kind'] as String?,
      counts:
          c is Map
              ? c.map(
                (k, v) => MapEntry(
                  '$k',
                  (v is num ? v : num.tryParse('$v') ?? 0).toInt(),
                ),
              )
              : null,
    );
  }
}

// ── stat cards ─────────────────────────────────────────────────────────────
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
}

// ── for me ─────────────────────────────────────────────────────────────────
class SalesMeApi {
  SalesMeApi._();
  static Dio get _dio => DioClient.laravelDio;

  static Future<SalesPage> _page(
    String path,
    int offset,
    int limit, [
    Map<String, dynamic>? more,
  ]) async {
    final res = await _dio.get(
      path,
      queryParameters: {'offset': offset, 'limit': limit, ...?more},
    );
    return SalesPage.fromJson(res.data);
  }

  /// Open leads assigned to me, hottest priority first.
  static Future<SalesPage> hotLeads({int offset = 0, int limit = 10}) =>
      _page(SalesMeRoutes.hotLeads, offset, limit);

  /// My calls, meetings and to-dos. [scope]: overdue | today | done (none = overdue and today together). `counts` always comes back.
  static Future<SalesPage> tasks({
    int offset = 0,
    int limit = 10,
    String? scope,
  }) => _page(SalesMeRoutes.tasks, offset, limit, {
    if (scope != null) 'scope': scope,
  });

  /// My follow-ups due by the end of today.
  static Future<SalesPage> followUps({int offset = 0, int limit = 10}) =>
      _page(SalesMeRoutes.followUps, offset, limit);

  /// Installments I need to chase today or that are late.
  static Future<SalesPage> installments({int offset = 0, int limit = 10}) =>
      _page(SalesMeRoutes.installments, offset, limit);

  /// The My leads page. [filter]: all · new · contacted · follow_ups · missed · called · won · lost · transferred ·
  /// installments_missed · installments_upcoming · tasks_missed · tasks_pending · tasks_upcoming (see [MyLeadsFilters]).
  static Future<SalesPage> myLeads(
    String filter, {
    int offset = 0,
    int limit = 10,
  }) => _page(SalesMeRoutes.myLeads, offset, limit, {'filter': filter});

  /// The list for a Home tab key: new | hot | tasks | followups | installments.
  static Future<SalesPage> forTab(
    String tab, {
    int offset = 0,
    int limit = 10,
    String? scope,
  }) => switch (tab) {
    'new' || 'missed' || 'starred' || 'assigned_today' => myLeads(tab, offset: offset, limit: limit),
    'hot' => hotLeads(offset: offset, limit: limit),
    'tasks' => tasks(offset: offset, limit: limit, scope: scope),
    'followups' => followUps(offset: offset, limit: limit),
    'installments' => installments(offset: offset, limit: limit),
    _ => throw ArgumentError('Unknown Sales Home list: $tab'),
  };
}

// ── for team ───────────────────────────────────────────────────────────────
class SalesTeamApi {
  SalesTeamApi._();

  /// The control panel: problems, lead pool, today, overall figures and one row per person.
  static Future<Map<String, dynamic>> panel() => Api.one(SalesTeamRoutes.panel);

  /// One drill-down list behind a Team card. [kind] is one of [SalesTeamRoutes.kinds].
  static Future<SalesPage> list(
    String kind, {
    int offset = 0,
    int limit = 20,
  }) async {
    final res = await Api.raw.get(
      SalesTeamRoutes.list(kind),
      queryParameters: {'offset': offset, 'limit': limit},
    );
    return SalesPage.fromJson(res.data);
  }
}
