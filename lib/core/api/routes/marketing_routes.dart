/// `/api/v1/app/*` paths for the marketing area (generated from the backend's route list; the base URL already ends in `/app`).
class MarketingRoutes {
  MarketingRoutes._();

  // ── flow-builders ──
  static const flowBuilders = '/flow-builders'; // GET/POST
  static const flowBuildersImport = '/flow-builders/import'; // POST
  static const flowBuildersSeedSamples = '/flow-builders/seed-samples'; // POST
  static String flowBuildersByBidNodes(Object bid) =>
      '/flow-builders/$bid/nodes'; // GET/POST
  static String flowBuildersByBidNodesPositions(Object bid) =>
      '/flow-builders/$bid/nodes/positions'; // POST
  static String flowBuildersByBidNodesReorder(Object bid) =>
      '/flow-builders/$bid/nodes/reorder'; // POST
  static String flowBuildersByBidNodesById(Object bid, Object id) =>
      '/flow-builders/$bid/nodes/$id'; // DELETE/PUT
  static String flowBuildersByBidNodesByIdActivate(Object bid, Object id) =>
      '/flow-builders/$bid/nodes/$id/activate'; // POST
  static String flowBuildersByBidNodesByIdDeactivate(Object bid, Object id) =>
      '/flow-builders/$bid/nodes/$id/deactivate'; // POST
  static String flowBuildersByBidNodesByIdMove(Object bid, Object id) =>
      '/flow-builders/$bid/nodes/$id/move'; // POST
  static String flowBuildersByBidNodesByIdToggle(Object bid, Object id) =>
      '/flow-builders/$bid/nodes/$id/toggle'; // POST
  static String flowBuildersByBuilderNodesCheckReplyId(Object builder) =>
      '/flow-builders/$builder/nodes/check-reply-id'; // GET
  static String flowBuildersByBuilderNodesUploadMedia(Object builder) =>
      '/flow-builders/$builder/nodes/upload-media'; // POST
  static String flowBuildersById(Object id) =>
      '/flow-builders/$id'; // DELETE/GET/PUT
  static String flowBuildersByIdActivate(Object id) =>
      '/flow-builders/$id/activate'; // POST
  static String flowBuildersByIdDeactivate(Object id) =>
      '/flow-builders/$id/deactivate'; // POST
  static String flowBuildersByIdExport(Object id) =>
      '/flow-builders/$id/export'; // GET
  static String flowBuildersByIdSettings(Object id) =>
      '/flow-builders/$id/settings'; // GET/PUT

