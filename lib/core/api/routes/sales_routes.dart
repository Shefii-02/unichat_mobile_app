/// `/api/v1/app/*` paths for the sales area (generated from the backend's route list; the base URL already ends in `/app`).
class SalesRoutes {
  SalesRoutes._();

  // ── analytics ──
  static const analyticsBurnRate = '/analytics/burn-rate'; // GET
  static const analyticsCampaigns = '/analytics/campaigns'; // GET
  static const analyticsCampaignsHome = '/analytics/campaigns-home'; // GET
  static const analyticsCohort = '/analytics/cohort'; // GET
  static const analyticsFlowNodes = '/analytics/flow-nodes'; // GET
  static const analyticsFlows = '/analytics/flows'; // GET
  static const analyticsLeads = '/analytics/leads'; // GET
  static const analyticsLeadsHome = '/analytics/leads-home'; // GET
  static const analyticsMessages = '/analytics/messages'; // GET
  static const analyticsOverview = '/analytics/overview'; // GET
  static const analyticsSalesTeam = '/analytics/sales-team'; // GET
  static const analyticsSendTime = '/analytics/send-time'; // GET
  static const analyticsStaff = '/analytics/staff'; // GET
  static const analyticsStaffCompare = '/analytics/staff-compare'; // GET
  static const analyticsTeamMembers = '/analytics/team-members'; // GET
  static const analyticsTopLeads = '/analytics/top-leads'; // GET
  static const analyticsWaCloudHome = '/analytics/wa-cloud-home'; // GET
  static const analyticsWallet = '/analytics/wallet'; // GET

  // ── campaigns ──
  static const campaigns = '/campaigns'; // GET/POST
  static const campaignsBackgroundQueue = '/campaigns/background-queue'; // GET
  static const campaignsRetry = '/campaigns/retry'; // POST
  static const campaignsTestSend = '/campaigns/test-send'; // POST
  static String campaignsByCampaign(Object campaign) =>
      '/campaigns/$campaign'; // DELETE/GET/PUT
  static String campaignsByCampaignAutoRetry(Object campaign) =>
      '/campaigns/$campaign/auto-retry'; // POST
  static String campaignsByCampaignContacts(Object campaign) =>
      '/campaigns/$campaign/contacts'; // GET
  static String campaignsByCampaignLaunch(Object campaign) =>
      '/campaigns/$campaign/launch'; // POST
  static String campaignsByCampaignPause(Object campaign) =>
      '/campaigns/$campaign/pause'; // POST
  static String campaignsByCampaignResendFailed(Object campaign) =>
      '/campaigns/$campaign/resend-failed'; // POST
  static String campaignsByCampaignResume(Object campaign) =>
      '/campaigns/$campaign/resume'; // POST
  static String campaignsByCampaignStats(Object campaign) =>
      '/campaigns/$campaign/stats'; // GET

  // ── contacts ──
  static const contacts = '/contacts'; // GET/POST
  static const contactsBulkDelete = '/contacts/bulk-delete'; // POST
  static const contactsByLabels = '/contacts/by-labels'; // POST
  static const contactsExport = '/contacts/export'; // GET
  static const contactsImport = '/contacts/import'; // POST
  static String contactsByContact(Object contact) =>
      '/contacts/$contact'; // DELETE/GET/PUT
  static String contactsByContactBlock(Object contact) =>
      '/contacts/$contact/block'; // POST
  static String contactsByContactCampaigns(Object contact) =>
      '/contacts/$contact/campaigns'; // GET
  static String contactsByContactCompareByOther(Object contact, Object other) =>
      '/contacts/$contact/compare/$other'; // GET
  static String contactsByContactLabels(Object contact) =>
      '/contacts/$contact/labels'; // POST
  static String contactsByContactLabelsByLabel(Object contact, Object label) =>
      '/contacts/$contact/labels/$label'; // DELETE
  static String contactsByContactLeads(Object contact) =>
      '/contacts/$contact/leads'; // GET
  static String contactsByContactMerge(Object contact) =>
      '/contacts/$contact/merge'; // POST
  static String contactsByContactOptIn(Object contact) =>
      '/contacts/$contact/opt-in'; // PATCH
  static String contactsByContactOptOut(Object contact) =>
      '/contacts/$contact/opt-out'; // PATCH
  static String contactsByContactReferrals(Object contact) =>
      '/contacts/$contact/referrals'; // GET
  static String contactsByContactUnblock(Object contact) =>
      '/contacts/$contact/unblock'; // POST
  static String contactsByIdIntelligence(Object id) =>
      '/contacts/$id/intelligence'; // GET

