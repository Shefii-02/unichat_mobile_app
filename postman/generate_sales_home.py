#!/usr/bin/env python3
"""Generate the Postman v2.1 collection for the Flutter SALES HOME: "for me" lists and "for team" lists, every filter and pagination case.

Source of truth: SalesFeedService (me lists), SalesDashboardController, WorkspaceHomeController, SalesTeamHomeController (team lists).
Usage: python3 generate_sales_home.py   → writes Flowexa-Sales-Home.postman_collection.json next to this file.
Uses the same {{baseUrl}} (…/api/v1) and {{token}} as Flowexa-Mobile-API; the mobile routes live under {{baseUrl}}/app.
"""
import json, os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "Flowexa-Sales-Home.postman_collection.json")
B = "{{baseUrl}}/app"

def req(name, path, query=None, desc="", example=None, status=200, tests=None, method="GET"):
    q = [{"key": k, "value": str(v)} for k, v in (query or {}).items()]
    url = {"raw": f"{B}{path}" + ("?" + "&".join(f"{k}={v}" for k, v in (query or {}).items()) if query else ""),
           "host": ["{{baseUrl}}"], "path": ["app"] + [p for p in path.strip("/").split("/")], "query": q}
    item = {"name": name, "request": {"method": method, "header": [{"key": "Accept", "value": "application/json"}], "url": url, "description": desc}}
    lines = [f"pm.test('status is {status}', () => pm.response.to.have.status({status}));"] + (tests or [])
    item["event"] = [{"listen": "test", "script": {"type": "text/javascript", "exec": lines}}]
    if example is not None:
        item["response"] = [{"name": f"Example {status}", "originalRequest": item["request"], "status": "OK" if status == 200 else "Error", "code": status,
                             "_postman_previewlanguage": "json", "header": [{"key": "Content-Type", "value": "application/json"}], "body": json.dumps(example, indent=2)}]
    return item

def folder(name, items, desc=""): return {"name": name, "description": desc, "item": items}

# ── shared example fragments ───────────────────────────────────────────
LEAD = {"id": 101, "lead_id": 101, "name": "Priya Nair", "phone": "919876543210", "title": "Priya Nair", "subtitle": "new", "at": "2026-12-18 09:12:00", "badge": None, "overdue": False,
        "stage": "new", "priority": "high", "source": "wa_chat", "origin": "Website enquiry", "email": "priya@example.com"}
TASK = {"id": 55, "lead_id": 101, "name": "Priya Nair", "phone": "919876543210", "title": "Send brochure", "subtitle": "Priya Nair · call", "at": "2026-12-18 11:00:00", "badge": None,
        "overdue": False, "type": "call", "description": None, "task_priority": "medium", "priority": "high", "source": "wa_chat", "origin": "Website enquiry", "stage": "new", "email": None}
FOLLOW = {**TASK, "id": 56, "title": "Follow up on quote", "subtitle": "Priya Nair · followup", "type": "followup", "overdue": True, "at": "2026-12-16 10:00:00"}
INST = {"id": 9, "lead_id": 101, "name": "Priya Nair", "phone": "919876543210", "title": "Priya Nair", "subtitle": "Installment #2 · ₹15,000", "at": "2026-12-17", "badge": None,
        "overdue": True, "amount": 15000.0, "seq": 2, "inst": {"…": "decorated installment (paid, balance, status…)"}, "is_hr": False, "assigned_name": "Arun", "last_followup_at": None}
def page(tab, items, more, counts=None): return {"tab": tab, "items": items, "has_more": more, "counts": counts}

PAGING = ("**Pagination:** `offset` (default 0) + `limit` (default 10, **max 30** — anything bigger is clamped, below 1 becomes 1). "
          "The server fetches one extra row to set `has_more`; the next page is `offset + items.length`. Stop when `has_more` is false.")