  // ── instagram ──
  static const instagramAccounts = '/instagram/accounts'; // GET/POST
  static const instagramAccountsDiscoverPages =
      '/instagram/accounts/discover-pages'; // POST
  static String instagramAccountsById(Object id) =>
      '/instagram/accounts/$id'; // DELETE/PUT
  static String instagramAccountsByIdCommentsByCommentId(
    Object id,
    Object commentId,
  ) => '/instagram/accounts/$id/comments/$commentId'; // DELETE
  static String instagramAccountsByIdCommentsByCommentIdHide(
    Object id,
    Object commentId,
  ) => '/instagram/accounts/$id/comments/$commentId/hide'; // POST
  static String instagramAccountsByIdCommentsByCommentIdPrivateReply(
    Object id,
    Object commentId,
  ) => '/instagram/accounts/$id/comments/$commentId/private-reply'; // POST
  static String instagramAccountsByIdCommentsByCommentIdReply(
    Object id,
    Object commentId,
  ) => '/instagram/accounts/$id/comments/$commentId/reply'; // POST
  static String instagramAccountsByIdConversionEvents(Object id) =>
      '/instagram/accounts/$id/conversion-events'; // GET
  static String instagramAccountsByIdDisconnect(Object id) =>
      '/instagram/accounts/$id/disconnect'; // POST
  static String instagramAccountsByIdImportListings(Object id) =>
      '/instagram/accounts/$id/import-listings'; // POST
  static String instagramAccountsByIdInsights(Object id) =>
      '/instagram/accounts/$id/insights'; // GET
  static String instagramAccountsByIdMedia(Object id) =>
      '/instagram/accounts/$id/media'; // GET
  static String instagramAccountsByIdMediaByMediaIdComments(
    Object id,
    Object mediaId,
  ) => '/instagram/accounts/$id/media/$mediaId/comments'; // GET
  static String instagramAccountsByIdResubscribe(Object id) =>
      '/instagram/accounts/$id/resubscribe'; // POST
  static String instagramAccountsByIdSetupStatus(Object id) =>
      '/instagram/accounts/$id/setup-status'; // GET
  static String instagramAccountsByIdSync(Object id) =>
      '/instagram/accounts/$id/sync'; // POST
  static const instagramAutodm = '/instagram/autodm'; // GET/POST
  static const instagramAutodmExport = '/instagram/autodm/export'; // GET
  static const instagramAutodmLinkSources =
      '/instagram/autodm/link-sources'; // GET
  static const instagramAutodmStats = '/instagram/autodm/stats'; // GET
  static String instagramAutodmById(Object id) =>
      '/instagram/autodm/$id'; // DELETE/GET/PUT
  static String instagramAutodmByIdDuplicate(Object id) =>
      '/instagram/autodm/$id/duplicate'; // POST
  static String instagramAutodmByIdRuns(Object id) =>
      '/instagram/autodm/$id/runs'; // GET
  static String instagramAutodmByIdToggle(Object id) =>
      '/instagram/autodm/$id/toggle'; // POST
  static const instagramAutomations = '/instagram/automations'; // GET/POST
  static String instagramAutomationsById(Object id) =>
      '/instagram/automations/$id'; // DELETE/PUT
  static String instagramAutomationsByIdTest(Object id) =>
      '/instagram/automations/$id/test'; // POST
  static String instagramAutomationsByIdToggle(Object id) =>
      '/instagram/automations/$id/toggle'; // POST
  static const instagramCallback = '/instagram/callback'; // POST
  static const instagramConnectUrl = '/instagram/connect-url'; // GET
  static const instagramConversations = '/instagram/conversations'; // GET
  static String instagramConversationsById(Object id) =>
      '/instagram/conversations/$id'; // GET/PATCH
  static String instagramConversationsByIdMessagesByMessageIdReact(
    Object id,
    Object messageId,
  ) => '/instagram/conversations/$id/messages/$messageId/react'; // POST
  static String instagramConversationsByIdReply(Object id) =>
      '/instagram/conversations/$id/reply'; // POST
  static const instagramDashboard = '/instagram/dashboard'; // GET
  static const instagramDataDeletion = '/instagram/data-deletion'; // POST
  static const instagramDeauthorize = '/instagram/deauthorize'; // POST
  static const instagramDeletionStatus = '/instagram/deletion-status'; // GET
  static const instagramFlows = '/instagram/flows'; // GET/POST
  static String instagramFlowsById(Object id) =>
      '/instagram/flows/$id'; // DELETE/GET/PUT
  static String instagramFlowsByIdRuns(Object id) =>
      '/instagram/flows/$id/runs'; // GET
  static String instagramFlowsByIdToggle(Object id) =>
      '/instagram/flows/$id/toggle'; // POST
  static const instagramLeads = '/instagram/leads'; // GET
  static String instagramLeadsByIdMove(Object id) =>
      '/instagram/leads/$id/move'; // POST
  static const instagramMessengerPages = '/instagram/messenger/pages'; // POST
  static const instagramMessengerPagesDiscover =
      '/instagram/messenger/pages/discover'; // POST
  static String instagramMessengerPagesByIdDisconnect(Object id) =>
      '/instagram/messenger/pages/$id/disconnect'; // POST
  static const instagramMonitor = '/instagram/monitor'; // GET
  static const instagramWebhookEvents = '/instagram/webhook-events'; // GET

  // ── short-links ──
  static const shortLinks = '/short-links'; // GET/POST
  static const shortLinksCheckCode = '/short-links/check-code'; // GET
  static const shortLinksDomain = '/short-links/domain'; // GET/PUT
  static String shortLinksById(Object id) => '/short-links/$id'; // DELETE/PUT
  static String shortLinksByIdAnalytics(Object id) =>
      '/short-links/$id/analytics'; // GET