  // ── conversations ──
  static const conversations = '/conversations'; // GET
  static String conversationsContactByContact(Object contact) =>
      '/conversations/contact/$contact'; // GET
  static const conversationsNew = '/conversations/new'; // POST
  static String conversationsByIdClaim(Object id) =>
      '/conversations/$id/claim'; // POST
  static String conversationsByIdClose(Object id) =>
      '/conversations/$id/close'; // POST
  static String conversationsByIdMedia(Object id) =>
      '/conversations/$id/media'; // POST
  static String conversationsByIdMessages(Object id) =>
      '/conversations/$id/messages'; // GET/POST
  static String conversationsByIdRelease(Object id) =>
      '/conversations/$id/release'; // POST
  static String conversationsByIdReopen(Object id) =>
      '/conversations/$id/reopen'; // POST
  static String conversationsByIdStar(Object id) =>
      '/conversations/$id/star'; // PUT

  // ── crm ──
  static const crmCalendarEvents = '/crm/calendar-events'; // GET/POST
  static String crmCalendarEventsById(Object id) =>
      '/crm/calendar-events/$id'; // DELETE/PATCH
  static String crmCalendarEventsByIdComplete(Object id) =>
      '/crm/calendar-events/$id/complete'; // POST
  static String crmCalendarEventsByIdNoShow(Object id) =>
      '/crm/calendar-events/$id/no-show'; // POST
  static const crmDashboard = '/crm/dashboard'; // GET
  static const crmDeals = '/crm/deals'; // GET/POST
  static const crmDealsBoard = '/crm/deals/board'; // GET
  static const crmDealsSample = '/crm/deals/sample'; // DELETE/POST
  static String crmDealsById(Object id) => '/crm/deals/$id'; // DELETE/GET/PATCH
  static String crmDealsByIdStage(Object id) => '/crm/deals/$id/stage'; // PATCH
  static const crmSegments = '/crm/segments'; // GET/POST
  static const crmSegmentsPreview = '/crm/segments/preview'; // POST
  static const crmSegmentsSample = '/crm/segments/sample'; // DELETE/POST
  static String crmSegmentsById(Object id) =>
      '/crm/segments/$id'; // DELETE/PATCH
  static const crmTasks = '/crm/tasks'; // GET/POST
  static String crmTasksById(Object id) => '/crm/tasks/$id'; // DELETE/PATCH
  static String crmTasksByIdToggle(Object id) =>
      '/crm/tasks/$id/toggle'; // POST

  // ── inbox ──
  static const inboxConversations = '/inbox/conversations'; // GET
  static const inboxCounts = '/inbox/counts'; // GET

  // ── installments ──
  static const installments = '/installments'; // GET
  static const installmentsBulkAssign = '/installments/bulk-assign'; // POST
  static String installmentsPaymentsByPaymentIdReverse(Object paymentId) =>
      '/installments/payments/$paymentId/reverse'; // POST
  static const installmentsSettings = '/installments/settings'; // GET/PUT
  static String installmentsById(Object id) => '/installments/$id'; // PATCH
  static String installmentsByIdFollowup(Object id) =>
      '/installments/$id/followup'; // POST
  static String installmentsByIdPay(Object id) =>
      '/installments/$id/pay'; // POST
  static String installmentsByIdWaive(Object id) =>
      '/installments/$id/waive'; // POST

