/// `/api/v1/app/*` paths for the wa chat area (generated from the backend's route list; the base URL already ends in `/app`).
class WaChatRoutes {
  WaChatRoutes._();

  // ── blacklist ──
  static const blacklist = '/blacklist'; // GET/POST
  static const blacklistCheck = '/blacklist/check'; // GET
  static const blacklistImport = '/blacklist/import'; // POST
  static String blacklistById(Object id) => '/blacklist/$id'; // DELETE

  // ── chat-channels ──
  static const chatChannelsMine = '/chat-channels/mine'; // GET
  static const chatChannelsWaChat = '/chat-channels/wa-chat'; // GET

  // ── labels ──
  static const labels = '/labels'; // GET/POST
  static String labelsByLabel(Object label) =>
      '/labels/$label'; // DELETE/GET/PUT
  static String labelsByLabelContacts(Object label) =>
      '/labels/$label/contacts'; // POST
  static String labelsByLabelContactsRemove(Object label) =>
      '/labels/$label/contacts/remove'; // POST

  // ── media-library ──
  static const mediaLibrary = '/media-library'; // GET
  static const mediaLibraryBulkCopy = '/media-library/bulk/copy'; // POST
  static const mediaLibraryBulkDelete = '/media-library/bulk/delete'; // POST
  static const mediaLibraryBulkMove = '/media-library/bulk/move'; // POST
  static const mediaLibraryFolders = '/media-library/folders'; // GET/POST
  static String mediaLibraryFoldersById(Object id) =>
      '/media-library/folders/$id'; // DELETE/PATCH
  static const mediaLibraryUpload = '/media-library/upload'; // POST
  static String mediaLibraryById(Object id) => '/media-library/$id'; // DELETE
  static String mediaLibraryByIdCopy(Object id) =>
      '/media-library/$id/copy'; // POST
  static String mediaLibraryByIdMove(Object id) =>
      '/media-library/$id/move'; // PATCH
  static String mediaLibraryByIdRename(Object id) =>
      '/media-library/$id/rename'; // PATCH

  // ── message-logs ──
  static const messageLogs = '/message-logs'; // GET
  static const messageLogsStats = '/message-logs/stats'; // GET
  static String messageLogsByLog(Object log) => '/message-logs/$log'; // GET

  // ── message-sender ──
  static const messageSender = '/message-sender'; // GET/POST
  static const messageSenderJobs = '/message-sender/jobs'; // POST
  static const messageSenderLimits = '/message-sender/limits'; // GET
  static const messageSenderStats = '/message-sender/stats'; // GET
  static const messageSenderTestSend = '/message-sender/test-send'; // POST
  static String messageSenderById(Object id) =>
      '/message-sender/$id'; // DELETE/GET
  static String messageSenderByIdLaunch(Object id) =>
      '/message-sender/$id/launch'; // POST
  static String messageSenderByIdPause(Object id) =>
      '/message-sender/$id/pause'; // POST
  static String messageSenderByIdResendFailed(Object id) =>
      '/message-sender/$id/resend-failed'; // POST
  static String messageSenderByIdResume(Object id) =>
      '/message-sender/$id/resume'; // POST
  static String messageSenderByIdStop(Object id) =>
      '/message-sender/$id/stop'; // POST

  // ── meta-ai ──
  static const metaAiAnalyses = '/meta-ai/analyses'; // GET
  static String metaAiAnalysesByContactId(Object contactId) =>
      '/meta-ai/analyses/$contactId'; // GET
  static String metaAiAnalyzeNowByContactId(Object contactId) =>
      '/meta-ai/analyze-now/$contactId'; // POST
  static const metaAiConfig = '/meta-ai/config'; // GET/POST
  static const metaAiConversionEvents = '/meta-ai/conversion-events'; // GET
  static const metaAiHotLeadAlerts = '/meta-ai/hot-lead-alerts'; // GET
  static const metaAiLeadScores = '/meta-ai/lead-scores'; // GET
  static const metaAiStats = '/meta-ai/stats'; // GET
  static const metaAiTestAnalysis = '/meta-ai/test-analysis'; // POST

  // ── otp-service ──
  static const otpService = '/otp-service'; // GET/POST
  static const otpServiceConfigs = '/otp-service/configs'; // GET/POST
  static String otpServiceConfigsById(Object id) =>
      '/otp-service/configs/$id'; // DELETE/PATCH
  static String otpServiceConfigsByIdStats(Object id) =>
      '/otp-service/configs/$id/stats'; // GET
  static const otpServiceInvoiceShare = '/otp-service/invoice-share'; // POST
  static const otpServiceLogs = '/otp-service/logs'; // GET
  static const otpServicePrebuiltTemplates =
      '/otp-service/prebuilt-templates'; // GET
  static const otpServiceResetToken = '/otp-service/reset-token'; // POST
  static const otpServiceSessions = '/otp-service/sessions'; // GET
  static const otpServiceSigningSecret = '/otp-service/signing-secret'; // POST
  static const otpServiceStopToken = '/otp-service/stop-token'; // POST
  static const otpServiceTestSend = '/otp-service/test-send'; // POST
  static const otpServiceUtilitySend = '/otp-service/utility-send'; // POST

