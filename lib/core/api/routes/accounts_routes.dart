/// `/api/v1/app/*` paths for the accounts area (generated from the backend's route list; the base URL already ends in `/app`).
class AccountsRoutes {
  AccountsRoutes._();

  // ── accounts ──
  static const accountsAdjusting = '/accounts/adjusting'; // GET/POST
  static String accountsAdjustingByIdReversal(Object id) =>
      '/accounts/adjusting/$id/reversal'; // DELETE
  static const accountsApprovals = '/accounts/approvals'; // GET
  static const accountsAssets = '/accounts/assets'; // GET/POST
  static const accountsAssetsDepreciation =
      '/accounts/assets/depreciation'; // POST
  static const accountsAssetsDepreciationPreview =
      '/accounts/assets/depreciation/preview'; // GET
  static String accountsAssetsDepreciationByPeriod(Object period) =>
      '/accounts/assets/depreciation/$period'; // DELETE
  static String accountsAssetsById(Object id) =>
      '/accounts/assets/$id'; // DELETE/PUT
  static String accountsAssetsByIdDispose(Object id) =>
      '/accounts/assets/$id/dispose'; // POST
  static const accountsBankAccept = '/accounts/bank/accept'; // POST
  static String accountsBankBatchesByBatch(Object batch) =>
      '/accounts/bank/batches/$batch'; // DELETE
  static const accountsBankCandidates = '/accounts/bank/candidates'; // GET
  static const accountsBankImport = '/accounts/bank/import'; // POST
  static const accountsBankLines = '/accounts/bank/lines'; // GET
  static String accountsBankLinesByIdIgnore(Object id) =>
      '/accounts/bank/lines/$id/ignore'; // POST
  static String accountsBankLinesByIdMatch(Object id) =>
      '/accounts/bank/lines/$id/match'; // POST
  static String accountsBankLinesByIdUnmatch(Object id) =>
      '/accounts/bank/lines/$id/unmatch'; // POST
  static const accountsBankSuggest = '/accounts/bank/suggest'; // POST
  static const accountsBudgetReport = '/accounts/budget-report'; // GET
  static const accountsBudgets = '/accounts/budgets'; // GET/PUT
  static const accountsCheques = '/accounts/cheques'; // GET/POST
  static String accountsChequesById(Object id) =>
      '/accounts/cheques/$id'; // DELETE
  static String accountsChequesByIdByAction(Object id, Object action) =>
      '/accounts/cheques/$id/$action'; // POST
  static const accountsCredit = '/accounts/credit'; // GET
  static const accountsCustomersFromLead =
      '/accounts/customers/from-lead'; // POST
  static const accountsDashboard = '/accounts/dashboard'; // GET
  static const accountsDemo = '/accounts/demo'; // DELETE/GET/POST
  static const accountsEinvoice = '/accounts/einvoice'; // GET
  static const accountsExportVouchers = '/accounts/export/vouchers'; // GET
  static const accountsFiscalYears = '/accounts/fiscal-years'; // GET
  static String accountsFiscalYearsByIdClose(Object id) =>
      '/accounts/fiscal-years/$id/close'; // POST
  static String accountsFiscalYearsByIdPreview(Object id) =>
      '/accounts/fiscal-years/$id/preview'; // GET
  static String accountsFiscalYearsByIdReopen(Object id) =>
      '/accounts/fiscal-years/$id/reopen'; // POST
  static const accountsGst = '/accounts/gst'; // GET
  static const accountsGstCalendar = '/accounts/gst-calendar'; // GET
  static const accountsGstDueDate = '/accounts/gst-due-date'; // POST
  static const accountsGstFilings = '/accounts/gst-filings'; // POST
  static String accountsGstFilingsById(Object id) =>
      '/accounts/gst-filings/$id'; // DELETE
  static String accountsGstReturnsByWhich(Object which) =>
      '/accounts/gst/returns/$which'; // GET
  static const accountsHome = '/accounts/home'; // GET
  static const accountsItems = '/accounts/items'; // GET/POST
  static String accountsItemsById(Object id) =>
      '/accounts/items/$id'; // DELETE/PUT
  static const accountsLedgers = '/accounts/ledgers'; // GET/POST
  static String accountsLedgersById(Object id) =>
      '/accounts/ledgers/$id'; // DELETE/PUT
  static const accountsOpeningBalances = '/accounts/opening-balances'; // GET
  static const accountsOpeningBalancesPostDifference =
      '/accounts/opening-balances/post-difference'; // POST
  static const accountsParties = '/accounts/parties'; // GET
  static String accountsPaymentsAllocationsById(Object id) =>
      '/accounts/payments/allocations/$id'; // DELETE
  static const accountsPaymentsApplyAdvance =
      '/accounts/payments/apply-advance'; // POST
  static const accountsPaymentsReport = '/accounts/payments/report'; // GET
  static String accountsPaymentsByKind(Object kind) =>
      '/accounts/payments/$kind'; // GET
  static String accountsPaymentsByKindAdvances(Object kind) =>
      '/accounts/payments/$kind/advances'; // GET
  static String accountsPaymentsByKindAgeing(Object kind) =>
      '/accounts/payments/$kind/ageing'; // GET
  static const accountsPayrollEmployeeAdvances =
      '/accounts/payroll/employee-advances'; // GET/POST
  static String accountsPayrollEmployeeAdvancesById(Object id) =>
      '/accounts/payroll/employee-advances/$id'; // DELETE
  static const accountsPayrollEmployees =
      '/accounts/payroll/employees'; // GET/POST
  static const accountsPayrollEmployeesFromStaff =
      '/accounts/payroll/employees/from-staff'; // POST
  static String accountsPayrollEmployeesById(Object id) =>
      '/accounts/payroll/employees/$id'; // DELETE/PUT
  static String accountsPayrollEmployeesByIdSettle(Object id) =>
      '/accounts/payroll/employees/$id/settle'; // POST
  static String accountsPayrollEmployeesByIdSettlement(Object id) =>
      '/accounts/payroll/employees/$id/settlement'; // GET
  static String accountsPayrollEmployeesByIdTdsEstimate(Object id) =>
      '/accounts/payroll/employees/$id/tds-estimate'; // GET
  static const accountsPayrollRuns = '/accounts/payroll/runs'; // GET/POST
  static String accountsPayrollRunsById(Object id) =>
      '/accounts/payroll/runs/$id'; // DELETE/GET
  static String accountsPayrollRunsByIdLinesByLine(Object id, Object line) =>
      '/accounts/payroll/runs/$id/lines/$line'; // PUT
  static String accountsPayrollRunsByIdPay(Object id) =>
      '/accounts/payroll/runs/$id/pay'; // POST
  static String accountsPayrollRunsByIdPayslips(Object id) =>
      '/accounts/payroll/runs/$id/payslips'; // GET
  static String accountsPayrollRunsByIdPost(Object id) =>
      '/accounts/payroll/runs/$id/post'; // POST
  static String accountsPayrollRunsByIdRefresh(Object id) =>
      '/accounts/payroll/runs/$id/refresh'; // POST
  static String accountsPayrollRunsByIdRegister(Object id) =>
      '/accounts/payroll/runs/$id/register'; // GET
  static String accountsPayrollRunsByIdUnpay(Object id) =>
      '/accounts/payroll/runs/$id/unpay'; // POST
  static String accountsPayrollRunsByIdUnpost(Object id) =>
      '/accounts/payroll/runs/$id/unpost'; // POST
  static const accountsPayrollStaffCandidates =
      '/accounts/payroll/staff-candidates'; // GET
  static const accountsPettyCash = '/accounts/petty-cash'; // GET
  static const accountsPettyCashSpend = '/accounts/petty-cash/spend'; // POST
  static const accountsPettyCashTopUp = '/accounts/petty-cash/top-up'; // POST
  static const accountsPurchaseOrders = '/accounts/purchase-orders'; // GET/POST
  static String accountsPurchaseOrdersByIdReceive(Object id) =>
      '/accounts/purchase-orders/$id/receive'; // POST
  static String accountsPurchaseOrdersByIdStatus(Object id) =>
      '/accounts/purchase-orders/$id/status'; // POST
  static const accountsQuotations = '/accounts/quotations'; // GET/POST
  static String accountsQuotationsById(Object id) =>
      '/accounts/quotations/$id'; // DELETE/GET/PUT
  static String accountsQuotationsByIdConvert(Object id) =>
      '/accounts/quotations/$id/convert'; // POST
  static String accountsQuotationsByIdDuplicate(Object id) =>
      '/accounts/quotations/$id/duplicate'; // POST
  static String accountsQuotationsByIdStatus(Object id) =>
      '/accounts/quotations/$id/status'; // POST
  static const accountsReconcile = '/accounts/reconcile'; // POST
  static const accountsRecurring = '/accounts/recurring'; // GET/POST
  static String accountsRecurringById(Object id) =>
      '/accounts/recurring/$id'; // DELETE/PATCH
  static String accountsRecurringByIdRun(Object id) =>
      '/accounts/recurring/$id/run'; // POST
  static const accountsReminders = '/accounts/reminders'; // GET
  static const accountsRemindersSuggest = '/accounts/reminders/suggest'; // POST
  static String accountsRemindersById(Object id) =>
      '/accounts/reminders/$id'; // PATCH
  static String accountsRemindersByIdByAction(Object id, Object action) =>
      '/accounts/reminders/$id/$action'; // POST
  static String accountsReportsByName(Object name) =>
      '/accounts/reports/$name'; // GET
  static const accountsSettings = '/accounts/settings'; // GET/PUT
  static const accountsVouchers = '/accounts/vouchers'; // GET/POST
  static const accountsVouchersNextNumber =
      '/accounts/vouchers/next-number'; // GET
  static String accountsVouchersById(Object id) =>
      '/accounts/vouchers/$id'; // DELETE/GET/PUT
  static String accountsVouchersByIdApprove(Object id) =>
      '/accounts/vouchers/$id/approve'; // POST
  static String accountsVouchersByIdCancel(Object id) =>
      '/accounts/vouchers/$id/cancel'; // POST
  static String accountsVouchersByIdReject(Object id) =>
      '/accounts/vouchers/$id/reject'; // POST

  // ── expense-claims ──
  static const expenseClaims = '/expense-claims'; // GET/POST
  static String expenseClaimsByIdCancel(Object id) =>
      '/expense-claims/$id/cancel'; // POST
  static String expenseClaimsByIdReceiptsByN(Object id, Object n) =>
      '/expense-claims/$id/receipts/$n'; // GET
  static String expenseClaimsByIdReview(Object id) =>
      '/expense-claims/$id/review'; // POST
}
