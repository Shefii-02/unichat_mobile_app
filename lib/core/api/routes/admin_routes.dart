/// `/api/v1/app/*` paths for the admin area (generated from the backend's route list; the base URL already ends in `/app`).
class AdminRoutes {
  AdminRoutes._();

  // ── admin ──
  static const adminAuditLog = '/admin/audit-log'; // GET
  static const adminAuditLogExport = '/admin/audit-log/export'; // GET
  static const adminExport = '/admin/export'; // POST
  static const adminLoginActivity = '/admin/login-activity'; // GET
  static const adminOrgUnits = '/admin/org-units'; // GET/POST
  static String adminOrgUnitsById(Object id) =>
      '/admin/org-units/$id'; // DELETE
  static const adminOverview = '/admin/overview'; // GET
  static const adminSecurityPolicy = '/admin/security-policy'; // GET/PUT
  static const adminSessions = '/admin/sessions'; // GET
  static String adminSessionsByIdRevoke(Object id) =>
      '/admin/sessions/$id/revoke'; // POST
  static String adminUsersByIdHandover(Object id) =>
      '/admin/users/$id/handover'; // GET
  static String adminUsersByIdLogoutAll(Object id) =>
      '/admin/users/$id/logout-all'; // POST
  static String adminUsersByIdRemoveSection(Object id) =>
      '/admin/users/$id/remove-section'; // POST
  static String adminUsersByIdTransfer(Object id) =>
      '/admin/users/$id/transfer'; // POST

