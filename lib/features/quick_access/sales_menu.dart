import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unichat_mobile_app/core/nav/app_modules.dart';
import 'package:unichat_mobile_app/core/router/shell_routes.dart';
import 'package:unichat_mobile_app/features/leads/presentation/pages/leads_page.dart' show showNewLeadSheet;

/// The Sales menu, defined once and shown in the quick-access sheet and at the top of "All features" (Explore) for the Sales workspace:
/// Sales · My performance · Attendance & leave · Me. An item is either a screen (`route`) or a small action (`act`).
enum SalesAct { addLead }

class SalesMenuItem {
  const SalesMenuItem(this.icon, this.label, this.color, {this.route, this.act});
  final IconData icon;
  final String label;
  final Color color;
  final String? route;
  final SalesAct? act;
}

class SalesMenuGroup {
  const SalesMenuGroup(this.title, this.items);
  final String title;
  final List<SalesMenuItem> items;
}

const _indigo = Color(0xFF4F46E5);
const _blue = Color(0xFF2563EB);
const _green = Color(0xFF15803D);
const _orange = Color(0xFFEA580C);
const _pink = Color(0xFFBE185D);
const _teal = Color(0xFF0F766E);
const _amber = Color(0xFFB45309);
const _slate = Color(0xFF334155);
const _red = Color(0xFFDC2626);

const salesMenu = <SalesMenuGroup>[
  SalesMenuGroup('Sales', [
    SalesMenuItem(Icons.person_add_alt_1_rounded, 'Add lead', _indigo, act: SalesAct.addLead),
    SalesMenuItem(Icons.people_alt_outlined, 'My leads', _blue, route: '/leads'),
    SalesMenuItem(Icons.contacts_outlined, 'Contacts', _teal, route: '/contacts'),
    SalesMenuItem(Icons.timer_outlined, 'Follow-ups', _red, route: '/leads?stage=follow_up'),   // the Leads screen's Follow-up tab
    SalesMenuItem(Icons.alarm_off_rounded, 'Missed leads', _red, route: '/leads?card=fu_missed_pending'),
    SalesMenuItem(Icons.layers_outlined, 'Deals', _orange, route: '/deals'),
    SalesMenuItem(Icons.event_outlined, 'Calendar', _pink, route: '/calendar'),
    SalesMenuItem(Icons.checklist_rounded, 'Tasks', _orange, route: '/crm-tasks'),
    SalesMenuItem(Icons.inbox_outlined, 'Inbox', _green, route: '/wa-cloud/inbox'),
    SalesMenuItem(Icons.today_rounded, 'My day', _amber, route: '/my-day'),
  ]),
  SalesMenuGroup('My performance', [
    SalesMenuItem(Icons.flag_outlined, 'My target', _teal, route: '/target'),
    SalesMenuItem(Icons.trending_up_rounded, 'Sales activity', _indigo, route: '/sales-activity'),
    SalesMenuItem(Icons.payments_outlined, 'My earnings', _green, route: '/my-earnings'),
    SalesMenuItem(Icons.summarize_outlined, 'Day report', _slate, route: '/day-report'),
    SalesMenuItem(Icons.place_outlined, 'Field visits', _blue, route: '/field-visits'),
  ]),
  SalesMenuGroup('Attendance & leave', [
    SalesMenuItem(Icons.fingerprint_rounded, 'My attendance', _teal, route: '/attendance'),
    SalesMenuItem(Icons.beach_access_outlined, 'Leaves', _amber, route: '/my-leave'),
  ]),
  SalesMenuGroup('Me', [
    SalesMenuItem(Icons.receipt_long_outlined, 'Payslips', _green, route: '/payroll'),
    SalesMenuItem(Icons.sticky_note_2_outlined, 'Sticky notes', _amber, route: '/sticky-notes'),
    SalesMenuItem(Icons.check_circle_outline_rounded, 'To-do list', _blue, route: '/todo'),
    SalesMenuItem(Icons.notifications_none_rounded, 'Notifications', _pink, route: '/notifications'),
    SalesMenuItem(Icons.history_rounded, 'Activities', _slate, route: '/lead-logs'),
  ]),
];

/// Leaves out a screen the person's role or plan cannot open (an action is always shown).
bool _allowed(SalesMenuItem i) => i.route == null || AppModules.byRoute(i.route!.split('?').first)?.visible != false;

/// Runs one item. The sheet / page that showed it should already be closed, so [context] is the screen underneath.
Future<void> openSalesMenuItem(BuildContext context, WidgetRef ref, SalesMenuItem i) async {
  switch (i.act) {
    case SalesAct.addLead:
      await showNewLeadSheet(context);
    case null:
      context.goToRoute(i.route!);
  }
}

/// The groups as titled grids of round icons. [onOpen] runs first on a tap (the sheet closes itself there).
class SalesMenuSections extends ConsumerWidget {
  const SalesMenuSections({super.key, required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final g in salesMenu)
        if (g.items.any(_allowed)) ...[
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 10),
            child: Text(g.title.toUpperCase(), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 0.4, color: theme.colorScheme.onSurface.withValues(alpha: 0.55))),
          ),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 14,
            crossAxisSpacing: 8,
            childAspectRatio: 0.82,
            children: [
              for (final i in g.items.where(_allowed))
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    onOpen();
                    openSalesMenuItem(context, ref, i);
                  },
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: i.color.withValues(alpha: 0.14)),
                      child: Icon(i.icon, color: i.color, size: 25),
                    ),
                    const SizedBox(height: 7),
                    Text(i.label, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, height: 1.15)),
                  ]),
                ),
            ],
          ),
          const SizedBox(height: 14),
        ],
    ]);
  }
}
