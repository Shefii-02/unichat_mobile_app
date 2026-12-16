/// `/api/v1/app/*` paths for the auth area (generated from the backend's route list; the base URL already ends in `/app`).
class AuthRoutes {
  AuthRoutes._();

  // ── auth ──
  static const authCaptcha = '/auth/captcha'; // GET
  static const authChangePassword = '/auth/change-password'; // POST
  static const authCouponsValidate = '/auth/coupons/validate'; // POST
  static const authDemoRequests = '/auth/demo-requests'; // POST
  static const authForgotPassword = '/auth/forgot-password'; // POST
  static const authLogin = '/auth/login'; // POST
  static const authLogout = '/auth/logout'; // POST
  static const authMe = '/auth/me'; // GET
  static const authMobileDevicesRemove = '/auth/mobile-devices/remove'; // POST
  static const authProfile = '/auth/profile'; // GET/PUT
  static const authRefresh = '/auth/refresh'; // POST
  static const authRegister = '/auth/register'; // POST
  static const authResetPassword = '/auth/reset-password'; // POST
  static const authWebSessionsRemove = '/auth/web-sessions/remove'; // POST

  // ── device-auth ──
  static const deviceAuthCheck = '/device-auth/check'; // POST
  static const deviceAuthClaim = '/device-auth/claim'; // POST
  static const deviceAuthHeartbeat = '/device-auth/heartbeat'; // POST
  static const deviceAuthLogout = '/device-auth/logout'; // POST
  static const deviceAuthRemoveDevice = '/device-auth/remove-device'; // POST
  static const deviceAuthStatus = '/device-auth/status'; // GET
}