  // ── lead-assignment-rules ──
  static const leadAssignmentRules = '/lead-assignment-rules'; // GET/POST
  static const leadAssignmentRulesRouting =
      '/lead-assignment-rules/routing'; // GET/POST
  static String leadAssignmentRulesRoutingById(Object id) =>
      '/lead-assignment-rules/routing/$id'; // DELETE/PUT
  static const leadAssignmentRulesRunNow =
      '/lead-assignment-rules/run-now'; // POST
  static const leadAssignmentRulesRuns = '/lead-assignment-rules/runs'; // GET
  static const leadAssignmentRulesSheet =
      '/lead-assignment-rules/sheet'; // GET/PUT
  static const leadAssignmentRulesSources =
      '/lead-assignment-rules/sources'; // GET/PUT
  static const leadAssignmentRulesSourcesAccounts =
      '/lead-assignment-rules/sources/accounts'; // PUT
  static const leadAssignmentRulesSourcesCampaigns =
      '/lead-assignment-rules/sources/campaigns'; // GET/PUT
  static const leadAssignmentRulesSourcesCampaignsBulk =
      '/lead-assignment-rules/sources/campaigns/bulk'; // PUT
  static String leadAssignmentRulesStaffByStaffLimits(Object staff) =>
      '/lead-assignment-rules/staff/$staff/limits'; // PATCH

  // ── lead-assignments ──
  static const leadAssignments = '/lead-assignments'; // GET/POST
  static const leadAssignmentsStats = '/lead-assignments/stats'; // GET
  static String leadAssignmentsById(Object id) =>
      '/lead-assignments/$id'; // GET/PUT
  static String leadAssignmentsByIdAccept(Object id) =>
      '/lead-assignments/$id/accept'; // POST
  static String leadAssignmentsByIdComplete(Object id) =>
      '/lead-assignments/$id/complete'; // POST
  static String leadAssignmentsByIdDecline(Object id) =>
      '/lead-assignments/$id/decline'; // POST
  static String leadAssignmentsByIdRestore(Object id) =>
      '/lead-assignments/$id/restore'; // POST
  static String leadAssignmentsByIdTransfer(Object id) =>
      '/lead-assignments/$id/transfer'; // POST

  // ── lead-categories ──
  static const leadCategories = '/lead-categories'; // GET/POST
  static const leadCategoriesAssign = '/lead-categories/assign'; // POST
  static const leadCategoriesReorder = '/lead-categories/reorder'; // POST
  static const leadCategoriesSyncFromNodes =
      '/lead-categories/sync-from-nodes'; // POST
  static String leadCategoriesByCategory(Object category) =>
      '/lead-categories/$category'; // DELETE/GET/PUT
  static String leadCategoriesByCategoryAssignLeads(Object category) =>
      '/lead-categories/$category/assign-leads'; // POST
  static String leadCategoriesByCategoryContacts(Object category) =>
      '/lead-categories/$category/contacts'; // GET/POST
  static String leadCategoriesByCategoryContactsByContact(
    Object category,
    Object contact,
  ) => '/lead-categories/$category/contacts/$contact'; // DELETE
  static String leadCategoriesByCategoryFlowHits(Object category) =>
      '/lead-categories/$category/flow-hits'; // GET
  static String leadCategoriesByCategoryFlowHitsConvert(Object category) =>
      '/lead-categories/$category/flow-hits/convert'; // POST