  // ── otp ──
  static const otpSend = '/otp/send'; // POST
  static const otpVerify = '/otp/verify'; // POST

  // ── phone-numbers ──
  static const phoneNumbers = '/phone-numbers'; // GET/POST
  static const phoneNumbersEmbeddedSignup =
      '/phone-numbers/embedded-signup'; // POST
  static String phoneNumbersById(Object id) =>
      '/phone-numbers/$id'; // DELETE/PUT
  static String phoneNumbersByIdSetDefault(Object id) =>
      '/phone-numbers/$id/set-default'; // POST
  static String phoneNumbersByIdVerify(Object id) =>
      '/phone-numbers/$id/verify'; // POST

  // ── portal-assistant ──
  static const portalAssistantAsk = '/portal-assistant/ask'; // POST
  static const portalAssistantStatus = '/portal-assistant/status'; // GET

  // ── wa-agent ──
  static const waAgentAiSchedule = '/wa-agent/ai-schedule'; // GET
  static String waAgentAiScheduleInstagramByAccountId(Object accountId) =>
      '/wa-agent/ai-schedule/instagram/$accountId'; // PATCH
  static String waAgentAiScheduleWaBySessionId(Object sessionId) =>
      '/wa-agent/ai-schedule/wa/$sessionId'; // PATCH
  static const waAgentAiSettings = '/wa-agent/ai-settings'; // GET
  static const waAgentAsk = '/wa-agent/ask'; // POST
  static const waAgentAutomations = '/wa-agent/automations'; // GET/POST
  static const waAgentAutomationsAiStatus =
      '/wa-agent/automations/ai-status'; // GET
  static const waAgentAutomationsLogs = '/wa-agent/automations/logs'; // GET
  static String waAgentAutomationsById(Object id) =>
      '/wa-agent/automations/$id'; // DELETE/GET/PATCH
  static String waAgentAutomationsByIdToggle(Object id) =>
      '/wa-agent/automations/$id/toggle'; // POST
  static const waAgentAvailableModels = '/wa-agent/available-models'; // GET
  static const waAgentConfig = '/wa-agent/config'; // POST
  static const waAgentDashboard = '/wa-agent/dashboard'; // GET
  static const waAgentKnowledgeBase = '/wa-agent/knowledge-base'; // GET/POST
  static const waAgentKnowledgeBaseSyncCatalog =
      '/wa-agent/knowledge-base/sync-catalog'; // POST
  static const waAgentKnowledgeBaseSyncCompanyDetails =
      '/wa-agent/knowledge-base/sync-company-details'; // POST
  static const waAgentKnowledgeBaseSyncFlowBuilder =
      '/wa-agent/knowledge-base/sync-flow-builder'; // POST
  static const waAgentKnowledgeBaseUpload =
      '/wa-agent/knowledge-base/upload'; // POST
  static String waAgentKnowledgeBaseById(Object id) =>
      '/wa-agent/knowledge-base/$id'; // DELETE/GET/PATCH
  static String waAgentKnowledgeBaseByIdReprocess(Object id) =>
      '/wa-agent/knowledge-base/$id/reprocess'; // POST
  static const waAgentPipelines = '/wa-agent/pipelines'; // GET/POST
  static String waAgentPipelinesById(Object id) =>
      '/wa-agent/pipelines/$id'; // DELETE/GET/PATCH
  static String waAgentPipelinesByIdRun(Object id) =>
      '/wa-agent/pipelines/$id/run'; // POST
  static String waAgentPipelinesByIdRuns(Object id) =>
      '/wa-agent/pipelines/$id/runs'; // GET
  static const waAgentPlaybook = '/wa-agent/playbook'; // GET/POST
  static String waAgentPlaybookById(Object id) =>
      '/wa-agent/playbook/$id'; // DELETE/PATCH
  static String waAgentPlaybookByIdToggle(Object id) =>
      '/wa-agent/playbook/$id/toggle'; // POST
  static const waAgentSessions = '/wa-agent/sessions'; // GET
  static String waAgentSessionsById(Object id) =>
      '/wa-agent/sessions/$id'; // GET
  static String waAgentSessionsByIdClose(Object id) =>
      '/wa-agent/sessions/$id/close'; // POST
  static String waAgentSessionsByIdTransfer(Object id) =>
      '/wa-agent/sessions/$id/transfer'; // POST
  static const waAgentStats = '/wa-agent/stats'; // GET
  static const waAgentVoiceTest = '/wa-agent/voice-test'; // POST

