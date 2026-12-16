/// `/api/v1/app/*` paths for the company admin area (generated from the backend's route list; the base URL already ends in `/app`).
class CompanyAdminRoutes {
  CompanyAdminRoutes._();

  // ── addons ──
  static const addons = '/addons'; // GET
  static const addonsCartCreateOrder = '/addons/cart/create-order'; // POST
  static const addonsCartQuote = '/addons/cart/quote'; // POST
  static const addonsCartVerifyPayment = '/addons/cart/verify-payment'; // POST
  static const addonsMine = '/addons/mine'; // GET
  static const addonsVerifyPayment = '/addons/verify-payment'; // POST
  static String addonsByAddonCreateOrder(Object addon) =>
      '/addons/$addon/create-order'; // POST

  // ── billing ──
  static const billingInvoices = '/billing/invoices'; // GET

  // ── company ──
  static const company = '/company'; // GET/PUT

  // ── company-package ──
  static const companyPackage = '/company-package'; // GET

  // ── company ──
  static const companyOverview = '/company/overview'; // GET
  static const companyRegenerateToken = '/company/regenerate-token'; // POST
  static const companyWaCredentials = '/company/wa-credentials'; // POST

  // ── data-management ──
  static const dataManagementClear = '/data-management/clear'; // POST
  static const dataManagementExport = '/data-management/export'; // POST
  static const dataManagementImport = '/data-management/import'; // POST
  static const dataManagementImportValidate =
      '/data-management/import/validate'; // POST
  static const dataManagementSections = '/data-management/sections'; // GET

  // ── devices ──
  static const devices = '/devices'; // GET
  static const devicesHistory = '/devices/history'; // DELETE
  static String devicesHistoryById(Object id) =>
      '/devices/history/$id'; // DELETE
  static const devicesLoginChallenge = '/devices/login-challenge'; // POST
  static String devicesLoginChallengeById(Object id) =>
      '/devices/login-challenge/$id'; // GET
  static String devicesLoginChallengeByIdCancel(Object id) =>
      '/devices/login-challenge/$id/cancel'; // POST
  static const devicesStaff = '/devices/staff'; // GET
  static const devicesUnlinkAll = '/devices/unlink-all'; // POST
  static String devicesUserByUserId(Object userId) =>
      '/devices/user/$userId'; // GET
  static String devicesById(Object id) => '/devices/$id'; // DELETE

  // ── email ──
  static const email = '/email'; // DELETE/PATCH
  static const emailBroadcast = '/email/broadcast'; // POST
  static const emailConnect = '/email/connect'; // POST
  static const emailLogs = '/email/logs'; // GET
  static const emailSend = '/email/send'; // POST
  static const emailStatus = '/email/status'; // GET
  static const emailTest = '/email/test'; // POST

  // ── frontend-errors ──
  static const frontendErrors = '/frontend-errors'; // POST

  // ── google ──
  static const googleCallback = '/google/callback'; // GET
  static const googleConnect = '/google/connect'; // GET
  static const googleDisconnect = '/google/disconnect'; // DELETE
  static const googleDriveFiles = '/google/drive/files'; // GET
  static String googleDriveFilesByFileId(Object fileId) =>
      '/google/drive/files/$fileId'; // DELETE/PATCH
  static const googleDriveFolders = '/google/drive/folders'; // POST
  static const googleDriveUpload = '/google/drive/upload'; // POST
  static const googleStatus = '/google/status'; // GET
  static const googleSyncs = '/google/syncs'; // POST
  static String googleSyncsById(Object id) =>
      '/google/syncs/$id'; // DELETE/PATCH
  static String googleSyncsByIdRun(Object id) =>
      '/google/syncs/$id/run'; // POST

  // ── home ──
  static const homeSalesFeed = '/home/sales/feed'; // GET
  static const homeSalesTeam = '/home/sales/team'; // GET
  static const homeSalesTeamList = '/home/sales/team/list'; // GET
  static String homeByWorkspace(Object workspace) => '/home/$workspace'; // GET

  // ── integrations ──
  static const integrationsStatus = '/integrations/status'; // GET

  // ── mobile-config ──
  static const mobileConfig = '/mobile-config'; // GET

  // ── mobile-modules ──
  static const mobileModulesHidden = '/mobile-modules/hidden'; // GET