NEXT = ["const b = pm.response.json();",
        "pm.test('has items array + has_more', () => { pm.expect(b.items).to.be.an('array'); pm.expect(b.has_more).to.be.a('boolean'); });",
        "pm.test('never more than the limit', () => pm.expect(b.items.length).to.be.at.most(parseInt(pm.request.url.query.get('limit') || 10)));",
        "const off = parseInt(pm.request.url.query.get('offset') || 0); pm.collectionVariables.set('nextOffset', off + b.items.length);"]

ME_PATH = {"hot": "/sales/me/hot-leads", "tasks": "/sales/me/tasks", "followups": "/sales/me/follow-ups", "installments": "/sales/me/installments"}

def feed_folder(title, key, tab, sample, extra_filters=None, note=""):
    P = ME_PATH[tab]
    items = [
        req("Page 1 (default limit 10)", P, {"offset": 0, "limit": 10}, f"{note}\n\n{PAGING}", page(tab, [sample], True), tests=NEXT),
        req("Page 2 (offset from previous page)", P, {"offset": "{{nextOffset}}", "limit": 10}, "Run Page 1 first: its test stores `{{nextOffset}}`.", page(tab, [], False), tests=NEXT),
        req("Small page (limit 5)", P, {"offset": 0, "limit": 5}, "", page(tab, [sample], True), tests=NEXT),
        req("Max page (limit 30)", P, {"offset": 0, "limit": 30}, "30 is the cap.", page(tab, [sample], False), tests=NEXT),
        req("Limit too big (limit 500 → clamped to 30)", P, {"offset": 0, "limit": 500}, "Server clamps to 30.", page(tab, [sample], False),
            tests=["pm.test('clamped to 30', () => pm.expect(pm.response.json().items.length).to.be.at.most(30));"]),
        req("Past the end (offset 100000)", P, {"offset": 100000, "limit": 10}, "Empty page, `has_more` false.", page(tab, [], False),
            tests=["pm.test('empty and no more', () => { const b = pm.response.json(); pm.expect(b.items.length).to.eql(0); pm.expect(b.has_more).to.eql(false); });"]),
    ]
    items += (extra_filters or [])
    return folder(title, items, f"`{key}` — the signed-in person's OWN items only (assigned to them). Route: `GET /app{P}`.")

def task_scope(tab, scope, label, sample, counts):
    return req(f"Scope: {label}", ME_PATH[tab], {"scope": scope, "offset": 0, "limit": 10},
               {"overdue": "Open tasks due before today.", "today": "Open tasks due today.", "upcoming": "Open tasks scheduled after today.", "done": "Tasks completed today (newest first)."}[scope]
               + " `counts` carries all three totals so the app can hide an empty group.", page(tab, [sample], False, counts), tests=NEXT)

COUNTS = {"overdue": 3, "today": 5, "upcoming": 4, "done": 2}


# ── 0. MY LEADS PAGE ────────────────────────────────────────────────────
def my(filter_, desc, kind="lead", item=None, total=12, extra=None):
    q = {"filter": filter_, "offset": 0, "limit": 10, **(extra or {})}
    return req(f"filter = {filter_}", "/sales/my_leads", q, desc + "\n\n" + MYPAGING,
               {"filter": filter_.lower().replace(" ", "_").replace("-", "_"), "kind": kind, "items": [item or LEAD], "has_more": total > 10, "total": total}, tests=MYTEST)

MYPAGING = ("**Pagination:** `offset` (default 0) + `limit` (default 10, **max 30**). `has_more` says if there is a next page; `total` is how many rows the filter has in all "
            "(null for installments until the last page). Filter names are not case sensitive and spaces / dashes count as `_` (`Follow-ups`, `Lost Leads`).")
MYTEST = ["const b = pm.response.json();",
          "pm.test('has filter, kind, items, has_more, total', () => { ['filter','kind','items','has_more','total'].forEach(k => pm.expect(b).to.have.property(k)); });",
          "pm.test('never more than the limit', () => pm.expect(b.items.length).to.be.at.most(parseInt(pm.request.url.query.get('limit') || 10)));",
          "pm.collectionVariables.set('nextOffset', parseInt(pm.request.url.query.get('offset') || 0) + b.items.length);"]
