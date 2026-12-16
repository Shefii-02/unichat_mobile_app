/// Every path the app calls on the backend's `/api/v1/app/*` API (ApiConstants.laravelBase already ends in `/app`), in one place.
/// The paths live in per-area files under `routes/` (generated from the backend's route list) — an area's dependent routes sit in that area's file:
///   sales (leads, CRM, contacts, tasks, installments, Meta Ads, campaigns, analytics) · hr · accounts · company_admin · admin · wa_chat · team_chat · marketing · auth · common
/// Screens never write a URL inline — they call an API class (LeadsApi, SalesHomeApi …) that uses these.
library;

export 'routes/accounts_routes.dart';
export 'routes/admin_routes.dart';
export 'routes/auth_routes.dart';
export 'routes/common_routes.dart';
export 'routes/company_admin_routes.dart';
export 'routes/hr_routes.dart';
export 'routes/marketing_routes.dart';
export 'routes/sales_routes.dart';
export 'routes/team_chat_routes.dart';
export 'routes/wa_chat_routes.dart';