  // ── notification-preferences ──
  static const notificationPreferencesDevices =
      '/notification-preferences/devices'; // GET
  static String notificationPreferencesDevicesById(Object id) =>
      '/notification-preferences/devices/$id'; // DELETE/PUT
  static const notificationPreferencesMe =
      '/notification-preferences/me'; // GET/PUT

  // ── notifications ──
  static const notifications = '/notifications'; // GET
  static const notificationsClear = '/notifications/clear'; // POST
  static const notificationsRead = '/notifications/read'; // POST
  static const notificationsTones = '/notifications/tones'; // GET
  static const notificationsUnreadCount = '/notifications/unread-count'; // GET

  // ── plan ──
  static const planModules = '/plan/modules'; // GET
  static const planNotices = '/plan/notices'; // GET
  static const planUsage = '/plan/usage'; // GET

  // ── plans ──
  static const plans = '/plans'; // GET
  static const plansCouponQuote = '/plans/coupon/quote'; // POST
  static const plansCreateOrder = '/plans/create-order'; // POST
  static const plansCurrent = '/plans/current'; // GET
  static const plansHistory = '/plans/history'; // GET
  static const plansPreviewChange = '/plans/preview-change'; // POST
  static const plansPublic = '/plans/public'; // GET
  static const plansVerifyPayment = '/plans/verify-payment'; // POST

  // ── push ──
  static const pushDevices = '/push/devices'; // DELETE
  static String pushDevicesById(Object id) => '/push/devices/$id'; // DELETE
  static const pushHistory = '/push/history'; // GET
  static const pushRegisterToken = '/push/register-token'; // POST
  static const pushStatus = '/push/status'; // GET
  static const pushTest = '/push/test'; // POST
  static const pushUnregisterToken = '/push/unregister-token'; // DELETE

  // ── roles ──
  static const roles = '/roles'; // GET/POST
  static const rolesPermissions = '/roles/permissions'; // GET
  static const rolesSyncCatalogue = '/roles/sync-catalogue'; // POST
  static String rolesByRole(Object role) => '/roles/$role'; // DELETE/GET/PUT
  static String rolesByRoleResetPermissions(Object role) =>
      '/roles/$role/reset-permissions'; // POST

  // ── search ──
  static const search = '/search'; // GET

  // ── settings ──
  static const settings = '/settings'; // GET/PUT
  static const settingsApiKeys = '/settings/api-keys'; // GET/POST
  static const settingsApiKeysTest = '/settings/api-keys/test'; // POST
  static String settingsApiKeysById(Object id) =>
      '/settings/api-keys/$id'; // DELETE/PATCH
  static String settingsApiKeysByIdSetActive(Object id) =>
      '/settings/api-keys/$id/set-active'; // POST
  static String settingsApiKeysByIdVerify(Object id) =>
      '/settings/api-keys/$id/verify'; // POST
  static const settingsLogo = '/settings/logo'; // POST
  static const settingsMobileApp = '/settings/mobile-app'; // GET/PUT
  static const settingsOtpCredentials = '/settings/otp-credentials'; // GET
  static const settingsRegenerateToken = '/settings/regenerate-token'; // POST
  static const settingsTestSend = '/settings/test-send'; // POST
  static const settingsVerifyWa = '/settings/verify-wa'; // GET
  static const settingsWaCredentials = '/settings/wa-credentials'; // POST
  static const settingsWebhookLogs = '/settings/webhook-logs'; // GET