mylist = folder("0 · My leads page (GET /app/sales/my_leads?filter=)", [
    folder("Leads (my own, same filters as the Home cards)", [
        my("all", "Every lead assigned to me, newest activity first. Also what you get with no `filter`.", total=42),
        my("new", "Stage New (the New leads card).", total=9),
        my("contacted", "Stage Contacted.", total=14),
        my("follow_ups", "I have an OPEN follow-up due today (the Follow-ups card, `today_pending`).", total=5),
        my("missed", "A follow-up that was missed and is still pending (the Missed card, `missed_pending`).", total=3),
        my("called", "I logged a call or note on it today (the Called card).", total=6),
        my("won", "Stage Enrolled / won. `closed` is the same.", total=7),
        my("closed", "Alias of `won`.", total=7),
        my("lost", "Stage Lost. `lost leads` / `lost_leads` are the same.", total=4),
        my("Lost Leads", "Alias of `lost` (case and spaces do not matter).", total=4),
        my("transferred", "Leads that reached me from someone else.", total=2),
    ]),
    folder("Installments (missed includes the due day)", [
        my("installments_missed", "Pending / partial installments due **today or earlier** (the due day counts as missed). Rows add `amount`, `seq`, `inst`.", "installment", INST, 3),
        my("installments_upcoming", "Pending / partial installments due **after today**.", "installment", {**INST, "overdue": False, "at": "2026-12-28"}, 4),
    ]),
    folder("Tasks (missed / pending / upcoming)", [
        my("tasks_missed", "Open tasks due before today.", "task", {**TASK, "overdue": True, "at": "2026-12-15 10:00:00"}, 3),
        my("tasks_pending", "Open tasks due today.", "task", TASK, 5),
        my("tasks_upcoming", "Open tasks scheduled after today.", "task", {**TASK, "at": "2026-12-22 10:00:00"}, 4),
        my("tasks", "Missed and today together.", "task", TASK, 8),
    ]),
    folder("Pagination + errors", [
        req("Page 2", "/sales/my_leads", {"filter": "all", "offset": "{{nextOffset}}", "limit": 10}, "Run a page-1 request first.", {"filter": "all", "kind": "lead", "items": [], "has_more": False, "total": 12}, tests=MYTEST),
        req("Limit too big (500 → 30)", "/sales/my_leads", {"filter": "all", "limit": 500}, "", {"filter": "all", "kind": "lead", "items": [LEAD], "has_more": False, "total": 12}),
        req("Unknown filter → 422", "/sales/my_leads", {"filter": "banana"}, "", {"message": "Unknown filter."}, 422),
    ]),
], "The My leads page behind the Home cards. One endpoint, one `filter`; the rows are leads, installments or tasks depending on the filter (`kind`).")

