import 'package:flutter/material.dart';

import '../utils/app_theme.dart';

import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/customer.dart';
import '../models/payout.dart';
import '../models/principal_return.dart';
import '../providers/app_provider.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({
    super.key,
    this.initialCapitalTabIndex = 0,
    this.initialPassbookTabIndex = 0,
    this.initialFilter = 'All',
  });

  final int initialCapitalTabIndex;
  final int initialPassbookTabIndex;
  final String initialFilter;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen>
    with TickerProviderStateMixin {
  late TabController _capitalTabController;
  late TabController _tabController;
  final currencyFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  // Filter state
  String _payoutFilter = 'All';
  String _returnFilter = 'All';
  DateTime? _customFrom;
  DateTime? _customTo;

  static const _filterOptions = [
    'All',
    'Today',
    'This Week',
    'This Month',
    'Custom',
  ];

  @override
  void initState() {
    super.initState();
    final initialFilter = _filterOptions.contains(widget.initialFilter)
        ? widget.initialFilter
        : 'All';
    _payoutFilter = initialFilter;
    _returnFilter = initialFilter;
    _capitalTabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialCapitalTabIndex.clamp(0, 1).toInt(),
    );
    _capitalTabController.addListener(() {
      setState(() {});
    });
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialPassbookTabIndex.clamp(0, 1).toInt(),
    );
  }

  @override
  void dispose() {
    _capitalTabController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  List<Payout> _applyPayoutFilter(List<Payout> all) {
    final now = DateTime.now();
    switch (_payoutFilter) {
      case 'Today':
        final todayStr = DateFormat('yyyy-MM-dd').format(now);
        return all
            .where((p) => p.dueDate == todayStr || p.paymentDate == todayStr)
            .toList();
      case 'This Week':
        final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
        final endOfWeek = startOfWeek.add(const Duration(days: 6));
        return all.where((p) {
          final d = DateTime.tryParse(p.paymentDate ?? p.dueDate);
          if (d == null) return false;
          return !d.isBefore(
                DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day),
              ) &&
              !d.isAfter(
                DateTime(
                  endOfWeek.year,
                  endOfWeek.month,
                  endOfWeek.day,
                  23,
                  59,
                  59,
                ),
              );
        }).toList();
      case 'This Month':
        return all.where((p) {
          final d = DateTime.tryParse(p.paymentDate ?? p.dueDate);
          if (d == null) return false;
          return d.year == now.year && d.month == now.month;
        }).toList();
      case 'Custom':
        if (_customFrom == null || _customTo == null) return all;
        final from = DateTime(
          _customFrom!.year,
          _customFrom!.month,
          _customFrom!.day,
        );
        final to = DateTime(
          _customTo!.year,
          _customTo!.month,
          _customTo!.day,
          23,
          59,
          59,
        );
        return all.where((p) {
          final d = DateTime.tryParse(p.paymentDate ?? p.dueDate);
          if (d == null) return false;
          return !d.isBefore(from) && !d.isAfter(to);
        }).toList();
      default:
        return all;
    }
  }

  List<PrincipalReturn> _applyReturnFilter(List<PrincipalReturn> all) {
    final now = DateTime.now();
    switch (_returnFilter) {
      case 'Today':
        final todayStr = DateFormat('yyyy-MM-dd').format(now);
        return all.where((r) => r.returnDate == todayStr).toList();
      case 'This Week':
        final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
        final endOfWeek = startOfWeek.add(const Duration(days: 6));
        return all.where((r) {
          final d = DateTime.tryParse(r.returnDate);
          if (d == null) return false;
          return !d.isBefore(
                DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day),
              ) &&
              !d.isAfter(
                DateTime(
                  endOfWeek.year,
                  endOfWeek.month,
                  endOfWeek.day,
                  23,
                  59,
                  59,
                ),
              );
        }).toList();
      case 'This Month':
        return all.where((r) {
          final d = DateTime.tryParse(r.returnDate);
          if (d == null) return false;
          return d.year == now.year && d.month == now.month;
        }).toList();
      case 'Custom':
        if (_customFrom == null || _customTo == null) return all;
        final from = DateTime(
          _customFrom!.year,
          _customFrom!.month,
          _customFrom!.day,
        );
        final to = DateTime(
          _customTo!.year,
          _customTo!.month,
          _customTo!.day,
          23,
          59,
          59,
        );
        return all.where((r) {
          final d = DateTime.tryParse(r.returnDate);
          if (d == null) return false;
          return !d.isBefore(from) && !d.isAfter(to);
        }).toList();
      default:
        return all;
    }
  }

  Future<void> _pickCustomRange(bool isPayouts) async {
    final from = await showDatePicker(
      context: context,
      initialDate: _customFrom ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      helpText: 'Select Start Date',
    );
    if (from == null) return;
    final to = await showDatePicker(
      context: context,
      initialDate: _customTo ?? from,
      firstDate: from,
      lastDate: DateTime(2035),
      helpText: 'Select End Date',
    );
    if (to == null) return;
    setState(() {
      _customFrom = from;
      _customTo = to;
      if (isPayouts) {
        _payoutFilter = 'Custom';
      } else {
        _returnFilter = 'Custom';
      }
    });
  }

  Widget _buildFilterBar({
    required String selected,
    required bool isPayouts,
    required ValueChanged<String> onChanged,
  }) {
    final customLabel =
        (selected == 'Custom' && _customFrom != null && _customTo != null)
        ? '${DateFormat('dd MMM').format(_customFrom!)} – ${DateFormat('dd MMM').format(_customTo!)}'
        : 'Custom';

    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: _filterOptions.map((opt) {
          final label = opt == 'Custom' ? customLabel : opt;
          final isActive = selected == opt;
          return GestureDetector(
            onTap: () {
              if (opt == 'Custom') {
                _pickCustomRange(isPayouts);
              } else {
                onChanged(opt);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                gradient: isActive ? AppTheme.primaryGradient : null,
                color: isActive ? null : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isActive ? AppTheme.teal : AppTheme.cardBorder,
                  width: isActive ? 1.5 : 1.0,
                ),
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: AppTheme.teal.withOpacity(0.22),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : [],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (opt == 'Custom') ...[
                    Icon(
                      Icons.date_range_rounded,
                      size: 13,
                      color: isActive ? Colors.white : AppTheme.slate,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    label,
                    style: AppFonts.font(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: isActive ? Colors.white : AppTheme.slate,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppProvider>(context);
    final isInvestor = _capitalTabController.index == 0;

    final totalInvested = isInvestor
        ? provider.totalInvestorInvestedAmount
        : provider.totalInvestmentInvestedAmount;
    final activeCapital = isInvestor
        ? provider.totalInvestorActivePrincipal
        : provider.totalInvestmentActivePrincipal;
    final totalPaidOut = isInvestor
        ? provider.totalInvestorPaidPayoutsAmount
        : provider.totalInvestmentPaidPayoutsAmount;

    final currentPayouts = isInvestor
        ? provider.investorPayouts
        : provider.investmentPayouts;
    final currentReturns = isInvestor
        ? provider.investorReturns
        : provider.investmentReturns;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
        ),
        elevation: 0,
        title: Row(
          children: [
            Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Image.asset(
                'assets/images/payout_logo.png',
                height: 28,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Image.asset(
                  'assets/images/site_logo.png',
                  height: 28,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Passbook & Audit Reports',
                overflow: TextOverflow.ellipsis,
                style: AppFonts.font(
                  fontWeight: FontWeight.w800,
                  fontSize: 16.5,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(112),
          child: Column(
            children: [
              // ── Outer: Capital Type (Investors vs Investments) ──
              TabBar(
                controller: _capitalTabController,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white.withOpacity(0.55),
                indicatorColor: AppTheme.mint,
                indicatorWeight: 3,
                labelStyle: AppFonts.font(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
                unselectedLabelStyle: AppFonts.font(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
                tabs: const [
                  Tab(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.people_alt_rounded, size: 16),
                        SizedBox(width: 6),
                        Text('Investor Reports'),
                      ],
                    ),
                  ),
                  Tab(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.trending_up_rounded, size: 16),
                        SizedBox(width: 6),
                        Text('Investment Reports'),
                      ],
                    ),
                  ),
                ],
              ),
              // ── Inner: Passbook Tabs ──
              TabBar(
                controller: _tabController,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                indicatorColor: Colors.white,
                indicatorWeight: 2,
                labelStyle: AppFonts.font(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
                unselectedLabelStyle: AppFonts.font(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
                tabs: const [
                  Tab(
                    icon: Icon(Icons.menu_book_rounded, size: 16),
                    text: 'Payout Passbook',
                  ),
                  Tab(
                    icon: Icon(Icons.assignment_return_rounded, size: 16),
                    text: 'Return Passbook',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          // 🌟 TOP SUMMARY ROW: 3 Clean White Banking Metric Cards
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.cardBorder),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.navy.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildHeaderMetricCard(
                    title: 'TOTAL INVESTED',
                    value: currencyFormat.format(totalInvested),
                    color: AppTheme.navy,
                    bgTint: const Color(0xFFF1F6FA),
                    borderTint: const Color(0xFFD4E3F0),
                    icon: Icons.account_balance_wallet_outlined,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildHeaderMetricCard(
                    title: isInvestor ? 'ACTIVE CAPITAL' : 'ACTIVE BALANCE',
                    value: currencyFormat.format(activeCapital),
                    color: AppTheme.teal,
                    bgTint: const Color(0xFFE8FAF4),
                    borderTint: const Color(0xFFA7F3D0),
                    icon: Icons.trending_up_rounded,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildHeaderMetricCard(
                    title: isInvestor ? 'TOTAL PAID OUT' : 'TOTAL RECEIVED',
                    value: currencyFormat.format(totalPaidOut),
                    color: AppTheme.tealDark,
                    bgTint: const Color(0xFFF0F7FD),
                    borderTint: const Color(0xFFD4E3F0),
                    icon: Icons.verified_outlined,
                  ),
                ),
              ],
            ),
          ),

          // 🌟 Responsive Multi-Column Grid of Cards with Clean Overlay Boxes
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 1. Payout Reports
                Column(
                  children: [
                    const SizedBox(height: 10),
                    _buildFilterBar(
                      selected: _payoutFilter,
                      isPayouts: true,
                      onChanged: (v) => setState(() => _payoutFilter = v),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: _buildPayoutCustomerPassbooks(
                        _applyPayoutFilter(currentPayouts),
                        isInvestor,
                        provider,
                      ),
                    ),
                  ],
                ),
                // 2. Principal Return Reports
                Column(
                  children: [
                    const SizedBox(height: 10),
                    _buildFilterBar(
                      selected: _returnFilter,
                      isPayouts: false,
                      onChanged: (v) => setState(() => _returnFilter = v),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: _buildReturnCustomerPassbooks(
                        _applyReturnFilter(currentReturns),
                        isInvestor,
                        provider,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderMetricCard({
    required String title,
    required String value,
    required Color color,
    required Color bgTint,
    required Color borderTint,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: bgTint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderTint, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  title,
                  style: AppFonts.font(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.slate,
                    letterSpacing: 0.4,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: AppFonts.font(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: color,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildPayoutCustomerPassbooks(
    List<Payout> payouts,
    bool isInvestor,
    AppProvider provider,
  ) {
    if (payouts.isEmpty) {
      return _buildEmptyReport(
        _payoutFilter == 'All'
            ? (isInvestor
                  ? 'No investor payout records found'
                  : 'No investment payout records found')
            : 'No payouts for selected period',
        isPayouts: true,
      );
    }

    final grouped = <int, List<Payout>>{};
    for (final payout in payouts) {
      grouped.putIfAbsent(payout.customerId, () => []).add(payout);
    }
    final customerIds = grouped.keys.toList()
      ..sort((a, b) {
        final aName = grouped[a]!.first.customerName ?? '';
        final bName = grouped[b]!.first.customerName ?? '';
        return aName.toLowerCase().compareTo(bName.toLowerCase());
      });

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: customerIds.length,
      itemBuilder: (context, index) {
        final customerId = customerIds[index];
        final customerPayouts = grouped[customerId]!;
        final first = customerPayouts.first;
        final paid = customerPayouts.where((p) => p.isPaid).toList();
        final pending = customerPayouts.where((p) => !p.isPaid).toList();
        final details = <MapEntry<String, String>>[
          MapEntry(
            'Paid payouts',
            currencyFormat.format(
              paid.fold(0.0, (sum, p) => sum + p.paidAmount),
            ),
          ),
          MapEntry('Payout transactions', '${customerPayouts.length}'),
        ];
        final customerDetails = provider.customers
            .where((customer) => customer.id == customerId)
            .toList();
        if (customerDetails.isNotEmpty) {
          details.insertAll(0, [
            MapEntry(
              'Total capital',
              currencyFormat.format(customerDetails.first.totalInvested),
            ),
            MapEntry(
              'Active balance',
              currencyFormat.format(customerDetails.first.activePrincipal),
            ),
          ]);
        }
        details.addAll(
          _currentMonthPayoutDetails(
            customerId: customerId,
            provider: provider,
            isInvestor: isInvestor,
          ),
        );

        return _buildPassbookCustomerCard(
          name:
              first.customerName ??
              (isInvestor ? 'Investor' : 'Investment Party'),
          mobile: first.mobileNo ?? '',
          area: first.area ?? '',
          icon: Icons.menu_book_rounded,
          summary: '${paid.length} paid • ${pending.length} pending',
          amountLabel: 'TOTAL PAID',
          amount: currencyFormat.format(
            paid.fold(0.0, (sum, p) => sum + p.paidAmount),
          ),
          onDetails: () => _showCustomerPassbookDetails(
            customerId: customerId,
            name:
                first.customerName ??
                (isInvestor ? 'Investor' : 'Investment Party'),
            mobile: first.mobileNo ?? '',
            area: first.area ?? '',
            title: 'Payout Passbook',
            details: details,
            isInvestor: isInvestor,
            provider: provider,
          ),
          onTransactions: () => _showCustomerTransactionHistory(
            customerId,
            first.customerName ??
                (isInvestor ? 'Investor' : 'Investment Party'),
            isInvestor,
            provider,
          ),
        );
      },
    );
  }

  List<MapEntry<String, String>> _currentMonthPayoutDetails({
    required int customerId,
    required AppProvider provider,
    required bool isInvestor,
  }) {
    Customer? customer;
    for (final candidate in provider.customers) {
      if (candidate.id == customerId &&
          (isInvestor ? candidate.isInvestor : candidate.isInvestment)) {
        customer = candidate;
        break;
      }
    }
    if (customer == null) return const [];

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final currentMonth = DateTime(now.year, now.month);
    final nextMonth = DateTime(now.year, now.month + 1);
    var pendingAmount = 0.0;
    var longestPendingDays = 0;
    DateTime? oldestPendingDueDate;
    final nextPayoutDates = <DateTime>{};

    for (final investment in customer.investments) {
      if (investment.status != 'active' || investment.currentBalance <= 0) {
        continue;
      }

      final dueDate = investment.payoutDateForMonth(now);
      if (dueDate == null) continue;
      if (dueDate.year != currentMonth.year ||
          dueDate.month != currentMonth.month) {
        if (dueDate.isAfter(today)) nextPayoutDates.add(dueDate);
        continue;
      }

      final cyclePayouts = provider.payouts.where((payout) {
        if (payout.investmentId != investment.id ||
            payout.customerId != customerId ||
            (isInvestor ? !payout.isInvestor : !payout.isInvestment)) {
          return false;
        }
        final payoutDueDate = DateTime.tryParse(payout.dueDate);
        return payoutDueDate != null &&
            payoutDueDate.year == currentMonth.year &&
            payoutDueDate.month == currentMonth.month;
      });
      final paidPayout = cyclePayouts
          .where((payout) => payout.isPaid)
          .firstOrNull;

      if (paidPayout != null) {
        final nextDate = investment.payoutDateForMonth(nextMonth);
        if (nextDate != null) nextPayoutDates.add(nextDate);
        continue;
      }

      final pendingPayout = cyclePayouts
          .where((payout) => !payout.isPaid)
          .firstOrNull;
      pendingAmount +=
          pendingPayout?.percentageAmount ?? investment.monthlyPayoutAmount;

      final daysOverdue = today
          .difference(DateTime(dueDate.year, dueDate.month, dueDate.day))
          .inDays;
      if (oldestPendingDueDate == null ||
          dueDate.isBefore(oldestPendingDueDate)) {
        oldestPendingDueDate = dueDate;
        longestPendingDays = daysOverdue > 0 ? daysOverdue : 0;
      } else if (daysOverdue > longestPendingDays) {
        longestPendingDays = daysOverdue;
      }
    }

    final details = <MapEntry<String, String>>[];
    if (pendingAmount > 0 && oldestPendingDueDate != null) {
      final dueDateLabel = DateFormat('yyyy-MM-dd')
          .format(oldestPendingDueDate);
      final pendingDaysLabel = longestPendingDays > 0
          ? '$longestPendingDays day${longestPendingDays == 1 ? '' : 's'} overdue'
          : oldestPendingDueDate.isAfter(today)
          ? '0 days (due in ${oldestPendingDueDate.difference(today).inDays} days)'
          : '0 days (due today)';
      details.addAll([
        MapEntry('Pending payouts', currencyFormat.format(pendingAmount)),
        MapEntry('Pending days', '$pendingDaysLabel • Due $dueDateLabel'),
      ]);
    }
    if (nextPayoutDates.isNotEmpty) {
      final dates = nextPayoutDates.toList()..sort();
      details.add(
        MapEntry(
          'Next payout date',
          dates.map((date) => DateFormat('yyyy-MM-dd').format(date)).join(', '),
        ),
      );
    }
    return details;
  }

  Widget _buildReturnCustomerPassbooks(
    List<PrincipalReturn> returns,
    bool isInvestor,
    AppProvider provider,
  ) {
    if (returns.isEmpty) {
      return _buildEmptyReport(
        _returnFilter == 'All'
            ? (isInvestor
                  ? 'No investor return records found'
                  : 'No investment return records found')
            : 'No returns for selected period',
        isPayouts: false,
      );
    }

    final grouped = <int, List<PrincipalReturn>>{};
    for (final returnRecord in returns) {
      grouped.putIfAbsent(returnRecord.customerId, () => []).add(returnRecord);
    }
    final customerIds = grouped.keys.toList()
      ..sort((a, b) {
        final aName = grouped[a]!.first.customerName ?? '';
        final bName = grouped[b]!.first.customerName ?? '';
        return aName.toLowerCase().compareTo(bName.toLowerCase());
      });

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: customerIds.length,
      itemBuilder: (context, index) {
        final customerId = customerIds[index];
        final customerReturns = grouped[customerId]!
          ..sort((a, b) => b.returnDate.compareTo(a.returnDate));
        final latest = customerReturns.first;
        final name =
            latest.customerName ??
            (isInvestor ? 'Investor' : 'Investment Party');
        final details = <MapEntry<String, String>>[
          MapEntry(
            'Total principal returned',
            currencyFormat.format(
              customerReturns.fold(0.0, (sum, r) => sum + r.returnAmount),
            ),
          ),
          MapEntry('Current balance', currencyFormat.format(latest.newBalance)),
          MapEntry('Return transactions', '${customerReturns.length}'),
        ];
        final customerDetails = provider.customers
            .where((customer) => customer.id == customerId)
            .toList();
        if (customerDetails.isNotEmpty) {
          details.insert(
            0,
            MapEntry(
              'Customer capital',
              currencyFormat.format(customerDetails.first.totalInvested),
            ),
          );
        }

        return _buildPassbookCustomerCard(
          name: name,
          mobile: latest.mobileNo ?? '',
          area: customerDetails.isEmpty ? '' : customerDetails.first.area,
          icon: Icons.assignment_return_rounded,
          summary:
              '${customerReturns.length} return transaction'
              '${customerReturns.length == 1 ? '' : 's'}',
          amountLabel: 'TOTAL RETURNED',
          amount: currencyFormat.format(
            customerReturns.fold(0.0, (sum, r) => sum + r.returnAmount),
          ),
          onDetails: () => _showCustomerPassbookDetails(
            customerId: customerId,
            name: name,
            mobile: latest.mobileNo ?? '',
            area: customerDetails.isEmpty ? '' : customerDetails.first.area,
            title: 'Return Passbook',
            details: details,
            isInvestor: isInvestor,
            provider: provider,
          ),
          onTransactions: () => _showCustomerTransactionHistory(
            customerId,
            name,
            isInvestor,
            provider,
          ),
        );
      },
    );
  }

  Widget _buildEmptyReport(String message, {required bool isPayouts}) {
    final filter = isPayouts ? _payoutFilter : _returnFilter;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isPayouts
                ? Icons.receipt_long_rounded
                : Icons.assignment_return_outlined,
            size: 54,
            color: const Color(0xFFCBD5E1),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: AppFonts.font(
              color: AppTheme.slate,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (filter != 'All') ...[
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: () => setState(() {
                if (isPayouts) {
                  _payoutFilter = 'All';
                } else {
                  _returnFilter = 'All';
                }
              }),
              icon: const Icon(Icons.clear_rounded, size: 16),
              label: Text(
                'Clear filter',
                style: AppFonts.font(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.teal,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPassbookCustomerCard({
    required String name,
    required String mobile,
    required String area,
    required IconData icon,
    required String summary,
    required String amountLabel,
    required String amount,
    required VoidCallback onDetails,
    required VoidCallback onTransactions,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppTheme.cardBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            IconButton.filledTonal(
              tooltip: 'View customer and amount details',
              onPressed: onDetails,
              icon: Icon(icon, color: AppTheme.navy),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: InkWell(
                onTap: onDetails,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: AppFonts.font(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [mobile, area].where((s) => s.isNotEmpty).join(' • '),
                      style: AppFonts.font(
                        fontSize: 11,
                        color: AppTheme.slate,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '$summary  •  $amountLabel: $amount',
                      style: AppFonts.font(
                        fontSize: 11,
                        color: AppTheme.tealDark,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: 'View full payout and return history',
              onPressed: onTransactions,
              icon: const Icon(
                Icons.receipt_long_rounded,
                color: AppTheme.teal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCustomerPassbookDetails({
    required int customerId,
    required String name,
    required String mobile,
    required String area,
    required String title,
    required List<MapEntry<String, String>> details,
    required bool isInvestor,
    required AppProvider provider,
  }) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: AppFonts.font(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.navy,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                name,
                style: AppFonts.font(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.navy,
                ),
              ),
              if (mobile.isNotEmpty || area.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    [mobile, area].where((s) => s.isNotEmpty).join(' • '),
                    style: AppFonts.font(fontSize: 13, color: AppTheme.slate),
                  ),
                ),
              const Divider(height: 24),
              ...details.map(
                (detail) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        detail.key,
                        style: AppFonts.font(
                          fontSize: 13,
                          color: AppTheme.slate,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        detail.value,
                        style: AppFonts.font(
                          fontSize: 13,
                          color: AppTheme.navy,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _showCustomerTransactionHistory(
                    customerId,
                    name,
                    isInvestor,
                    provider,
                  );
                },
                icon: const Icon(Icons.receipt_long_rounded),
                label: const Text('View Full Transaction History'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCustomerTransactionHistory(
    int customerId,
    String name,
    bool isInvestor,
    AppProvider provider,
  ) {
    final payouts = provider.payouts
        .where(
          (p) =>
              p.customerId == customerId &&
              (isInvestor ? p.isInvestor : p.isInvestment),
        )
        .toList();
    final returns = provider.returns
        .where(
          (r) =>
              r.customerId == customerId &&
              (isInvestor ? r.isInvestor : r.isInvestment),
        )
        .toList();
    final transactions = <({DateTime date, Widget widget})>[];

    for (final payout in payouts) {
      final date =
          DateTime.tryParse(payout.paymentDate ?? payout.dueDate) ??
          DateTime(2020);
      transactions.add((
        date: date,
        widget: ListTile(
          leading: Icon(
            payout.isPaid ? Icons.check_circle_rounded : Icons.schedule_rounded,
            color: payout.isPaid ? AppTheme.teal : AppTheme.amberPending,
          ),
          title: Text(
            payout.isPaid ? 'Payout • Paid' : 'Payout • Pending',
            style: AppFonts.font(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppTheme.navy,
            ),
          ),
          subtitle: Text(
            'Due ${payout.dueDate}'
            '${payout.isPaid ? ' • Paid ${payout.paymentDate ?? '-'}' : ''}'
            '${payout.paymentMode == null ? '' : ' • ${payout.paymentMode}'}'
            '${payout.delayDays > 0 ? ' • ${payout.delayDays} days late' : ''}'
            '${payout.notes == null || payout.notes!.isEmpty ? '' : '\n${payout.notes}'}',
            style: AppFonts.font(fontSize: 11, color: AppTheme.slate),
          ),
          trailing: Text(
            currencyFormat.format(
              payout.isPaid ? payout.paidAmount : payout.percentageAmount,
            ),
            style: AppFonts.font(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppTheme.navy,
            ),
          ),
          isThreeLine: true,
        ),
      ));
    }

    for (final returnRecord in returns) {
      final date = DateTime.tryParse(returnRecord.returnDate) ?? DateTime(2020);
      transactions.add((
        date: date,
        widget: ListTile(
          leading: const Icon(
            Icons.assignment_return_rounded,
            color: AppTheme.teal,
          ),
          title: Text(
            'Principal Return',
            style: AppFonts.font(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppTheme.navy,
            ),
          ),
          subtitle: Text(
            '${returnRecord.returnDate} • ${returnRecord.paymentMode}'
            '\nBalance ${currencyFormat.format(returnRecord.previousBalance)}'
            ' → ${currencyFormat.format(returnRecord.newBalance)}'
            '${returnRecord.referenceNo == null || returnRecord.referenceNo!.isEmpty ? '' : '\nRef: ${returnRecord.referenceNo}'}'
            '${returnRecord.notes == null || returnRecord.notes!.isEmpty ? '' : '\n${returnRecord.notes}'}',
            style: AppFonts.font(fontSize: 11, color: AppTheme.slate),
          ),
          trailing: Text(
            currencyFormat.format(returnRecord.returnAmount),
            style: AppFonts.font(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppTheme.navy,
            ),
          ),
          isThreeLine: true,
        ),
      ));
    }
    transactions.sort((a, b) => b.date.compareTo(a.date));

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * 0.78,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Text(
                  '$name • Full History',
                  style: AppFonts.font(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.navy,
                  ),
                ),
              ),
              if (transactions.isEmpty)
                const Expanded(
                  child: Center(child: Text('No transaction history found')),
                )
              else
                Expanded(
                  child: ListView.separated(
                    itemCount: transactions.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, index) => transactions[index].widget,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPayoutReportsGrid(List<Payout> payouts, bool isInvestor) {
    if (payouts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.receipt_long_rounded,
              size: 54,
              color: Color(0xFFCBD5E1),
            ),
            const SizedBox(height: 12),
            Text(
              _payoutFilter == 'All'
                  ? (isInvestor
                        ? 'No investor payout records found'
                        : 'No investment payout records found')
                  : 'No payouts for selected period',
              style: AppFonts.font(
                color: AppTheme.slate,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (_payoutFilter != 'All') ...[
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: () => setState(() => _payoutFilter = 'All'),
                icon: const Icon(Icons.clear_rounded, size: 16),
                label: Text(
                  'Clear filter',
                  style: AppFonts.font(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.teal,
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 700;
        final crossAxisCount = constraints.maxWidth >= 1150
            ? 3
            : (isWide ? 2 : 1);

        if (crossAxisCount > 1) {
          return GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              mainAxisExtent: 215,
            ),
            itemCount: payouts.length,
            itemBuilder: (ctx, i) =>
                _buildPayoutColumnCard(payouts[i], isInvestor),
          );
        } else {
          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: payouts.length,
            itemBuilder: (ctx, i) =>
                _buildPayoutColumnCard(payouts[i], isInvestor),
          );
        }
      },
    );
  }

  Widget _buildPayoutColumnCard(Payout p, bool isInvestor) {
    final isPaid = p.isPaid;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isPaid ? const Color(0xFFA7F3D0) : AppTheme.cardBorder,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.navy.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Card Header Row: Customer Name, Avatar & Status Pill
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    gradient: isPaid
                        ? AppTheme.primaryGradient
                        : const LinearGradient(
                            colors: [Color(0xFF063B70), Color(0xFF008C95)],
                          ),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      p.customerName?.isNotEmpty == true
                          ? p.customerName![0].toUpperCase()
                          : (isInvestor ? 'I' : 'P'),
                      style: AppFonts.font(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.customerName ??
                            (isInvestor ? 'Investor' : 'Investment Party'),
                        style: AppFonts.font(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.navy,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${p.mobileNo ?? ""} • ${p.area ?? ""}',
                        style: AppFonts.font(
                          fontSize: 11,
                          color: AppTheme.slate,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isPaid
                        ? const Color(0xFFE8FAF4)
                        : const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isPaid
                          ? const Color(0xFFA7F3D0)
                          : const Color(0xFFFDE68A),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isPaid
                            ? Icons.check_circle_rounded
                            : Icons.hourglass_top_rounded,
                        size: 12,
                        color: isPaid ? AppTheme.teal : const Color(0xFFD97706),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isPaid ? 'PAID' : 'PENDING',
                        style: AppFonts.font(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: isPaid
                              ? AppTheme.teal
                              : const Color(0xFFD97706),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Internal Column Attributes Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Principal Amount',
                        style: AppFonts.font(
                          fontSize: 11,
                          color: AppTheme.slate,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        currencyFormat.format(p.principalAmount),
                        style: AppFonts.font(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.navy,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Return Rate',
                        style: AppFonts.font(
                          fontSize: 11,
                          color: AppTheme.slate,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${p.percentageValue}%',
                        style: AppFonts.font(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.teal,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Scheduled Due',
                        style: AppFonts.font(
                          fontSize: 11,
                          color: AppTheme.slate,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        p.dueDate,
                        style: AppFonts.font(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.navy,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // 🌟 HIGHLIGHTED OVERLAY BOX (Screenshot 2 Theme)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isPaid
                  ? AppTheme.overlayPaidBg
                  : AppTheme.overlayPendingBg,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(20),
              ),
              border: Border(
                top: BorderSide(
                  color: isPaid
                      ? const Color(0xFFA7F3D0)
                      : AppTheme.overlayBorder,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isPaid ? 'PAID AMOUNT' : 'DUE PAYOUT AMOUNT',
                        style: AppFonts.font(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isPaid ? AppTheme.teal : AppTheme.navy,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        currencyFormat.format(
                          isPaid ? p.paidAmount : p.percentageAmount,
                        ),
                        style: AppFonts.font(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: isPaid ? AppTheme.tealDark : AppTheme.navy,
                        ),
                      ),
                      if (isPaid)
                        Text(
                          'Paid on ${p.paymentDate ?? "-"} via ${p.paymentMode ?? "Cash"}',
                          style: AppFonts.font(
                            fontSize: 11,
                            color: AppTheme.teal,
                            fontWeight: FontWeight.w600,
                          ),
                        )
                      else
                        Text(
                          'Monthly payout schedule',
                          style: AppFonts.font(
                            fontSize: 11,
                            color: AppTheme.slate,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      if (isPaid && p.delayDays > 0)
                        Text(
                          'Late by ${p.delayDays} day${p.delayDays == 1 ? '' : 's'}',
                          style: AppFonts.font(
                            fontSize: 11,
                            color: AppTheme.amberPending,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isPaid
                        ? const Color(0xFFD1FAE5)
                        : const Color(0xFFE0EDF8),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isPaid
                        ? Icons.check_rounded
                        : Icons.pending_actions_rounded,
                    size: 18,
                    color: isPaid ? AppTheme.teal : AppTheme.navy,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReturnReportsGrid(
    List<PrincipalReturn> returns,
    bool isInvestor,
  ) {
    if (returns.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.assignment_return_outlined,
              size: 54,
              color: Color(0xFFCBD5E1),
            ),
            const SizedBox(height: 12),
            Text(
              _returnFilter == 'All'
                  ? (isInvestor
                        ? 'No investor return records found'
                        : 'No investment return records found')
                  : 'No returns for selected period',
              style: AppFonts.font(
                color: AppTheme.slate,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (_returnFilter != 'All') ...[
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: () => setState(() => _returnFilter = 'All'),
                icon: const Icon(Icons.clear_rounded, size: 16),
                label: Text(
                  'Clear filter',
                  style: AppFonts.font(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.teal,
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 700;
        final crossAxisCount = constraints.maxWidth >= 1150
            ? 3
            : (isWide ? 2 : 1);

        if (crossAxisCount > 1) {
          return GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              mainAxisExtent: 215,
            ),
            itemCount: returns.length,
            itemBuilder: (ctx, i) =>
                _buildReturnColumnCard(returns[i], isInvestor),
          );
        } else {
          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: returns.length,
            itemBuilder: (ctx, i) =>
                _buildReturnColumnCard(returns[i], isInvestor),
          );
        }
      },
    );
  }

  Widget _buildReturnColumnCard(PrincipalReturn r, bool isInvestor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.cardBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppTheme.navy.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Row
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.rotate_left_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.customerName ??
                            (isInvestor ? 'Investor' : 'Investment Party'),
                        style: AppFonts.font(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.navy,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Date: ${r.returnDate} • Mode: ${r.paymentMode}',
                        style: AppFonts.font(
                          fontSize: 11,
                          color: AppTheme.slate,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8FAF4),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: Text(
                    'PRINCIPAL RETURN',
                    style: AppFonts.font(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.teal,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Balances Column Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Previous Balance',
                        style: AppFonts.font(
                          fontSize: 11,
                          color: AppTheme.slate,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        currencyFormat.format(r.previousBalance),
                        style: AppFonts.font(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.navy,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'New Active Balance',
                        style: AppFonts.font(
                          fontSize: 11,
                          color: AppTheme.slate,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        currencyFormat.format(r.newBalance),
                        style: AppFonts.font(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.teal,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Next Mo. Payout',
                        style: AppFonts.font(
                          fontSize: 11,
                          color: AppTheme.slate,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        currencyFormat.format(r.newMonthlyPayout),
                        style: AppFonts.font(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.navy,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // 🌟 THE OVERLAY BOX (Highlighted Tinted Container at bottom of Card)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.overlayPendingBg,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(20),
              ),
              border: Border(top: BorderSide(color: AppTheme.overlayBorder)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'RETURNED CAPITAL',
                        style: AppFonts.font(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.teal,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '- ${currencyFormat.format(r.returnAmount)}',
                        style: AppFonts.font(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.navy,
                        ),
                      ),
                      if (r.referenceNo != null && r.referenceNo!.isNotEmpty)
                        Text(
                          'Ref: ${r.referenceNo}',
                          style: AppFonts.font(
                            fontSize: 11,
                            color: AppTheme.slate,
                            fontWeight: FontWeight.w600,
                          ),
                        )
                      else
                        Text(
                          'Active balance dynamically reduced',
                          style: AppFonts.font(
                            fontSize: 11,
                            color: AppTheme.slate,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0EDF8),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.overlayBorder),
                  ),
                  child: const Icon(
                    Icons.arrow_downward_rounded,
                    size: 18,
                    color: AppTheme.teal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