  // ── wa-chat-templates ──
  static const waChatTemplates = '/wa-chat-templates'; // GET/POST
  static String waChatTemplatesById(Object id) =>
      '/wa-chat-templates/$id'; // DELETE/GET/PATCH

  // ── wa-chat ──
  static const waChatAnalytics = '/wa-chat/analytics'; // GET
  static const waChatDashboard = '/wa-chat/dashboard'; // GET

  // ── wa-cloud ──
  static const waCloudApiServiceInvoiceShare =
      '/wa-cloud/api-service/invoice-share'; // POST
  static const waCloudApiServiceUtilitySend =
      '/wa-cloud/api-service/utility-send'; // POST
  static const waCloudAutomations = '/wa-cloud/automations'; // GET/POST
  static const waCloudAutomationsLogs = '/wa-cloud/automations/logs'; // GET
  static const waCloudAutomationsSeedSamples =
      '/wa-cloud/automations/seed-samples'; // POST
  static String waCloudAutomationsById(Object id) =>
      '/wa-cloud/automations/$id'; // DELETE/GET/PATCH
  static String waCloudAutomationsByIdToggle(Object id) =>
      '/wa-cloud/automations/$id/toggle'; // POST
  static const waCloudInboxAnalytics = '/wa-cloud/inbox-analytics'; // GET
  static const waCloudInboxAnalyticsAgents =
      '/wa-cloud/inbox-analytics/agents'; // GET
  static const waCloudOtpService = '/wa-cloud/otp-service'; // GET/POST
  static const waCloudOtpServiceConfigs =
      '/wa-cloud/otp-service/configs'; // GET/POST
  static String waCloudOtpServiceConfigsById(Object id) =>
      '/wa-cloud/otp-service/configs/$id'; // DELETE/PATCH
  static String waCloudOtpServiceConfigsByIdDeleteHeaderMedia(Object id) =>
      '/wa-cloud/otp-service/configs/$id/delete-header-media'; // DELETE
  static String waCloudOtpServiceConfigsByIdStats(Object id) =>
      '/wa-cloud/otp-service/configs/$id/stats'; // GET
  static String waCloudOtpServiceConfigsByIdSubmit(Object id) =>
      '/wa-cloud/otp-service/configs/$id/submit'; // POST
  static String waCloudOtpServiceConfigsByIdSync(Object id) =>
      '/wa-cloud/otp-service/configs/$id/sync'; // POST
  static String waCloudOtpServiceConfigsByIdUploadHeaderMedia(Object id) =>
      '/wa-cloud/otp-service/configs/$id/upload-header-media'; // POST
  static const waCloudOtpServiceLogs = '/wa-cloud/otp-service/logs'; // GET
  static const waCloudOtpServicePrebuiltTemplates =
      '/wa-cloud/otp-service/prebuilt-templates'; // GET
  static const waCloudOtpServiceResetToken =
      '/wa-cloud/otp-service/reset-token'; // POST
  static const waCloudOtpServiceStopToken =
      '/wa-cloud/otp-service/stop-token'; // POST
  static const waCloudOtpServiceTestSend =
      '/wa-cloud/otp-service/test-send'; // POST
  static const waCloudOtpResend = '/wa-cloud/otp/resend'; // POST
  static const waCloudOtpSend = '/wa-cloud/otp/send'; // POST
  static const waCloudOtpVerify = '/wa-cloud/otp/verify'; // POST
  static const waCloudReplyRoutes = '/wa-cloud/reply-routes'; // GET/POST
  static const waCloudReplyRoutesAnalytics =
      '/wa-cloud/reply-routes/analytics'; // GET
  static const waCloudReplyRoutesOptions =
      '/wa-cloud/reply-routes/options'; // GET
  static const waCloudReplyRoutesSeedSamples =
      '/wa-cloud/reply-routes/seed-samples'; // POST
  static String waCloudReplyRoutesById(Object id) =>
      '/wa-cloud/reply-routes/$id'; // DELETE/PATCH
  static String waCloudReplyRoutesByIdToggle(Object id) =>
      '/wa-cloud/reply-routes/$id/toggle'; // POST

  // ── wa-export ──
  static const waExport = '/wa-export'; // GET
  static const waExportChats = '/wa-export/chats'; // POST
  static const waExportContacts = '/wa-export/contacts'; // POST
  static const waExportGroups = '/wa-export/groups'; // POST
  static String waExportById(Object id) => '/wa-export/$id'; // DELETE
  static String waExportByIdDownload(Object id) =>
      '/wa-export/$id/download'; // GET