# ── 1. FOR ME ───────────────────────────────────────────────────────────
me = folder("1 · For me (the signed-in salesperson)", [
    folder("sales_for_me · Home + stat cards", [
        req("GET home (everything the Home shows)", "/home/sales", None, "One call per workspace: cards, today, follow-ups, totals. Empty sections come back empty, never as an error. 403 without a sales permission / team access.",
            {"cards": [{"key": "my_leads", "title": "My leads", "value": 42}], "today": {"…": "…"}, "followups": {"…": "…"}, "totals": {"…": "…"}}),
        req("GET stat cards", "/sales/dashboard", None, "The Sales Home stat cards, in display order. Each: `{key,title,tint,wide,display,primary{label,value},secondary{label,value},caption,redirect{route,query}}`.",
            {"data": {"cards": [{"key": "leads", "title": "Leads", "tint": "purple", "wide": False, "display": "number", "primary": {"label": "Mine", "value": 42},
                                 "secondary": {"label": "New today", "value": 3}, "caption": None, "redirect": {"route": "/leads", "query": {"assigned": "me"}}}]}}),
        req("GET me aggregate (attendance, target, rank, pipeline)", "/hr/dashboard/me", None,
            "`?scope=all` makes pipeline / follow-ups / tasks company-wide (needs staff.view or owner); default is the caller's own.",
            {"scope": "my", "greeting": {"part": "Good morning", "name": "Priya", "initials": "P"}, "attendance": {"status": "clocked_in"}, "sales_target": {"target": 500000, "achieved": 120000, "days_left": 14},
             "streak": {"days": 4}, "rank": {"position": 3}, "leads": {"new_today": 3}, "pipeline": {}, "follow_ups": {}, "tasks": {}, "next_up": None}),
        req("GET me aggregate · company-wide (scope=all)", "/hr/dashboard/me", {"scope": "all"}, "Only honoured for staff.view / owner; otherwise silently stays `my`.", {"scope": "all"}),
        req("GET sales staff dashboard (target/leaderboard)", "/hr/dashboard/sales-me", None, "The sales staff dashboard: this month's sales, target and leaderboard.", {"…": "…"}),
        req("GET chat channels (home chips)", "/chat-channels/mine", None, "Channels the person can see, with unread totals per source.", {"channels": [{"key": "wa_cloud", "label": "WA Cloud", "total": 4, "sources": [{"id": 1, "label": "+91…", "count": 4}]}]}),
    ]),
    feed_folder("hot_leads_for_me", "hot_leads_for_me", "hot", LEAD,
                [req("Filters", "/sales/me/hot-leads", None, "No filters of its own: open leads (not enrolled / lost) assigned to you, ordered urgent → high → medium → low, then most recently updated.", page("hot", [LEAD], False))],
                "Open leads assigned to me, hottest priority first."),
    feed_folder("tasks_for_me", "tasks_for_me", "tasks", TASK, [
        task_scope("tasks", "overdue", "overdue", {**TASK, "overdue": True, "at": "2026-12-15 10:00:00"}, COUNTS),
        task_scope("tasks", "today", "today", TASK, COUNTS),
        task_scope("tasks", "upcoming", "upcoming (scheduled after today)", {**TASK, "at": "2026-12-22 10:00:00"}, COUNTS),
        task_scope("tasks", "done", "done (completed today)", {**TASK, "done": True}, COUNTS),
        req("Scope omitted (open, due today or late)", "/sales/me/tasks", None, "Without `scope`: all open tasks due by end of today (overdue + today together).", page("tasks", [TASK], False, COUNTS)),
        req("Scope invalid (ignored)", "/sales/me/tasks", {"scope": "banana"}, "An unknown scope is ignored (treated as omitted), not an error.", page("tasks", [TASK], False, COUNTS)),
    ], "My non-follow-up tasks (calls, meetings, to-dos). `counts` only comes back for this tab."),
    feed_folder("follow_ups_for_me", "follow_ups_for_me", "followups", FOLLOW, [
        req("scope is ignored on this tab", "/sales/me/follow-ups", {"scope": "overdue"}, "`scope` is only read for the Tasks tab. Here it changes nothing: you always get open follow-ups due by end of today (late + today together).", page("followups", [FOLLOW], False)),
    ], "My open follow-ups (tasks of type `followup`) due by end of today, oldest first."),
    feed_folder("installments_for_me", "installments_for_me", "installments", INST, [],
                "Installments to chase today or late: pending/partial, follow-up not turned off, plan not cancelled, and either assigned to me or unassigned on a lead that is mine. Oldest due first."),
    folder("Errors", [
        req("Unknown tab on the original combined route → 422", "/sales/feed", {"tab": "banana"}, "Only the legacy `/sales/feed` takes a `tab`; the split routes have one path per list.", {"message": "Unknown list."}, 422),
        req("No token → 401", "/sales/me/hot-leads", None, "Remove the Authorization header (collection auth: set to No Auth on this request) to see it.", {"message": "Unauthenticated."}, 401),
    ]),
], "Everything on the Home for a normal salesperson: only their own leads, tasks, follow-ups and installments.")