  // ── templates ──
  static const templates = '/templates'; // GET/POST
  static const templatesSeedSamples = '/templates/seed-samples'; // POST
  static const templatesSyncFromMeta = '/templates/sync-from-meta'; // POST
  static String templatesById(Object id) => '/templates/$id'; // DELETE/GET/PUT
  static String templatesByIdButtonsByButtonIdDeleteMedia(
    Object id,
    Object buttonId,
  ) => '/templates/$id/buttons/$buttonId/delete-media'; // DELETE
  static String templatesByIdButtonsByButtonIdUploadMedia(
    Object id,
    Object buttonId,
  ) => '/templates/$id/buttons/$buttonId/upload-media'; // POST
  static String templatesByIdCarouselCardsByUidDeleteMedia(
    Object id,
    Object uid,
  ) => '/templates/$id/carousel-cards/$uid/delete-media'; // DELETE
  static String templatesByIdCarouselCardsByUidUploadMedia(
    Object id,
    Object uid,
  ) => '/templates/$id/carousel-cards/$uid/upload-media'; // POST
  static String templatesByIdDeleteFooterMedia(Object id) =>
      '/templates/$id/delete-footer-media'; // DELETE
  static String templatesByIdDeleteHeaderMedia(Object id) =>
      '/templates/$id/delete-header-media'; // DELETE
  static String templatesByIdDuplicate(Object id) =>
      '/templates/$id/duplicate'; // POST
  static String templatesByIdSubmit(Object id) =>
      '/templates/$id/submit'; // POST
  static String templatesByIdSync(Object id) => '/templates/$id/sync'; // POST
  static String templatesByIdUploadFooterMedia(Object id) =>
      '/templates/$id/upload-footer-media'; // POST
  static String templatesByIdUploadHeaderMedia(Object id) =>
      '/templates/$id/upload-header-media'; // POST

  // ── widgets ──
  static const widgets = '/widgets'; // GET/POST
  static const widgetsLauncherImage = '/widgets/launcher-image'; // POST
  static const widgetsLiveAnalytics = '/widgets/live/analytics'; // GET
  static const widgetsLiveInbox = '/widgets/live/inbox'; // GET
  static const widgetsLiveLeads = '/widgets/live/leads'; // GET
  static String widgetsLiveLeadsByIdMove(Object id) =>
      '/widgets/live/leads/$id/move'; // POST
  static const widgetsLiveMe = '/widgets/live/me'; // GET/PUT
  static const widgetsLiveQueue = '/widgets/live/queue'; // GET
  static const widgetsLiveReview = '/widgets/live/review'; // GET
  static String widgetsLiveById(Object id) => '/widgets/live/$id'; // DELETE/GET
  static String widgetsLiveByIdAccept(Object id) =>
      '/widgets/live/$id/accept'; // POST
  static String widgetsLiveByIdClose(Object id) =>
      '/widgets/live/$id/close'; // POST
  static String widgetsLiveByIdCrm(Object id) => '/widgets/live/$id/crm'; // GET
  static String widgetsLiveByIdCrmContact(Object id) =>
      '/widgets/live/$id/crm/contact'; // POST
  static String widgetsLiveByIdCrmLead(Object id) =>
      '/widgets/live/$id/crm/lead'; // POST
  static String widgetsLiveByIdEnd(Object id) =>
      '/widgets/live/$id/end'; // POST
  static String widgetsLiveByIdFlag(Object id) =>
      '/widgets/live/$id/flag'; // POST
  static String widgetsLiveByIdRead(Object id) =>
      '/widgets/live/$id/read'; // POST
  static String widgetsLiveByIdReopen(Object id) =>
      '/widgets/live/$id/reopen'; // POST
  static String widgetsLiveByIdReply(Object id) =>
      '/widgets/live/$id/reply'; // POST
  static String widgetsLiveByIdReview(Object id) =>
      '/widgets/live/$id/review'; // POST
  static String widgetsById(Object id) => '/widgets/$id'; // DELETE/PUT
  static String widgetsByIdConversations(Object id) =>
      '/widgets/$id/conversations'; // GET
  static String widgetsByIdConversationsByCid(Object id, Object cid) =>
      '/widgets/$id/conversations/$cid'; // GET
}