  // ── waha ──
  static const wahaAudit = '/waha/audit'; // GET
  static const wahaGroupDescription = '/waha/group/description'; // PUT
  static const wahaGroupInfo = '/waha/group/info'; // GET
  static const wahaGroupInviteCode = '/waha/group/invite-code'; // GET
  static const wahaGroupInviteCodeRevoke =
      '/waha/group/invite-code/revoke'; // POST
  static const wahaGroupLeave = '/waha/group/leave'; // POST
  static const wahaGroupMembershipRequests =
      '/waha/group/membership-requests'; // GET
  static const wahaGroupMembershipRequestsApprove =
      '/waha/group/membership-requests/approve'; // POST
  static const wahaGroupMembershipRequestsReject =
      '/waha/group/membership-requests/reject'; // POST
  static const wahaGroupParticipants = '/waha/group/participants'; // GET
  static const wahaGroupParticipantsAdd =
      '/waha/group/participants/add'; // POST
  static const wahaGroupParticipantsDemote =
      '/waha/group/participants/demote'; // POST
  static const wahaGroupParticipantsPromote =
      '/waha/group/participants/promote'; // POST
  static const wahaGroupParticipantsRemove =
      '/waha/group/participants/remove'; // DELETE
  static const wahaGroupPicture = '/waha/group/picture'; // DELETE/GET
  static const wahaGroupSettings = '/waha/group/settings'; // GET/PUT
  static const wahaGroupSubject = '/waha/group/subject'; // PUT
  static const wahaGroups = '/waha/groups'; // GET/POST
  static const wahaGroupsJoin = '/waha/groups/join'; // POST
  static const wahaGroupsJoinInfo = '/waha/groups/join-info'; // GET
  static const wahaMessageDelivery = '/waha/message-delivery'; // POST
  static const wahaSessions = '/waha/sessions'; // GET/POST
  static const wahaSessionsHealth = '/waha/sessions/health'; // GET
  static const wahaSessionsLimits = '/waha/sessions/limits'; // GET
  static String wahaSessionsById(Object id) =>
      '/waha/sessions/$id'; // DELETE/GET/PATCH
  static String wahaSessionsByIdContacts(Object id) =>
      '/waha/sessions/$id/contacts'; // GET
  static String wahaSessionsByIdContactsCheckByNumber(
    Object id,
    Object number,
  ) => '/waha/sessions/$id/contacts/check/$number'; // GET
  static String wahaSessionsByIdContactsSync(Object id) =>
      '/waha/sessions/$id/contacts/sync'; // POST
  static String wahaSessionsByIdContactsByContactIdBlock(
    Object id,
    Object contactId,
  ) => '/waha/sessions/$id/contacts/$contactId/block'; // DELETE/POST
  static String wahaSessionsByIdContactsByContactIdProfilePicture(
    Object id,
    Object contactId,
  ) => '/waha/sessions/$id/contacts/$contactId/profile-picture'; // GET
  static String wahaSessionsByIdContactsByContactIdSync(
    Object id,
    Object contactId,
  ) => '/waha/sessions/$id/contacts/$contactId/sync'; // POST
  static String wahaSessionsByIdForceKill(Object id) =>
      '/waha/sessions/$id/force-kill'; // POST
  static String wahaSessionsByIdLabels(Object id) =>
      '/waha/sessions/$id/labels'; // GET
  static String wahaSessionsByIdLabelsSync(Object id) =>
      '/waha/sessions/$id/labels/sync'; // POST
  static String wahaSessionsByIdLogout(Object id) =>
      '/waha/sessions/$id/logout'; // POST
  static String wahaSessionsByIdPairingCode(Object id) =>
      '/waha/sessions/$id/pairing-code'; // POST
  static String wahaSessionsByIdQr(Object id) => '/waha/sessions/$id/qr'; // GET
  static String wahaSessionsByIdStart(Object id) =>
      '/waha/sessions/$id/start'; // POST
  static String wahaSessionsByIdStop(Object id) =>
      '/waha/sessions/$id/stop'; // POST
  static const wahaToken = '/waha/token'; // GET
  static const wahaTokenReconnect = '/waha/token/reconnect'; // POST
  static const wahaTopics = '/waha/topics'; // GET
  static const wahaTopicsSettings = '/waha/topics/settings'; // GET/PUT
  static String wahaTopicsById(Object id) => '/waha/topics/$id'; // PUT
  static const wahaWebhooks = '/waha/webhooks'; // GET/POST
  static String wahaWebhooksById(Object id) =>
      '/waha/webhooks/$id'; // DELETE/PATCH
  static String wahaWebhooksByIdTest(Object id) =>
      '/waha/webhooks/$id/test'; // POST
}
