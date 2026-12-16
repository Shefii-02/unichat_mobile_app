/// `/api/v1/app/*` paths for the hr area (generated from the backend's route list; the base URL already ends in `/app`).
class HrRoutes {
  HrRoutes._();

  // ── hr ──
  static const hrAttendance = '/hr/attendance'; // GET/POST
  static const hrAttendanceBreakEnd = '/hr/attendance/break/end'; // POST
  static const hrAttendanceBreakStart = '/hr/attendance/break/start'; // POST
  static const hrAttendanceClockIn = '/hr/attendance/clock-in'; // POST
  static const hrAttendanceClockOut = '/hr/attendance/clock-out'; // POST
  static const hrAttendanceExport = '/hr/attendance/export'; // GET
  static const hrAttendanceImport = '/hr/attendance/import'; // POST
  static const hrAttendanceLateNote = '/hr/attendance/late-note'; // POST
  static const hrAttendanceMe = '/hr/attendance/me'; // GET
  static const hrAttendanceMeCalendar = '/hr/attendance/me/calendar'; // GET
  static const hrAttendanceMeHistory = '/hr/attendance/me/history'; // GET
  static const hrAttendanceOvertime = '/hr/attendance/overtime'; // GET
  static const hrAttendanceOvertimeBulk =
      '/hr/attendance/overtime/bulk'; // POST
  static const hrAttendancePayroll = '/hr/attendance/payroll'; // GET
  static const hrAttendancePrecheck = '/hr/attendance/precheck'; // POST
  static const hrAttendanceRegister = '/hr/attendance/register'; // GET
  static const hrAttendanceRegularizations =
      '/hr/attendance/regularizations'; // GET
  static String hrAttendanceRegularizationsByIdReview(Object id) =>
      '/hr/attendance/regularizations/$id/review'; // POST
  static const hrAttendanceRegularize = '/hr/attendance/regularize'; // POST
  static const hrAttendanceReopenRequests =
      '/hr/attendance/reopen-requests'; // GET
  static const hrAttendanceRequestReopen =
      '/hr/attendance/request-reopen'; // POST
  static String hrAttendanceById(Object id) =>
      '/hr/attendance/$id'; // DELETE/PATCH
  static String hrAttendanceByIdOvertime(Object id) =>
      '/hr/attendance/$id/overtime'; // POST
  static String hrAttendanceByIdReopen(Object id) =>
      '/hr/attendance/$id/reopen'; // POST
  static const hrBreakTypes = '/hr/break-types'; // GET/POST
  static String hrBreakTypesById(Object id) =>
      '/hr/break-types/$id'; // DELETE/PATCH
  static const hrChecklists = '/hr/checklists'; // GET/POST
  static String hrChecklistsById(Object id) =>
      '/hr/checklists/$id'; // DELETE/PATCH
  static String hrChecklistsByIdSettlement(Object id) =>
      '/hr/checklists/$id/settlement'; // POST
  static const hrCompOff = '/hr/comp-off'; // GET/POST
  static String hrCompOffByIdReview(Object id) =>
      '/hr/comp-off/$id/review'; // POST
  static const hrDashboard = '/hr/dashboard'; // GET
  static const hrDashboardMe = '/hr/dashboard/me'; // GET
  static const hrDashboardSalesMe = '/hr/dashboard/sales-me'; // GET
  static const hrDayReport = '/hr/day-report'; // GET/POST
  static const hrDayReports = '/hr/day-reports'; // GET
  static const hrDocumentsMe = '/hr/documents/me'; // GET/POST
  static String hrDocumentsMeById(Object id) =>
      '/hr/documents/me/$id'; // DELETE
  static const hrEarningsMe = '/hr/earnings/me'; // GET
  static String hrEmployeesById(Object id) => '/hr/employees/$id'; // GET/PATCH
  static const hrGoals = '/hr/goals'; // GET/POST
  static String hrGoalsById(Object id) => '/hr/goals/$id'; // DELETE/PATCH
  static const hrIncentiveCategories = '/hr/incentive-categories'; // GET
  static const hrIncentiveRules = '/hr/incentive-rules'; // GET/POST
  static String hrIncentiveRulesById(Object id) =>
      '/hr/incentive-rules/$id'; // DELETE/PATCH
  static const hrIncentives = '/hr/incentives'; // GET/POST
  static String hrIncentivesById(Object id) =>
      '/hr/incentives/$id'; // DELETE/PATCH
  static const hrLeave = '/hr/leave'; // GET/POST
  static const hrLeaveBalances = '/hr/leave-balances'; // GET
  static const hrLeaveTypes = '/hr/leave-types'; // GET/POST
  static String hrLeaveTypesById(Object id) =>
      '/hr/leave-types/$id'; // DELETE/PATCH
  static const hrLeaveCalendar = '/hr/leave/calendar'; // GET
  static const hrLeaveEncashments = '/hr/leave/encashments'; // GET/POST
  static String hrLeaveEncashmentsByIdReview(Object id) =>
      '/hr/leave/encashments/$id/review'; // POST
  static const hrLeaveTypes2 = '/hr/leave/types'; // GET
  static String hrLeaveByIdCancel(Object id) => '/hr/leave/$id/cancel'; // POST
  static String hrLeaveByIdReview(Object id) => '/hr/leave/$id/review'; // POST
  static const hrLoans = '/hr/loans'; // GET/POST
  static String hrLoansById(Object id) => '/hr/loans/$id'; // DELETE/PATCH
  static const hrMyDay = '/hr/my-day'; // GET
  static const hrOverview = '/hr/overview'; // GET
  static String hrPayrollItemsById(Object id) =>
      '/hr/payroll/items/$id'; // PATCH
  static const hrPayrollMe = '/hr/payroll/me'; // GET
  static const hrPayrollMeHistory = '/hr/payroll/me/history'; // GET
  static const hrPayrollRuns = '/hr/payroll/runs'; // GET/POST
  static const hrPayrollRunsSupplementary =
      '/hr/payroll/runs/supplementary'; // POST
  static String hrPayrollRunsById(Object id) =>
      '/hr/payroll/runs/$id'; // DELETE/GET/PATCH
  static String hrPayrollRunsByIdEcr(Object id) =>
      '/hr/payroll/runs/$id/ecr'; // GET
  static String hrPayrollRunsByIdEsi(Object id) =>
      '/hr/payroll/runs/$id/esi'; // GET
  static String hrPayrollRunsByIdRelease(Object id) =>
      '/hr/payroll/runs/$id/release'; // POST
  static String hrPayrollRunsByIdReopen(Object id) =>
      '/hr/payroll/runs/$id/reopen'; // POST
  static String hrPayrollRunsByIdReport(Object id) =>
      '/hr/payroll/runs/$id/report'; // GET
  static String hrPayrollRunsByIdReview(Object id) =>
      '/hr/payroll/runs/$id/review'; // POST
  static String hrPayrollRunsByIdStatutory(Object id) =>
      '/hr/payroll/runs/$id/statutory'; // GET
  static const hrSales = '/hr/sales'; // GET/POST
  static const hrSalesActivityMe = '/hr/sales-activity/me'; // GET
  static String hrSalesActivityStaffById(Object id) =>
      '/hr/sales-activity/staff/$id'; // GET
  static const hrSalesActivityTargets = '/hr/sales-activity/targets'; // GET/PUT
  static String hrSalesActivityTargetsByUserId(Object userId) =>
      '/hr/sales-activity/targets/$userId'; // DELETE
  static const hrSalesActivityTeam = '/hr/sales-activity/team'; // GET
  static const hrSalesMe = '/hr/sales/me'; // GET
  static const hrSalesSummary = '/hr/sales/summary'; // GET
  static String hrSalesById(Object id) => '/hr/sales/$id'; // DELETE
  static const hrSettings = '/hr/settings'; // GET/PUT
  static const hrShifts = '/hr/shifts'; // GET/POST
  static String hrShiftsById(Object id) => '/hr/shifts/$id'; // DELETE/PATCH
  static const hrStaffProfiles = '/hr/staff-profiles'; // GET
  static String hrStaffProfilesByUserId(Object userId) =>
      '/hr/staff-profiles/$userId'; // PUT
  static const hrTeamDay = '/hr/team-day'; // GET

  // ── working-hours ──
  static const workingHours = '/working-hours'; // GET/PUT
  static const workingHoursHolidays = '/working-hours/holidays'; // POST
  static String workingHoursHolidaysById(Object id) =>
      '/working-hours/holidays/$id'; // DELETE
}
