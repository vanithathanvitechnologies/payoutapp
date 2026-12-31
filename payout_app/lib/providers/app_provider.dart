import 'package:flutter/foundation.dart';

import '../models/user.dart';
import '../models/customer.dart';
import '../models/investment.dart';
import '../models/payout.dart';
import '../models/principal_return.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';

class AppProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  final AuthService _authService = AuthService();

  AppUser? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  bool _isBiometricEnabled = false;
  bool _canUseBiometrics = false;

  List<Customer> _customers = [];
  List<Payout> _payouts = [];
  List<PrincipalReturn> _returns = [];

  // ─── Getters ──────────────────────────────────────────────────────────────
  AppUser? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isBiometricEnabled => _isBiometricEnabled;
  bool get canUseBiometrics => _canUseBiometrics;

  List<Customer> get customers => _customers;
  List<Payout> get payouts => _payouts;
  List<PrincipalReturn> get returns => _returns;

  // ─── Capital-type filtered lists ──────────────────────────────────────────
  /// People who invested WITH US — we pay them monthly payouts & return principal.
  List<Customer> get investorCustomers =>
      _customers.where((c) => c.isInvestor).toList();

  /// Parties we invested OUR money WITH — they pay us payouts & return principal.
  List<Customer> get investmentCustomers =>
      _customers.where((c) => c.isInvestment).toList();

  List<Payout> get investorPayouts =>
      _payouts.where((p) => p.isInvestor).toList();

  List<Payout> get investmentPayouts =>
      _payouts.where((p) => p.isInvestment).toList();

  List<PrincipalReturn> get investorReturns =>
      _returns.where((r) => r.isInvestor).toList();

  List<PrincipalReturn> get investmentReturns =>
      _returns.where((r) => r.isInvestment).toList();

  // ─── KPI Getters ──────────────────────────────────────────────────────────
  int get totalInvestorsCount => investorCustomers
      .where((customer) => customer.activePrincipal > 0)
      .length;

  int get totalActiveInvestmentCount => investmentCustomers
      .expand((customer) => customer.investments)
      .where(
        (investment) =>
            investment.status == 'active' && investment.currentBalance > 0,
      )
      .length;

  double get totalInvestedAmount =>
      _customers.fold(0.0, (sum, c) => sum + c.totalInvested);

  double get totalActivePrincipal =>
      _customers.fold(0.0, (sum, c) => sum + c.activePrincipal);

  double get totalPendingPayoutsAmount =>
      pendingPayouts.fold(0.0, (sum, p) => sum + p.percentageAmount);

  double get totalPaidPayoutsAmount =>
      _payouts.where((p) => p.isPaid).fold(0.0, (sum, p) => sum + p.paidAmount);

  double get totalPrincipalReturned =>
      _returns.fold(0.0, (sum, r) => sum + r.returnAmount);

  double get totalPendingInvestorPayoutsAmount =>
      pendingInvestorPayouts.fold(0.0, (sum, p) => sum + p.percentageAmount);

  double get totalPendingInvestmentPayoutsAmount =>
      pendingInvestmentPayouts.fold(0.0, (sum, p) => sum + p.percentageAmount);

  // ─── Capital-Specific Totals ───────────────────────────────────────────────
  double get totalInvestorInvestedAmount =>
      investorCustomers.fold(0.0, (sum, c) => sum + c.totalInvested);

  double get totalInvestorActivePrincipal =>
      investorCustomers.fold(0.0, (sum, c) => sum + c.activePrincipal);

  double get totalInvestorPaidPayoutsAmount =>
      paidInvestorPayouts.fold(0.0, (sum, p) => sum + p.paidAmount);

  double get totalInvestorPrincipalReturned =>
      investorReturns.fold(0.0, (sum, r) => sum + r.returnAmount);

  double get totalInvestmentInvestedAmount =>
      investmentCustomers.fold(0.0, (sum, c) => sum + c.totalInvested);

  double get totalInvestmentActivePrincipal =>
      investmentCustomers.fold(0.0, (sum, c) => sum + c.activePrincipal);

  double get totalInvestmentPaidPayoutsAmount =>
      paidInvestmentPayouts.fold(0.0, (sum, p) => sum + p.paidAmount);

  double get totalInvestmentPrincipalReturned =>
      investmentReturns.fold(0.0, (sum, r) => sum + r.returnAmount);

  // ─── Payout date filters (all types) ──────────────────────────────────────
  List<Payout> get todayPayouts {
    final now = DateTime.now();
    final todayStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return _filteredSchedulePayouts((p) => p.dueDate == todayStr);
  }

  List<Payout> get nextWeekPayouts {
    final now = DateTime.now();
    return _filteredSchedulePayouts((p) {
      final due = DateTime.tryParse(p.dueDate);
      if (due == null) return false;
      final diff = due.difference(now).inDays;
      return diff >= 0 && diff <= 7;
    });
  }

  List<Payout> get thisMonthPayouts {
    final now = DateTime.now();
    return _filteredSchedulePayouts((p) {
      final due = DateTime.tryParse(p.dueDate);
      if (due == null) return false;
      return due.year == now.year && due.month == now.month;
    });
  }

  List<Payout> _filteredSchedulePayouts(bool Function(Payout) matches) {
    final paidCycles = <String>{};
    for (final payout in _payouts.where((p) => p.isPaid)) {
      final due = DateTime.tryParse(payout.dueDate);
      if (due != null) {
        paidCycles.add('${payout.investmentId}_${due.year}_${due.month}');
      }
    }

    final includedPendingCycles = <String>{};
    return _payouts.where((payout) {
      if (!matches(payout)) return false;
      if (payout.isPaid) return true;
      if (!payout.isPending) return false;
      final due = DateTime.tryParse(payout.dueDate);
      if (due == null) return true;

      final cycle = '${payout.investmentId}_${due.year}_${due.month}';
      return !paidCycles.contains(cycle) && includedPendingCycles.add(cycle);
    }).toList();
  }

  static String _monthLabel(DateTime d) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[d.month - 1]} ${d.year}';
  }

  static bool _isSameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  // ─── Pending Payouts ──────────────────────────────────────────────────────
  List<Payout> get pendingPayouts => buildPendingPayoutsForMonth(
    sourceCustomers: _customers,
    allPayouts: _payouts,
    referenceDate: DateTime.now(),
  );
  List<Payout> get pendingInvestorPayouts => buildPendingPayoutsForMonth(
    sourceCustomers: investorCustomers,
    allPayouts: _payouts,
    referenceDate: DateTime.now(),
  );
  List<Payout> get pendingInvestmentPayouts => buildPendingPayoutsForMonth(
    sourceCustomers: investmentCustomers,
    allPayouts: _payouts,
    referenceDate: DateTime.now(),
  );

  @visibleForTesting
  static List<Payout> buildPendingPayoutsForMonth({
    required List<Customer> sourceCustomers,
    required List<Payout> allPayouts,
    required DateTime referenceDate,
  }) {
    final paidInvestmentCycles = <String>{};
    for (final p in allPayouts) {
      if (p.isPaid) {
        final due = DateTime.tryParse(p.dueDate);
        if (due != null) {
          paidInvestmentCycles.add(
            '${p.investmentId}_${due.year}_${due.month}',
          );
        }
      }
    }

    final Map<int, Payout> pendingMap = {};
    final sourceCustomerIds = sourceCustomers.map((c) => c.id).toSet();
    final investmentsById = <int, Investment>{
      for (final c in sourceCustomers)
        for (final inv in c.investments) inv.id: inv,
    };

    for (final p in allPayouts) {
      if (!p.isPending) continue;
      if (!sourceCustomerIds.contains(p.customerId)) continue;
      final inv = investmentsById[p.investmentId];
      if (inv != null &&
          (inv.status.toLowerCase() != 'active' || inv.currentBalance <= 0)) {
        continue;
      }
      final due = DateTime.tryParse(p.dueDate);
      if (due == null || !_isSameMonth(due, referenceDate)) continue;
      if (paidInvestmentCycles.contains(
        '${p.investmentId}_${due.year}_${due.month}',
      )) {
        continue;
      }
      if (!pendingMap.containsKey(p.investmentId)) {
        pendingMap[p.investmentId] = p;
      }
    }

    for (final c in sourceCustomers) {
      for (final inv in c.investments) {
        if (inv.status.toLowerCase() != 'active' || inv.currentBalance <= 0) {
          continue;
        }
        if (!pendingMap.containsKey(inv.id)) {
          final dueDate = inv.payoutDateForMonth(referenceDate);
          if (dueDate == null ||
              !_isSameMonth(dueDate, referenceDate) ||
              paidInvestmentCycles.contains(
                '${inv.id}_${dueDate.year}_${dueDate.month}',
              )) {
            continue;
          }
          final dueDateStr =
              '${dueDate.year.toString().padLeft(4, '0')}-'
              '${dueDate.month.toString().padLeft(2, '0')}-'
              '${dueDate.day.toString().padLeft(2, '0')}';
          final pctAmt = (inv.currentBalance * inv.percentageToReturn) / 100.0;

          pendingMap[inv.id] = Payout(
            id: 9000 + inv.id,
            investmentId: inv.id,
            customerId: c.id,
            dueDate: dueDateStr,
            principalAmount: inv.currentBalance,
            percentageValue: inv.percentageToReturn,
            percentageAmount: pctAmt,
            paidAmount: 0.0,
            status: 'pending',
            capitalType: c.capitalType,
            customerName: c.name,
            mobileNo: c.mobileNo,
            area: c.area,
            notes: 'Monthly payout for ${_monthLabel(referenceDate)}',
          );
        }
      }
    }

    return pendingMap.values.toList();
  }

  List<Payout> get paidPayouts => _payouts.where((p) => p.isPaid).toList();
  List<Payout> get paidInvestorPayouts =>
      _payouts.where((p) => p.isPaid && p.isInvestor).toList();
  List<Payout> get paidInvestmentPayouts =>
      _payouts.where((p) => p.isPaid && p.isInvestment).toList();

  // ─── Auth ─────────────────────────────────────────────────────────────────
  Future<void> initializeAuth() async {
    _canUseBiometrics = await _authService.canAuthenticateWithBiometrics();
    _isBiometricEnabled = await _authService.isBiometricSetupDone();
    _currentUser = await _authService.getSavedUser();
    AuthService.setCurrentUserId(_currentUser?.id);
    notifyListeners();
  }

  Future<bool> loginWithCredentials(String username, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _apiService.login(username, password);
      if (res['success'] == true) {
        _currentUser = AppUser.fromJson(res['user']);
        AuthService.setCurrentUserId(_currentUser!.id);
        await refreshAllData();
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = res['message'] ?? 'Login failed';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Connection error: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> enableBiometrics() async {
    if (_currentUser != null) {
      await _authService.enableBiometrics(
        _currentUser!,
        'token_${_currentUser!.id}',
      );
      _isBiometricEnabled = true;
      notifyListeners();
    }
  }

  Future<bool> loginWithBiometrics() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final authenticated = await _authService.authenticateWithBiometrics(
        promptMessage:
            'Authenticate with Face / Fingerprint to open Payout App',
      );
      if (authenticated) {
        _currentUser = await _authService.getSavedUser();
        if (_currentUser == null) {
          _errorMessage = 'No saved account is available for biometric login.';
          _isLoading = false;
          notifyListeners();
          return false;
        }
        AuthService.setCurrentUserId(_currentUser!.id);
        await refreshAllData();
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = 'Biometric authentication was canceled or failed.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Biometric error: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    AuthService.setCurrentUserId(null);
    _currentUser = null;
    _isBiometricEnabled = false;
    _customers = [];
    _payouts = [];
    _returns = [];
    notifyListeners();
  }

  Future<void> refreshAllData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final custs = await _apiService.getCustomers();
      final pays = await _apiService.getPayouts();
      final rets = await _apiService.getReturnsHistory();

      _customers = custs;
      final investmentsById = <int, Investment>{
        for (final customer in custs)
          for (final investment in customer.investments)
            investment.id: investment,
      };
      _payouts = pays.map((payout) {
        final investment = investmentsById[payout.investmentId];
        final existingDueDate = DateTime.tryParse(payout.dueDate);
        if (investment == null || existingDueDate == null) return payout;

        final scheduledDate = investment.payoutDateForMonth(existingDueDate);
        if (scheduledDate == null) return payout;
        return payout.copyWith(
          dueDate: scheduledDate.toIso8601String().substring(0, 10),
        );
      }).toList();
      _returns = rets;
    } catch (e) {
      _errorMessage = 'Failed to load data: $e';
      _customers = [];
      _payouts = [];
      _returns = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addCustomer({
    required String name,
    required String mobileNo,
    required String area,
    String? address,
    required double initialAmount,
    required double percentageToReturn,
    required String investmentDate,
    int payoutDayOffset = 2,
    String capitalType = 'investor',
    String? notes,
  }) async {
    _isLoading = true;
    notifyListeners();

    final res = await _apiService.addCustomer(
      name: name,
      mobileNo: mobileNo,
      area: area,
      address: address,
      initialAmount: initialAmount,
      percentageToReturn: percentageToReturn,
      investmentDate: investmentDate,
      payoutDayOffset: payoutDayOffset,
      capitalType: capitalType,
      notes: notes,
    );

    if (res['success'] == true) {
      await refreshAllData();
      return true;
    } else {
      _errorMessage = res['message'] ?? 'Failed to add customer';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> addInvestmentToCustomer({
    required int customerId,
    required double amount,
    required double percentageToReturn,
    required String investmentDate,
    int payoutDayOffset = 2,
    String? notes,
  }) async {
    _isLoading = true;
    notifyListeners();

    final res = await _apiService.addInvestment(
      customerId: customerId,
      amount: amount,
      percentageToReturn: percentageToReturn,
      investmentDate: investmentDate,
      payoutDayOffset: payoutDayOffset,
      notes: notes,
    );

    if (res['success'] == true) {
      await refreshAllData();
      return true;
    } else {
      _errorMessage = res['message'] ?? 'Failed to add investment';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> markPayoutAsPaid({
    required int payoutId,
    required String paymentDate,
    required String paymentMode,
    required double paidAmount,
    String? reference,
    String? notes,
  }) async {
    _isLoading = true;
    notifyListeners();

    final res = await _apiService.markPayoutPaid(
      payoutId: payoutId,
      paymentDate: paymentDate,
      paymentMode: paymentMode,
      paidAmount: paidAmount,
      reference: reference,
      notes: notes,
    );

    if (res['success'] == true) {
      await refreshAllData();
      return true;
    } else {
      _errorMessage = res['message'] ?? 'Failed to update payout';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> processPrincipalReturn({
    required int investmentId,
    required double returnAmount,
    required String returnDate,
    required String paymentMode,
    String? referenceNo,
    String? notes,
  }) async {
    _isLoading = true;
    notifyListeners();

    final res = await _apiService.processPrincipalReturn(
      investmentId: investmentId,
      returnAmount: returnAmount,
      returnDate: returnDate,
      paymentMode: paymentMode,
      referenceNo: referenceNo,
      notes: notes,
    );

    if (res['success'] == true) {
      await refreshAllData();
      return true;
    } else {
      _errorMessage = res['message'] ?? 'Failed to process return';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  bool canDeleteInvestment(Investment inv) {
    final hasPaidPayout = _payouts.any(
      (p) => p.investmentId == inv.id && (p.isPaid || p.paidAmount > 0),
    );
    if (!hasPaidPayout) return true;
    return inv.currentBalance <= 0 || inv.status.toLowerCase() == 'closed';
  }

  bool canDeleteCustomer(Customer c) {
    for (final inv in c.investments) {
      if (!canDeleteInvestment(inv)) return false;
    }
    return true;
  }

  Future<bool> updateCustomer({
    required int id,
    required String name,
    required String mobileNo,
    required String area,
    String? address,
  }) async {
    _errorMessage = null;
    _isLoading = true;
    notifyListeners();

    final res = await _apiService.updateCustomer(
      id: id,
      name: name,
      mobileNo: mobileNo,
      area: area,
      address: address,
    );

    if (res['success'] == true) {
      await refreshAllData();
      return true;
    } else {
      _errorMessage = res['message'] ?? 'Failed to update investor';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteCustomer(int id) async {
    _errorMessage = null;
    _isLoading = true;
    notifyListeners();

    final res = await _apiService.deleteCustomer(id);

    if (res['success'] == true) {
      await refreshAllData();
      return true;
    } else {
      _errorMessage = res['message'] ?? 'Failed to delete investor';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateInvestment({
    required int id,
    required double initialAmount,
    required double currentBalance,
    required double percentageToReturn,
    required String investmentDate,
    int payoutDayOffset = 2,
    String status = 'active',
    String? notes,
  }) async {
    _isLoading = true;
    notifyListeners();

    final res = await _apiService.updateInvestment(
      id: id,
      initialAmount: initialAmount,
      currentBalance: currentBalance,
      percentageToReturn: percentageToReturn,
      investmentDate: investmentDate,
      payoutDayOffset: payoutDayOffset,
      status: status,
      notes: notes,
    );

    if (res['success'] == true) {
      await refreshAllData();
      return true;
    } else {
      _errorMessage = res['message'] ?? 'Failed to update investment';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteInvestment(int id) async {
    _isLoading = true;
    notifyListeners();

    final res = await _apiService.deleteInvestment(id);

    if (res['success'] == true) {
      await refreshAllData();
      return true;
    } else {
      _errorMessage = res['message'] ?? 'Failed to delete investment';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updatePayout({
    required int id,
    required String dueDate,
    required double percentageAmount,
    double paidAmount = 0.0,
    String status = 'pending',
    String? paymentDate,
    String? paymentMode,
    String? paymentReference,
    String? notes,
  }) async {
    _isLoading = true;
    notifyListeners();

    final res = await _apiService.updatePayout(
      id: id,
      dueDate: dueDate,
      percentageAmount: percentageAmount,
      paidAmount: paidAmount,
      status: status,
      paymentDate: paymentDate,
      paymentMode: paymentMode,
      paymentReference: paymentReference,
      notes: notes,
    );

    if (res['success'] == true) {
      await refreshAllData();
      return true;
    } else {
      _errorMessage = res['message'] ?? 'Failed to update payout';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deletePayout(int id) async {
    _isLoading = true;
    notifyListeners();

    final res = await _apiService.deletePayout(id);

    if (res['success'] == true) {
      await refreshAllData();
      return true;
    } else {
      _errorMessage = res['message'] ?? 'Failed to delete payout';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updatePrincipalReturn({
    required int id,
    required String returnDate,
    required String paymentMode,
    String? referenceNo,
    String? notes,
  }) async {
    _isLoading = true;
    notifyListeners();

    final res = await _apiService.updatePrincipalReturn(
      id: id,
      returnDate: returnDate,
      paymentMode: paymentMode,
      referenceNo: referenceNo,
      notes: notes,
    );

    if (res['success'] == true) {
      await refreshAllData();
      return true;
    } else {
      _errorMessage = res['message'] ?? 'Failed to update return';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deletePrincipalReturn(int id) async {
    _isLoading = true;
    notifyListeners();

    final res = await _apiService.deletePrincipalReturn(id);

    if (res['success'] == true) {
      await refreshAllData();
      return true;
    } else {
      _errorMessage = res['message'] ?? 'Failed to delete return';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