  // ── leads ──
  static const leads = '/leads'; // GET/POST
  static const leadsAnalytics = '/leads/analytics'; // GET
  static const leadsApiTokens = '/leads/api-tokens'; // GET/POST
  static const leadsApiTokensLeads = '/leads/api-tokens/leads'; // GET
  static String leadsApiTokensById(Object id) =>
      '/leads/api-tokens/$id'; // DELETE/PATCH
  static String leadsApiTokensByIdLogs(Object id) =>
      '/leads/api-tokens/$id/logs'; // GET
  static String leadsApiTokensByIdRegenerate(Object id) =>
      '/leads/api-tokens/$id/regenerate'; // POST
  static const leadsAutoAssign = '/leads/auto-assign'; // POST
  static const leadsBulkAssign = '/leads/bulk-assign'; // POST
  static const leadsBulkDelete = '/leads/bulk-delete'; // POST
  static const leadsBulkReassign = '/leads/bulk-reassign'; // POST
  static const leadsBulkStatus = '/leads/bulk-status'; // POST
  static const leadsCallLogs = '/leads/call-logs'; // GET
  static const leadsCallSync = '/leads/call-sync'; // POST
  static const leadsDashboard = '/leads/dashboard'; // GET
  static const leadsDeleted = '/leads/deleted'; // GET
  static const leadsDeletedPurge = '/leads/deleted/purge'; // POST
  static const leadsDeletedRestore = '/leads/deleted/restore'; // POST
  static String leadsDeletedById(Object id) => '/leads/deleted/$id'; // GET
  static const leadsExport = '/leads/export'; // GET
  static const leadsFollowUpCover = '/leads/follow-up-cover'; // GET
  static const leadsFollowUpCoverSwitch =
      '/leads/follow-up-cover/switch'; // POST
  static const leadsHandOver = '/leads/hand-over'; // POST
  static const leadsHeld = '/leads/held'; // GET
  static const leadsHeldDiscard = '/leads/held/discard'; // POST
  static const leadsHeldMove = '/leads/held/move'; // POST
  static const leadsImport = '/leads/import'; // POST
  static const leadsImportSample = '/leads/import/sample'; // GET
  static const leadsLogs = '/leads/logs'; // GET
  static const leadsOrigins = '/leads/origins'; // GET
  static const leadsPriorities = '/leads/priorities'; // GET/POST
  static const leadsPrioritiesOrder = '/leads/priorities/order'; // PUT
  static String leadsPrioritiesById(Object id) =>
      '/leads/priorities/$id'; // DELETE/PATCH
  static const leadsQuickMessages = '/leads/quick-messages'; // GET/POST
  static String leadsQuickMessagesById(Object id) =>
      '/leads/quick-messages/$id'; // DELETE/PUT
  static const leadsRebalance = '/leads/rebalance'; // POST
  static const leadsRecall = '/leads/recall'; // POST
  static const leadsRecipients = '/leads/recipients'; // GET
  static const leadsReport = '/leads/report'; // GET
  static const leadsReportsCampaigns = '/leads/reports/campaigns'; // GET
  static const leadsReportsChannels = '/leads/reports/channels'; // GET
  static const leadsReportsDeleted = '/leads/reports/deleted'; // GET
  static const leadsReportsDiscipline = '/leads/reports/discipline'; // GET
  static const leadsReportsFunnel = '/leads/reports/funnel'; // GET
  static const leadsReportsLostReasons = '/leads/reports/lost-reasons'; // GET
  static const leadsReportsPerformance = '/leads/reports/performance'; // GET
  static const leadsReportsRejected = '/leads/reports/rejected'; // GET
  static const leadsReportsScheduled = '/leads/reports/scheduled'; // GET
  static const leadsReportsSourceRevenue =
      '/leads/reports/source-revenue'; // GET
  static const leadsReportsSources = '/leads/reports/sources'; // GET
  static const leadsReportsStaff = '/leads/reports/staff'; // GET
  static const leadsReportsSummary = '/leads/reports/summary'; // GET
  static const leadsReportsTrends = '/leads/reports/trends'; // GET
  static const leadsReportsVerification = '/leads/reports/verification'; // GET
  static const leadsSavedReports = '/leads/saved-reports'; // GET/POST
  static String leadsSavedReportsById(Object id) =>
      '/leads/saved-reports/$id'; // DELETE/PATCH
  static const leadsSidebarCounts = '/leads/sidebar-counts'; // GET
  static const leadsSources = '/leads/sources'; // GET
  static const leadsStaffOverview = '/leads/staff-overview'; // GET
  static const leadsStaffOverviewSummary =
      '/leads/staff-overview/summary'; // GET
  static String leadsStaffOverviewByStaff(Object staff) =>
      '/leads/staff-overview/$staff'; // GET
  static String leadsStaffOverviewByStaffWork(Object staff) =>
      '/leads/staff-overview/$staff/work'; // GET
  static const leadsStages = '/leads/stages'; // GET/POST
  static const leadsStagesOrder = '/leads/stages/order'; // PUT
  static String leadsStagesById(Object id) =>
      '/leads/stages/$id'; // DELETE/PATCH
  static const leadsSummary = '/leads/summary'; // GET
  static const leadsSwitchRequests = '/leads/switch-requests'; // GET/POST
  static String leadsSwitchRequestsById(Object id) =>
      '/leads/switch-requests/$id'; // DELETE
  static String leadsSwitchRequestsByIdReview(Object id) =>
      '/leads/switch-requests/$id/review'; // POST
  static const leadsVerification = '/leads/verification'; // GET
  static const leadsVerificationApprove = '/leads/verification/approve'; // POST
  static const leadsVerificationReject = '/leads/verification/reject'; // POST
  static const leadsVerificationRevoke = '/leads/verification/revoke'; // POST
  static const leadsVisitsRoute = '/leads/visits/route'; // GET
  static String leadsByLead(Object lead) => '/leads/$lead'; // DELETE/GET/PUT
  static String leadsByLeadActivities(Object lead) =>
      '/leads/$lead/activities'; // GET/POST
  static String leadsByLeadAssign(Object lead) => '/leads/$lead/assign'; // POST
  static String leadsByLeadCampaigns(Object lead) =>
      '/leads/$lead/campaigns'; // GET
  static String leadsByLeadCategories(Object lead) =>
      '/leads/$lead/categories'; // PUT
  static String leadsByLeadChats(Object lead) => '/leads/$lead/chats'; // GET
  static String leadsByLeadClaim(Object lead) => '/leads/$lead/claim'; // POST
  static String leadsByLeadCost(Object lead) => '/leads/$lead/cost'; // PUT
  static String leadsByLeadCrmSync(Object lead) =>
      '/leads/$lead/crm-sync'; // POST
  static String leadsByLeadEvents(Object lead) => '/leads/$lead/events'; // GET
  static String leadsByLeadInstallments(Object lead) =>
      '/leads/$lead/installments'; // GET
  static String leadsByLeadInstallmentsPlan(Object lead) =>
      '/leads/$lead/installments/plan'; // POST
  static String leadsByLeadNotes(Object lead) =>
      '/leads/$lead/notes'; // GET/POST
  static String leadsByLeadNotesByEvent(Object lead, Object event) =>
      '/leads/$lead/notes/$event'; // DELETE
  static String leadsByLeadReferrer(Object lead) =>
      '/leads/$lead/referrer'; // PUT
  static String leadsByLeadStar(Object lead) => '/leads/$lead/star'; // PUT
  static String leadsByLeadVisits(Object lead) => '/leads/$lead/visits'; // POST
  static String leadsByLeadVoiceNotes(Object lead) =>
      '/leads/$lead/voice-notes'; // POST
  static String leadsByLeadVoiceNotesByEvent(Object lead, Object event) =>
      '/leads/$lead/voice-notes/$event'; // GET
  static String leadsByLeadWaChat(Object lead) => '/leads/$lead/wa-chat'; // GET
  static String leadsByLeadWaChatSend(Object lead) =>
      '/leads/$lead/wa-chat/send'; // POST
  static String leadsByLeadWaChatSendMedia(Object lead) =>
      '/leads/$lead/wa-chat/send-media'; // POST multipart: a photo / video / file / voice note
  static String leadsByLeadWaChatReact(Object lead) =>
      '/leads/$lead/wa-chat/react'; // POST
  static String leadsByLeadWaChatMedia(Object lead) =>
      '/leads/$lead/wa-chat/media'; // GET the real file of one message