# ── 2. FOR TEAM ─────────────────────────────────────────────────────────
KINDS = [
    ("leads", "Every lead in reach, no-owner first, then by owner name.", "Priya Nair · No owner"),
    ("unassigned", "Open leads with no owner (waiting), oldest first. Lost and won leads are NOT here.", "No owner · waiting"),
    ("new", "Open leads nobody has touched (no activity at all), no-owner first.", "Arun · untouched"),
    ("pending", "Assigned leads still at stage `new` with no activity (assigned but not contacted).", "Arun · not contacted"),
    ("overdue", "Team tasks / follow-ups that are late.", "Call back · 2d late"),
    ("followups", "Team follow-ups due.", "Follow up on quote"),
    ("activity", "Today's logged activity by the people you lead.", "Call · interested · Arun"),
    ("converted", "Won (enrolled) leads, newest first.", "Won · Arun"),
    ("lost", "Lost leads, newest first (shows the close reason).", "Price too high · Arun"),
    ("no_owner", "Leads nobody owns, lost ones included (the pool's \"no owner\" number), newest first.", "Lost · No owner"),
    ("absent_leads", "Open leads owned by people who have not clocked in today, ready to hand to someone who is in.", "Arun · absent today"),
]
def team_item(sub): return {"id": 101, "lead_id": 101, "name": "Priya Nair", "phone": "919876543210", "title": "Priya Nair", "subtitle": sub, "at": "2026-12-18 09:12:00", "owner_id": 7, "owner": "Arun", "stage": "new"}
def team_list(kind, desc, sub):
    ex = lambda more, items: {"kind": kind, "items": items, "has_more": more}
    return folder(f"team list · {kind}", [
        req("Page 1 (default limit 20)", f"/sales/team/{kind}", {"offset": 0, "limit": 20}, f"{desc}\n\n**Pagination:** `offset` (default 0) + `limit` (default 20, **max 50**). `has_more` tells if another page exists.\n\nRoute: `GET /app/sales/team/{kind}`.", ex(True, [team_item(sub)]), tests=NEXT),
        req("Page 2", f"/sales/team/{kind}", {"offset": "{{nextOffset}}", "limit": 20}, "Run Page 1 first.", ex(False, []), tests=NEXT),
        req("Max page (limit 50)", f"/sales/team/{kind}", {"offset": 0, "limit": 50}, "", ex(False, [team_item(sub)]), tests=NEXT),
        req("Limit too big (limit 999 → clamped to 50)", f"/sales/team/{kind}", {"offset": 0, "limit": 999}, "", ex(False, [team_item(sub)]),
            tests=["pm.test('clamped to 50', () => pm.expect(pm.response.json().items.length).to.be.at.most(50));"]),
    ])