  // ── superadmin ──
  static const superadminAddons = '/superadmin/addons'; // GET/POST
  static const superadminAddonsResources =
      '/superadmin/addons/resources'; // GET
  static String superadminAddonsById(Object id) =>
      '/superadmin/addons/$id'; // DELETE/PUT
  static const superadminAgentPlaybookTemplates =
      '/superadmin/agent-playbook-templates'; // GET/POST
  static String superadminAgentPlaybookTemplatesById(Object id) =>
      '/superadmin/agent-playbook-templates/$id'; // DELETE/GET/PUT
  static const superadminAiTest = '/superadmin/ai-test'; // POST
  static const superadminApiLogs = '/superadmin/api-logs'; // GET
  static const superadminApiLogsStats = '/superadmin/api-logs/stats'; // GET
  static const superadminBilling = '/superadmin/billing'; // GET
  static const superadminCompanies = '/superadmin/companies'; // GET/POST
  static String superadminCompaniesByCompany(Object company) =>
      '/superadmin/companies/$company'; // DELETE/GET/PUT
  static String superadminCompaniesByCompanyAiSettings(Object company) =>
      '/superadmin/companies/$company/ai-settings'; // GET
  static String superadminCompaniesByCompanyConfig(Object company) =>
      '/superadmin/companies/$company/config'; // GET/PUT
  static String superadminCompaniesByCompanyExtendComplimentary(
    Object company,
  ) => '/superadmin/companies/$company/extend-complimentary'; // POST
  static String superadminCompaniesByCompanyExtendPlan(Object company) =>
      '/superadmin/companies/$company/extend-plan'; // POST
  static String superadminCompaniesByCompanyImpersonate(Object company) =>
      '/superadmin/companies/$company/impersonate'; // POST
  static String superadminCompaniesByCompanyModuleToggle(Object company) =>
      '/superadmin/companies/$company/module-toggle'; // POST
  static String superadminCompaniesByCompanyPermissions(Object company) =>
      '/superadmin/companies/$company/permissions'; // GET
  static String superadminCompaniesByCompanyPermissionsResync(Object company) =>
      '/superadmin/companies/$company/permissions/resync'; // POST
  static String superadminCompaniesByCompanyPlanOverview(Object company) =>
      '/superadmin/companies/$company/plan-overview'; // GET
  static String superadminCompaniesByCompanyPlanUpgradeManual(Object company) =>
      '/superadmin/companies/$company/plan-upgrade/manual'; // POST
  static String superadminCompaniesByCompanyPlanUpgradeOrder(Object company) =>
      '/superadmin/companies/$company/plan-upgrade/order'; // POST
  static String superadminCompaniesByCompanyPlanUpgradeQuote(Object company) =>
      '/superadmin/companies/$company/plan-upgrade/quote'; // POST
  static String superadminCompaniesByCompanyPlanUpgradeVerify(Object company) =>
      '/superadmin/companies/$company/plan-upgrade/verify'; // POST
  static String superadminCompaniesByCompanyResetApiKey(Object company) =>
      '/superadmin/companies/$company/reset-api-key'; // POST
  static String superadminCompaniesByCompanyRolesByRoleIdPermissions(
    Object company,
    Object roleId,
  ) => '/superadmin/companies/$company/roles/$roleId/permissions'; // PUT
  static String superadminCompaniesByCompanyStatus(Object company) =>
      '/superadmin/companies/$company/status'; // PATCH
  static String superadminCompaniesByCompanyTopUp(Object company) =>
      '/superadmin/companies/$company/top-up'; // POST
  static String superadminCompaniesByCompanyWaChatProvision(Object company) =>
      '/superadmin/companies/$company/wa-chat/provision'; // POST
  static String superadminCompaniesByCompanyWaChatStatus(Object company) =>
      '/superadmin/companies/$company/wa-chat/status'; // GET
  static String superadminCompaniesByIdImpersonate(Object id) =>
      '/superadmin/companies/$id/impersonate'; // POST
  static const superadminCoupons = '/superadmin/coupons'; // GET/POST
  static const superadminCouponsAnalytics =
      '/superadmin/coupons/analytics'; // GET
  static String superadminCouponsById(Object id) =>
      '/superadmin/coupons/$id'; // DELETE/PUT
  static String superadminCouponsByIdRestore(Object id) =>
      '/superadmin/coupons/$id/restore'; // POST
  static String superadminCouponsByIdUsage(Object id) =>
      '/superadmin/coupons/$id/usage'; // GET
  static const superadminCron = '/superadmin/cron'; // GET
  static const superadminCronHistory = '/superadmin/cron/history'; // DELETE/GET
  static const superadminCronRun = '/superadmin/cron/run'; // POST
  static const superadminDashboard = '/superadmin/dashboard'; // GET
  static const superadminDemoRequests = '/superadmin/demo-requests'; // GET
  static String superadminDemoRequestsById(Object id) =>
      '/superadmin/demo-requests/$id'; // DELETE/PUT
  static const superadminErrors = '/superadmin/errors'; // DELETE/GET
  static String superadminErrorsById(Object id) =>
      '/superadmin/errors/$id'; // GET
  static const superadminExitImpersonation =
      '/superadmin/exit-impersonation'; // POST
  static const superadminExpiries = '/superadmin/expiries'; // GET
  static String superadminExpiriesByCompanyContacted(Object company) =>
      '/superadmin/expiries/$company/contacted'; // POST
  static const superadminFailedJobs = '/superadmin/failed-jobs'; // DELETE/GET
  static String superadminFailedJobsByUuid(Object uuid) =>
      '/superadmin/failed-jobs/$uuid'; // DELETE
  static String superadminFailedJobsByUuidRetry(Object uuid) =>
      '/superadmin/failed-jobs/$uuid/retry'; // POST
  static const superadminIndustryTemplates =
      '/superadmin/industry-templates'; // GET/POST
  static String superadminIndustryTemplatesById(Object id) =>
      '/superadmin/industry-templates/$id'; // DELETE/GET/PUT
  static const superadminMessageSenderLimits =
      '/superadmin/message-sender-limits'; // GET/PUT
  static const superadminMobileModules =
      '/superadmin/mobile-modules'; // GET/PUT
  static const superadminPayments = '/superadmin/payments'; // GET
  static const superadminPaymentsManual = '/superadmin/payments/manual'; // POST
  static const superadminPermissions = '/superadmin/permissions'; // GET
  static String superadminPermissionsByRoleId(Object roleId) =>
      '/superadmin/permissions/$roleId'; // PUT
  static const superadminPlans = '/superadmin/plans'; // GET/POST
  static const superadminPlansAssign = '/superadmin/plans/assign'; // POST
  static const superadminPlansCatalog = '/superadmin/plans/catalog'; // GET
  static String superadminPlansById(Object id) =>
      '/superadmin/plans/$id'; // DELETE/PUT
  static String superadminPlansByIdRestore(Object id) =>
      '/superadmin/plans/$id/restore'; // POST
  static const superadminPlaybookTemplates =
      '/superadmin/playbook-templates'; // GET/POST
  static String superadminPlaybookTemplatesById(Object id) =>
      '/superadmin/playbook-templates/$id'; // DELETE/PATCH
  static const superadminPrebuiltTemplates =
      '/superadmin/prebuilt-templates'; // GET/POST
  static String superadminPrebuiltTemplatesById(Object id) =>
      '/superadmin/prebuilt-templates/$id'; // DELETE/PATCH
  static const superadminPricingPdf = '/superadmin/pricing/pdf'; // GET
  static String superadminReportsCompanyByCompany(Object company) =>
      '/superadmin/reports/company/$company'; // GET
  static const superadminReportsPlatform =
      '/superadmin/reports/platform'; // GET
  static const superadminReportsPurchases =
      '/superadmin/reports/purchases'; // GET
  static const superadminRevenue = '/superadmin/revenue'; // GET
  static const superadminStaff = '/superadmin/staff'; // GET/POST
  static String superadminStaffById(Object id) =>
      '/superadmin/staff/$id'; // DELETE/PUT
  static String superadminStaffByIdDeviceChallenge(Object id) =>
      '/superadmin/staff/$id/device-challenge'; // POST
  static String superadminStaffByIdDevices(Object id) =>
      '/superadmin/staff/$id/devices'; // GET
  static String superadminStaffByIdDevicesByDeviceId(
    Object id,
    Object deviceId,
  ) => '/superadmin/staff/$id/devices/$deviceId'; // DELETE
  static String superadminStaffByIdToggle(Object id) =>
      '/superadmin/staff/$id/toggle'; // PATCH
  static const superadminStats = '/superadmin/stats'; // GET
  static const superadminSupportDepartments =
      '/superadmin/support/departments'; // GET/POST
  static String superadminSupportDepartmentsById(Object id) =>
      '/superadmin/support/departments/$id'; // DELETE/PUT
  static const superadminSupportMeta = '/superadmin/support/meta'; // GET
  static const superadminSupportStats = '/superadmin/support/stats'; // GET
  static const superadminSupportTickets = '/superadmin/support/tickets'; // GET
  static String superadminSupportTicketsById(Object id) =>
      '/superadmin/support/tickets/$id'; // DELETE/GET/PATCH
  static String superadminSupportTicketsByIdAttachmentsByAttachmentId(
    Object id,
    Object attachmentId,
  ) => '/superadmin/support/tickets/$id/attachments/$attachmentId'; // GET
  static String superadminSupportTicketsByIdReply(Object id) =>
      '/superadmin/support/tickets/$id/reply'; // POST
  static const superadminSystemLog = '/superadmin/system-log'; // DELETE/GET
  static const superadminSystemLogFiles = '/superadmin/system-log/files'; // GET
  static const superadminTopupPackages =
      '/superadmin/topup-packages'; // GET/POST
  static String superadminTopupPackagesById(Object id) =>
      '/superadmin/topup-packages/$id'; // DELETE/PUT
  static const superadminUsageAnalytics = '/superadmin/usage-analytics'; // GET
  static String superadminUsageAnalyticsByCompany(Object company) =>
      '/superadmin/usage-analytics/$company'; // GET
  static const superadminUsers = '/superadmin/users'; // GET
}