  // ── listings ──
  static const listings = '/listings'; // GET/POST
  static const listingsExport = '/listings/export'; // GET
  static const listingsImport = '/listings/import'; // POST
  static const listingsImportColumns = '/listings/import-columns'; // GET
  static const listingsImportTemplate = '/listings/import-template'; // GET
  static const listingsMatch = '/listings/match'; // POST
  static const listingsTemplates = '/listings/templates'; // GET/POST
  static String listingsById(Object id) => '/listings/$id'; // DELETE/GET/PUT

  // ── meta-ads ──
  static const metaAdsAccounts = '/meta-ads/accounts'; // GET/POST
  static const metaAdsAccountsConnectSelected =
      '/meta-ads/accounts/connect-selected'; // POST
  static const metaAdsAccountsDiscover = '/meta-ads/accounts/discover'; // POST
  static String metaAdsAccountsById(Object id) =>
      '/meta-ads/accounts/$id'; // DELETE/PUT
  static String metaAdsAccountsByIdSetDefault(Object id) =>
      '/meta-ads/accounts/$id/set-default'; // POST
  static String metaAdsAccountsByIdVerify(Object id) =>
      '/meta-ads/accounts/$id/verify'; // GET
  static String metaAdsAdAccountsByAccountIdCampaignsImport(Object accountId) =>
      '/meta-ads/ad-accounts/$accountId/campaigns/import'; // POST
  static String metaAdsAdsById(Object id) => '/meta-ads/ads/$id'; // DELETE
  static String metaAdsAdsByIdStatus(Object id) =>
      '/meta-ads/ads/$id/status'; // PATCH
  static String metaAdsAdsByIdSyncReview(Object id) =>
      '/meta-ads/ads/$id/sync-review'; // POST
  static String metaAdsAdsetsById(Object id) =>
      '/meta-ads/adsets/$id'; // DELETE/PUT
  static String metaAdsAdsetsByIdDuplicate(Object id) =>
      '/meta-ads/adsets/$id/duplicate'; // POST
  static String metaAdsAdsetsByIdStatus(Object id) =>
      '/meta-ads/adsets/$id/status'; // PATCH
  static String metaAdsAdsetsBySidAds(Object sid) =>
      '/meta-ads/adsets/$sid/ads'; // GET/POST
  static const metaAdsAiBuild = '/meta-ads/ai/build'; // POST
  static const metaAdsAiPlan = '/meta-ads/ai/plan'; // POST
  static const metaAdsAiStatus = '/meta-ads/ai/status'; // GET
  static const metaAdsAudienceSets = '/meta-ads/audience-sets'; // GET/POST
  static const metaAdsAudienceSetsEstimateReach =
      '/meta-ads/audience-sets/estimate-reach'; // POST
  static String metaAdsAudienceSetsFromAdsetByAdSetId(Object adSetId) =>
      '/meta-ads/audience-sets/from-adset/$adSetId'; // POST
  static String metaAdsAudienceSetsFromTemplateByTemplateId(
    Object templateId,
  ) => '/meta-ads/audience-sets/from-template/$templateId'; // POST
  static const metaAdsAudienceSetsTargetingSearch =
      '/meta-ads/audience-sets/targeting-search'; // GET
  static String metaAdsAudienceSetsById(Object id) =>
      '/meta-ads/audience-sets/$id'; // DELETE/GET/PUT
  static String metaAdsAudienceSetsByIdDuplicate(Object id) =>
      '/meta-ads/audience-sets/$id/duplicate'; // POST
  static const metaAdsAudienceTemplates = '/meta-ads/audience-templates'; // GET
  static const metaAdsCampaigns = '/meta-ads/campaigns'; // GET/POST
  static String metaAdsCampaignsByCidAdsets(Object cid) =>
      '/meta-ads/campaigns/$cid/adsets'; // GET/POST
  static String metaAdsCampaignsById(Object id) =>
      '/meta-ads/campaigns/$id'; // DELETE/GET/PUT
  static String metaAdsCampaignsByIdDuplicate(Object id) =>
      '/meta-ads/campaigns/$id/duplicate'; // POST
  static String metaAdsCampaignsByIdStatus(Object id) =>
      '/meta-ads/campaigns/$id/status'; // PATCH
  static const metaAdsCreatives = '/meta-ads/creatives'; // GET/POST
  static String metaAdsCreativesById(Object id) =>
      '/meta-ads/creatives/$id'; // DELETE/GET
  static const metaAdsDashboard = '/meta-ads/dashboard'; // GET
  static String metaAdsInsightsCampaignById(Object id) =>
      '/meta-ads/insights/campaign/$id'; // GET
  static const metaAdsInsightsOverview = '/meta-ads/insights/overview'; // GET
  static String metaAdsInsightsSyncByCampaignId(Object campaignId) =>
      '/meta-ads/insights/sync/$campaignId'; // POST
  static const metaAdsLeadForms = '/meta-ads/lead-forms'; // GET/POST
  static const metaAdsLeadFormsSync = '/meta-ads/lead-forms/sync'; // POST
  static String metaAdsLeadFormsByFormIdSyncLeads(Object formId) =>
      '/meta-ads/lead-forms/$formId/sync-leads'; // POST
  static const metaAdsLeads = '/meta-ads/leads'; // GET
  static const metaAdsMcp = '/meta-ads/mcp'; // POST
  static const metaAdsMedia = '/meta-ads/media'; // GET
  static const metaAdsMediaUploadImage = '/meta-ads/media/upload-image'; // POST
  static const metaAdsMediaUploadVideo = '/meta-ads/media/upload-video'; // POST
  static String metaAdsMediaById(Object id) => '/meta-ads/media/$id'; // DELETE