team = folder("2 · For team (people who lead a team)", [
    folder("sales_for_team · control panel", [
        req("GET team panel", "/sales/team", None,
            "One response for the whole Team Home. Scope: owner / admin = the whole company; other team heads = only the people they lead (+ unowned leads). 403 for people who lead nobody.\n\n"
            "- `header` date, staff counts, monthly target progress\n- `needs_action` the red alerts (absent follow-ups, unassigned, absent staff's leads)\n- `actions` what to fix, biggest first: `{key,label,count,needed,severity,kind,list,action}`; `list` is the drill-down path, `action` is auto_assign / reassign / null\n"
            "- `pool` lead pool: total, assigned, unassigned, **no_owner**, pending, overdue, absent_followups, **absent_staff_leads**\n- `today` follow-ups, activities, missed, called, converted, lost, new\n- `overall` lost, won, conversion\n- `members` one row per person\n"
            "- `inbox` unread per channel (WA Chat, WA Cloud, Instagram, Messenger, Website widget); cached 60 s; a channel that cannot be read comes back `available:false`",
            {"header": {"date": "2026-12-18", "staff": 8, "in": 6, "not_in": 2, "target": {"achieved": 120000, "target": 500000, "progress": 24.0, "per_day_needed": 27000}},
             "needs_action": {"absent_followups": {"count": 4, "people": ["Arun", "Divya"]}, "unassigned": {"count": 8, "oldest_at": "2026-12-10 09:00:00"}, "absent_staff_leads": {"count": 21, "people": ["Arun", "Divya"]}},
             "actions": [{"key": "absent_leads", "label": "Move leads of absent staff", "count": 21, "needed": True, "severity": "high", "kind": "absent_leads", "list": "/sales/team/absent_leads", "action": "reassign"},
                         {"key": "unassigned", "label": "Assign unassigned leads", "count": 8, "needed": True, "severity": "high", "kind": "unassigned", "list": "/sales/team/unassigned", "action": "auto_assign"}],
             "pool": {"total": 81, "assigned": 71, "assigned_people": 6, "unassigned": 8, "pending": 5, "overdue": 3, "absent_followups": 4, "no_owner": 10, "absent_staff_leads": 21},
             "today": {"followups": {"total": 12, "done": 7, "left": 5}, "activities": 30, "missed": 2, "called": 18, "converted": {"count": 1, "value": 20000}, "lost": 2, "new": {"today": 5, "yesterday": 3}},
             "overall": {"lost": 14, "won": {"count": 9, "value": 180000}, "conversion": 11.1},
             "members": [{"id": 7, "name": "Arun", "avatar": None, "status": "not_in", "tag": "not_in", "overdue": 2, "calls": 0, "followups_done": 0, "followups_due": 3, "won": 0, "open_leads": 12}],
             "inbox": {"total_unread": 24, "channels": [
                 {"key": "wa_chat", "label": "WA Chat", "unit": "messages", "available": True, "unread": 5, "chats": 2, "sources": [{"id": 1, "label": "Sales line", "unread": 5, "chats": 2}]},
                 {"key": "wa_cloud", "label": "WA Cloud", "unit": "messages", "available": True, "unread": 9, "chats": 4, "sources": [{"id": 1, "label": "Main number", "unread": 9, "chats": 4}]},
                 {"key": "instagram", "label": "Instagram", "unit": "messages", "available": True, "unread": 3, "chats": 2, "sources": []},
                 {"key": "messenger", "label": "Messenger", "unit": "messages", "available": True, "unread": 6, "chats": 3, "sources": []},
                 {"key": "widget", "label": "Website widget", "unit": "conversations", "available": True, "unread": 1, "chats": 1, "sources": []}]},
             "generated_at": "2026-12-18T10:00:00+00:00"},
            tests=["const b = pm.response.json();",
                   "pm.test('has every block', () => ['header','needs_action','actions','pool','today','overall','members','inbox'].forEach(k => pm.expect(b).to.have.property(k)));",
                   "pm.test('pool has no_owner and absent_staff_leads', () => { pm.expect(b.pool).to.have.property('no_owner'); pm.expect(b.pool).to.have.property('absent_staff_leads'); });",
                   "pm.test('inbox has the five channels', () => pm.expect(b.inbox.channels.map(c => c.key)).to.eql(['wa_chat','wa_cloud','instagram','messenger','widget']));"]),
    ], "One call that powers the whole Team Home."),
    *[team_list(*k) for k in KINDS],
    folder("lead pool filters (web-shared /leads)", [
        req("Unassigned (waiting for an owner)", "/leads", {"unassigned": 1, "per_page": 20, "page": 1}, "Open leads with no owner. Page-number pagination here (`page`, `per_page`), not offset.", {"data": [], "meta": {"current_page": 1, "last_page": 1, "total": 8}}),
        req("Lost with no owner (the tile that closes the 81 = 8 + 71 + 2 gap)", "/leads", {"stage": "lost", "no_owner": 1, "per_page": 20, "page": 1}, "New `no_owner=1` filter: leads with no owner at all.", {"data": [], "meta": {"total": 2}}),
        req("One person's leads", "/leads", {"assigned_to": "{{staffId}}", "per_page": 20, "page": 1}, "Set `{{staffId}}` to a person from the team panel.", {"data": [], "meta": {"total": 12}}),
        req("Lead tile counts (total / unassigned / assigned / lost_unowned)", "/leads/analytics", None,
            "Response is wrapped in `analytics`. `unassigned + assigned + lost_unowned = total`. Optional `staff_id` narrows to one person (team heads, or yourself).", {"analytics": {"total": 81, "unassigned": 8, "assigned": 71, "lost_unowned": 2}}),
    ], "The same lead list the web uses, for deeper filtering of the pool the team panel summarises."),
    folder("Errors", [
        req("Unknown kind → 422", "/sales/team/banana", None, "Not one of the nine kinds, so the route does not match: expect 404 here (the original `/home/sales/team/list?kind=banana` answers 422).", {"message": "Not found"}, 404),
        req("Not a team lead → 403", "/sales/team", None, "Use a plain salesperson's token.", {"message": "Team view is only for people who lead a team."}, 403),
    ]),
], "Home → Team for owners, admins and anyone who leads people. Same lead definitions as the 'for me' lists, over the whole team.")

