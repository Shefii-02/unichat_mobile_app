import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:unichat_mobile_app/core/api/sales_api.dart';
import 'package:unichat_mobile_app/features/modules/_shared.dart';
import 'package:unichat_mobile_app/features/workspace_home/ws_style.dart';

const _indigo = Color(0xFF231F5C);
const _grey = Color(0xFF5B5A6B);
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "My leads": the signed-in person's own leads by filter, plus their installments and tasks (GET /sales/my_leads?filter=…).
/// Opened from the Home stat cards (`/my-leads?filter=new`); the chips switch the filter without leaving the page.
class MyLeadsPage extends StatefulWidget {
  const MyLeadsPage({super.key, this.filter});
  final String? filter;

  @override
  State<MyLeadsPage> createState() => _MyLeadsPageState();
}

class _MyLeadsPageState extends State<MyLeadsPage> {
  static const _pageSize = 20;
  late String _filter;
  final _items = <Map<String, dynamic>>[];
  bool _loading = false, _more = false;
  String? _error, _kind;
  int? _total;
  int _gen =
      0; // a slow answer for a filter the user already left must not overwrite the current list

  @override
  void initState() {
    super.initState();
    final known = [
      ...MyLeadsFilters.leads,
      ...MyLeadsFilters.installments,
      ...MyLeadsFilters.tasks,
    ].map((e) => e.$1);
    _filter = known.contains(widget.filter) ? widget.filter! : 'all';
    _load();
  }

  Future<void> _load({bool more = false}) async {
    final gen = more ? _gen : ++_gen;
    setState(() {
      _loading = true;
      _error = null;
      if (!more) {
        _items.clear();
        _total = null;
      }
    });
    try {
      final page = await SalesMeApi.myLeads(
        _filter,
        offset: more ? _items.length : 0,
        limit: _pageSize,
      );
      if (!mounted || gen != _gen) return;
      setState(() {
        _items.addAll(page.items);
        _more = page.hasMore;
        _total = page.total ?? _total;
        _kind = page.kind;
      });
    } catch (e) {
      if (mounted && gen == _gen) setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted && gen == _gen) setState(() => _loading = false);
    }
  }

  void _pick(String f) {
    if (f == _filter) return;
    _filter = f;
    _load();
  }

  Widget _chips(String label, List<(String, String)> filters) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        SizedBox(
          width: 82,
          child: Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _grey,
              ),
            ),
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 12),
              children: [
                for (final f in filters)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(
                        f.$2,
                        style: TextStyle(
                          fontSize: 12,
                          color: _filter == f.$1 ? Colors.white : _indigo,
                        ),
                      ),
                      selected: _filter == f.$1,
                      selectedColor: _indigo,
                      backgroundColor: Colors.white,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => _pick(f.$1),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  /// 18 Dec · 14:30 (the server sends "2026-12-18 14:30:00" or just a date).
  String _when(Object? v) {
    final d = DateTime.tryParse('$v'.replaceFirst(' ', 'T'));
    if (d == null) return '';
    final time =
        '$v'.length > 10
            ? ' · ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}'
            : '';
    return '${d.day} ${_months[d.month - 1]}$time';
  }

  Widget _row(Map<String, dynamic> it) {
    final lid = n(it['lead_id'])?.toInt();
    final overdue = it['overdue'] == true;
    final sub = [
      '${it['subtitle'] ?? ''}',
      if ('${it['phone'] ?? ''}'.isNotEmpty && _kind == 'lead')
        '${it['phone']}',
    ].where((e) => e.isNotEmpty).join(' · ');
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border(
          left: BorderSide(
            color: overdue ? const Color(0xFFC0392B) : _indigo,
            width: 4,
          ),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: lid == null ? null : () => context.push('/lead-detail/$lid'),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              WsAvatar('${it['name'] ?? it['title'] ?? ''}'),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${it['title'] ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (sub.isNotEmpty)
                      Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: _grey),
                      ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _when(it['at']),
                    style: TextStyle(
                      fontSize: 11,
                      color: overdue ? const Color(0xFFC0392B) : _grey,
                    ),
                  ),
                  if (overdue)
                    const Text(
                      'Overdue',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFC0392B),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final noun = switch (_kind) {
      'installment' => 'installments',
      'task' => 'tasks',
      _ => 'leads',
    };
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F8),
      appBar: AppBar(
        backgroundColor: _indigo,
        foregroundColor: Colors.white,
        title: const Text('My leads'),
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body: Column(
        children: [
          Container(
            color: const Color(0xFFF4F5F8),
            padding: const EdgeInsets.only(bottom: 6),
            child: Column(
              children: [
                _chips('Leads', MyLeadsFilters.leads),
                _chips('Installments', MyLeadsFilters.installments),
                _chips('Tasks', MyLeadsFilters.tasks),
              ],
            ),
          ),
          Expanded(
            child:
                _error != null && _items.isEmpty
                    ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!),
                          TextButton(
                            onPressed: _load,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                    : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        children: [
                          if (_total != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                '$_total $noun',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: _grey,
                                ),
                              ),
                            ),
                          if (_loading && _items.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(40),
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          if (!_loading && _items.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(40),
                              child: Center(child: Text('Nothing here.')),
                            ),
                          for (final it in _items) _row(it),
                          if (_more)
                            Center(
                              child: TextButton(
                                onPressed:
                                    _loading ? null : () => _load(more: true),
                                child: Text(
                                  _loading ? 'Loading…' : 'Load more',
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
          ),
        ],
      ),
    );
  }
}