  // ── sales ──
  static const salesDashboard = '/sales/dashboard'; // GET
  static const salesFeed = '/sales/feed'; // GET

  // ── survey-forms ──
  static const surveyForms = '/survey-forms'; // GET/POST
  static const surveyFormsSeedSamples = '/survey-forms/seed-samples'; // POST
  static String surveyFormsById(Object id) =>
      '/survey-forms/$id'; // DELETE/GET/PUT
  static String surveyFormsByIdAnalytics(Object id) =>
      '/survey-forms/$id/analytics'; // GET
  static String surveyFormsByIdDuplicate(Object id) =>
      '/survey-forms/$id/duplicate'; // POST
  static String surveyFormsByIdPublishFlow(Object id) =>
      '/survey-forms/$id/publish-flow'; // POST
  static String surveyFormsByIdResponses(Object id) =>
      '/survey-forms/$id/responses'; // GET
  static String surveyFormsByIdResponsesExport(Object id) =>
      '/survey-forms/$id/responses/export'; // GET
  static String surveyFormsByIdResponsesToLabel(Object id) =>
      '/survey-forms/$id/responses/to-label'; // POST
  static String surveyFormsByIdResponsesToLeads(Object id) =>
      '/survey-forms/$id/responses/to-leads'; // POST

  // ── tasks ──
  static const tasks = '/tasks'; // GET/POST
  static const tasksBulk = '/tasks/bulk'; // POST
  static const tasksCalendarEvents = '/tasks/calendar-events'; // GET/POST
  static String tasksCalendarEventsById(Object id) =>
      '/tasks/calendar-events/$id'; // DELETE/PATCH
  static String tasksCalendarEventsByIdComplete(Object id) =>
      '/tasks/calendar-events/$id/complete'; // POST
  static String tasksCalendarEventsByIdNoShow(Object id) =>
      '/tasks/calendar-events/$id/no-show'; // POST
  static const tasksDashboard = '/tasks/dashboard'; // GET
  static String tasksById(Object id) => '/tasks/$id'; // DELETE/PATCH
  static String tasksByIdToggle(Object id) => '/tasks/$id/toggle'; // POST
}
