import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unichat_mobile_app/core/storage/local_storage.dart';

/// Per-device choices for the Sales home (Profile → Display → Sales team).
const kSalesTabsKey = 'sales_home_tabs';
const kSalesStatStyleKey = 'sales_home_stat_style';

/// Every tab the Sales home can show: (key, label). `todo` and `notes` open their own page instead of a list.
const salesTabCatalog = [
  ('new', 'New leads'),
  ('hot', 'Hot leads'),
  ('followups', "Today's follow-ups"),
  ('missed', 'Missed follow-ups'),
  ('installments', 'Installments'),
  ('tasks', 'Tasks'),
  ('starred', 'Star leads'),
  ('assigned_today', 'Assigned today'),
  ('todo', 'To-do list'),
  ('notes', 'Sticky notes'),
];
const salesTabDefaults = ['new', 'hot', 'tasks', 'followups', 'installments'];

String salesTabLabel(String key) => salesTabCatalog.firstWhere((t) => t.$1 == key, orElse: () => (key, key)).$2;

/// The tabs that are switched on, in the order they show.
class SalesTabsNotifier extends Notifier<List<String>> {
  @override
  List<String> build() {
    final raw = LocalStorage.getString(kSalesTabsKey);
    if (raw == null) return salesTabDefaults;
    final known = salesTabCatalog.map((t) => t.$1).toSet();
    final out = raw.split(',').where(known.contains).toList();
    return out.isEmpty ? salesTabDefaults : out;
  }

  void set(List<String> keys) {
    state = keys.isEmpty ? salesTabDefaults : keys;
    LocalStorage.setString(kSalesTabsKey, state.join(','));
  }
}

final salesTabsProvider = NotifierProvider<SalesTabsNotifier, List<String>>(SalesTabsNotifier.new);

/// How the stat cards show their figure: `title` = one number with the title (default), `detail` = number / number with the description underneath.
class SalesStatStyleNotifier extends Notifier<String> {
  @override
  String build() => LocalStorage.getString(kSalesStatStyleKey) == 'detail' ? 'detail' : 'title';

  void set(String v) {
    state = v;
    LocalStorage.setString(kSalesStatStyleKey, v);
  }
}

final salesStatStyleProvider = NotifierProvider<SalesStatStyleNotifier, String>(SalesStatStyleNotifier.new);
