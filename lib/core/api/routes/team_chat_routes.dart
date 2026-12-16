/// `/api/v1/app/*` paths for the team chat area (generated from the backend's route list; the base URL already ends in `/app`).
class TeamChatRoutes {
  TeamChatRoutes._();

  // ── team-chat ──
  static const teamChatAdminChats = '/team-chat/admin/chats'; // GET
  static String teamChatAdminChatsById(Object id) =>
      '/team-chat/admin/chats/$id'; // DELETE
  static String teamChatAdminChatsByIdMessages(Object id) =>
      '/team-chat/admin/chats/$id/messages'; // GET
  static const teamChatAdminGroups = '/team-chat/admin/groups'; // GET
  static String teamChatAdminGroupsById(Object id) =>
      '/team-chat/admin/groups/$id'; // DELETE/GET
  static String teamChatAdminGroupsByIdMembersByUserId(
    Object id,
    Object userId,
  ) => '/team-chat/admin/groups/$id/members/$userId'; // DELETE
  static const teamChatAdminReports = '/team-chat/admin/reports'; // GET
  static String teamChatAdminReportsByIdResolve(Object id) =>
      '/team-chat/admin/reports/$id/resolve'; // POST
  static const teamChatAdminStorage = '/team-chat/admin/storage'; // GET
  static const teamChatChats = '/team-chat/chats'; // GET/POST
  static String teamChatChatsById(Object id) =>
      '/team-chat/chats/$id'; // DELETE/GET/PATCH
  static String teamChatChatsByIdAvatar(Object id) =>
      '/team-chat/chats/$id/avatar'; // POST
  static String teamChatChatsByIdClear(Object id) =>
      '/team-chat/chats/$id/clear'; // POST
  static String teamChatChatsByIdDelivered(Object id) =>
      '/team-chat/chats/$id/delivered'; // POST
  static String teamChatChatsByIdHide(Object id) =>
      '/team-chat/chats/$id/hide'; // POST
  static String teamChatChatsByIdMedia(Object id) =>
      '/team-chat/chats/$id/media'; // GET
  static String teamChatChatsByIdMembers(Object id) =>
      '/team-chat/chats/$id/members'; // POST
  static String teamChatChatsByIdMembersByUserId(Object id, Object userId) =>
      '/team-chat/chats/$id/members/$userId'; // DELETE
  static String teamChatChatsByIdMembersByUserIdRole(
    Object id,
    Object userId,
  ) => '/team-chat/chats/$id/members/$userId/role'; // POST
  static String teamChatChatsByIdMessages(Object id) =>
      '/team-chat/chats/$id/messages'; // GET/POST
  static String teamChatChatsByIdMessagesByIds(Object id) =>
      '/team-chat/chats/$id/messages-by-ids'; // GET
  static String teamChatChatsByIdMute(Object id) =>
      '/team-chat/chats/$id/mute'; // POST
  static String teamChatChatsByIdPins(Object id) =>
      '/team-chat/chats/$id/pins'; // GET
  static String teamChatChatsByIdRead(Object id) =>
      '/team-chat/chats/$id/read'; // POST
  static const teamChatMentions = '/team-chat/mentions'; // GET
  static String teamChatMessagesByMid(Object mid) =>
      '/team-chat/messages/$mid'; // DELETE/PATCH
  static String teamChatMessagesByMidForward(Object mid) =>
      '/team-chat/messages/$mid/forward'; // POST
  static String teamChatMessagesByMidInfo(Object mid) =>
      '/team-chat/messages/$mid/info'; // GET
  static String teamChatMessagesByMidOriginal(Object mid) =>
      '/team-chat/messages/$mid/original'; // GET
  static String teamChatMessagesByMidPin(Object mid) =>
      '/team-chat/messages/$mid/pin'; // POST
  static String teamChatMessagesByMidReact(Object mid) =>
      '/team-chat/messages/$mid/react'; // POST
  static String teamChatMessagesByMidReactions(Object mid) =>
      '/team-chat/messages/$mid/reactions'; // GET
  static String teamChatMessagesByMidReport(Object mid) =>
      '/team-chat/messages/$mid/report'; // POST
  static String teamChatMessagesByMidStar(Object mid) =>
      '/team-chat/messages/$mid/star'; // POST
  static const teamChatSearch = '/team-chat/search'; // GET
  static const teamChatStarred = '/team-chat/starred'; // GET
  static const teamChatUsers = '/team-chat/users'; // GET
}