# ── 3. split by route (quick reference) ─────────────────────────────────
ref = folder("3 · Route map (which API feeds which Home block)", [
    req("Me · hot leads", "/sales/me/hot-leads"), req("Me · tasks", "/sales/me/tasks"),
    req("Me · follow-ups", "/sales/me/follow-ups"), req("Me · installments", "/sales/me/installments"),
    req("Team · panel", "/sales/team"), req("Team · list (one path per kind)", "/sales/team/unassigned"),
], "Both Home modes share the same list item shape `{id, lead_id, name, phone, title, subtitle, at, …}`; the team list adds `owner_id`, `owner`, `stage`.")

legacy = folder("4 · Original combined routes (kept for apps already installed)", [
    req("GET /sales/feed?tab=hot", "/sales/feed", {"tab": "hot", "offset": 0, "limit": 10}, "Same response as `/sales/me/hot-leads`.", page("hot", [LEAD], True)),
    req("GET /sales/feed?tab=tasks&scope=overdue", "/sales/feed", {"tab": "tasks", "scope": "overdue", "offset": 0, "limit": 10}, "Same as `/sales/me/tasks`.", page("tasks", [TASK], False, COUNTS)),
    req("GET /sales/feed?tab=followups", "/sales/feed", {"tab": "followups"}, "Same as `/sales/me/follow-ups`.", page("followups", [FOLLOW], False)),
    req("GET /sales/feed?tab=installments", "/sales/feed", {"tab": "installments"}, "Same as `/sales/me/installments`.", page("installments", [INST], False)),
    req("GET /home/sales/team", "/home/sales/team", None, "Same as `/sales/team`.", {"pool": {}}),
    req("GET /home/sales/team/list?kind=unassigned", "/home/sales/team/list", {"kind": "unassigned", "offset": 0, "limit": 20}, "Same as `/sales/team/unassigned`.", {"kind": "unassigned", "items": [team_item("No owner · waiting")], "has_more": False}),
], "Not used by the current app, but still served: older installed versions call these.")

coll = {
    "info": {"name": "Flowexa · Sales Home (me + team)", "schema": "https://schema.getpostman.com/json/collection/v2.1.0/collection.json",
             "description": "Every API behind the Flutter Sales Home, split into **For me** (hot leads, tasks, follow-ups, installments) and **For team** (control panel + drill-down lists), each with its filters and pagination cases, tests and example responses.\n\n"
                            "**Setup:** import the *Flowexa · Local* (or *Prod*) environment, log in (Auth folder of the Mobile API collection) so `{{token}}` is set, then run a folder.\n"
                            "**Pagination:** Home lists use `offset` + `limit` (me: max 30, team: max 50) and return `has_more`; tests store `{{nextOffset}}` for the next page. `/leads` uses `page` + `per_page`.\n"
                            "Example responses are shapes, not real data. Generated by `generate_sales_home.py`."},
    "auth": {"type": "bearer", "bearer": [{"key": "token", "value": "{{token}}", "type": "string"}]},
    "variable": [{"key": "baseUrl", "value": "https://api.teamzo.io/api/v1"}, {"key": "token", "value": ""}, {"key": "nextOffset", "value": "10"}, {"key": "staffId", "value": "1"}],
    "item": [mylist, me, team, ref, legacy],
}
json.dump(coll, open(OUT, "w"), indent=2, ensure_ascii=False)
n = sum(1 for _ in json.dumps(coll).split('"request"')) - 1
print(f"wrote {OUT}: {n} requests")