  // ── staff ──
  static const staff = '/staff'; // GET/POST
  static const staffAccessSections = '/staff/access/sections'; // GET
  static const staffAccountAccessOptions =
      '/staff/account-access/options'; // GET
  static const staffAvailability = '/staff/availability'; // GET
  static const staffAvailabilityToggle = '/staff/availability/toggle'; // POST
  static const staffDepartments = '/staff/departments'; // GET
  static const staffExtrasDesignations =
      '/staff/extras/designations'; // GET/POST
  static String staffExtrasDesignationsById(Object id) =>
      '/staff/extras/designations/$id'; // DELETE
  static const staffExtrasDocumentTypes =
      '/staff/extras/document-types'; // GET/POST
  static String staffExtrasDocumentTypesById(Object id) =>
      '/staff/extras/document-types/$id'; // DELETE
  static const staffImport = '/staff/import'; // POST
  static const staffImportSample = '/staff/import/sample'; // GET
  static const staffPerformance = '/staff/performance'; // GET
  static String staffByStaff(Object staff) => '/staff/$staff'; // DELETE/GET/PUT
  static String staffByStaffAccess(Object staff) =>
      '/staff/$staff/access'; // GET/PUT
  static String staffByStaffAccountAccess(Object staff) =>
      '/staff/$staff/account-access'; // GET/PUT
  static String staffByStaffActivity(Object staff) =>
      '/staff/$staff/activity'; // GET
  static String staffByStaffAvatar(Object staff) =>
      '/staff/$staff/avatar'; // POST
  static String staffByStaffCategoryTargets(Object staff) =>
      '/staff/$staff/category-targets'; // PUT
  static String staffByStaffCategoryTargetsById(Object staff, Object id) =>
      '/staff/$staff/category-targets/$id'; // DELETE
  static String staffByStaffDocuments(Object staff) =>
      '/staff/$staff/documents'; // GET/POST
  static String staffByStaffDocumentsById(Object staff, Object id) =>
      '/staff/$staff/documents/$id'; // DELETE
  static String staffByStaffExtras(Object staff) =>
      '/staff/$staff/extras'; // GET/PUT
  static String staffByStaffInvite(Object staff) =>
      '/staff/$staff/invite'; // POST
  static String staffByStaffLeads(Object staff) => '/staff/$staff/leads'; // GET
  static String staffByStaffLoginAs(Object staff) =>
      '/staff/$staff/login-as'; // POST
  static String staffByStaffOverview(Object staff) =>
      '/staff/$staff/overview'; // GET
  static String staffByStaffPerformance(Object staff) =>
      '/staff/$staff/performance'; // GET
  static String staffByStaffPersonal(Object staff) =>
      '/staff/$staff/personal'; // GET/PUT
  static String staffByStaffResetPassword(Object staff) =>
      '/staff/$staff/reset-password'; // PATCH
  static String staffByStaffSalary(Object staff) =>
      '/staff/$staff/salary'; // GET/PUT
  static String staffByStaffTargets(Object staff) =>
      '/staff/$staff/targets'; // GET/PUT
  static String staffByStaffTargetsById(Object staff, Object id) =>
      '/staff/$staff/targets/$id'; // DELETE
  static String staffByStaffToggleActive(Object staff) =>
      '/staff/$staff/toggle-active'; // PATCH

  // ── sticky-notes ──
  static const stickyNotes = '/sticky-notes'; // GET/POST
  static const stickyNotesSettings = '/sticky-notes/settings'; // GET/PUT
  static String stickyNotesById(Object id) => '/sticky-notes/$id'; // DELETE/PUT

  // ── support-tickets ──
  static const supportTickets = '/support-tickets'; // GET/POST
  static const supportTicketsMeta = '/support-tickets/meta'; // GET
  static String supportTicketsById(Object id) => '/support-tickets/$id'; // GET
  static String supportTicketsByIdAttachmentsByAttachmentId(
    Object id,
    Object attachmentId,
  ) => '/support-tickets/$id/attachments/$attachmentId'; // GET
  static String supportTicketsByIdClose(Object id) =>
      '/support-tickets/$id/close'; // POST
  static String supportTicketsByIdRate(Object id) =>
      '/support-tickets/$id/rate'; // POST
  static String supportTicketsByIdReopen(Object id) =>
      '/support-tickets/$id/reopen'; // POST
  static String supportTicketsByIdReply(Object id) =>
      '/support-tickets/$id/reply'; // POST

  // ── wallet ──
  static const wallet = '/wallet'; // GET
  static const walletBilling = '/wallet/billing'; // GET
  static const walletCouponQuote = '/wallet/coupon/quote'; // POST
  static const walletCreateOrder = '/wallet/create-order'; // POST
  static const walletPackages = '/wallet/packages'; // GET
  static const walletSettings = '/wallet/settings'; // PUT
  static const walletTransactions = '/wallet/transactions'; // GET
  static const walletVerifyPayment = '/wallet/verify-payment'; // POST

  // ── web-config ──
  static const webConfig = '/web-config'; // GET
}
