import 'package:flutter/material.dart';

import '../utils/app_theme.dart';

import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/payout.dart';
import '../providers/app_provider.dart';
import 'capital_screen.dart';
import 'payouts_screen.dart';
import 'returns_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedFilterIndex = 0; // 0: Today, 1: Next Week, 2: This Month
  int _navIndex = 0;
  int _reportCapitalTabIndex = 0;
  int _reportPassbookTabIndex = 0;
  String _reportFilter = 'All';

  final currencyFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AppProvider>(context, listen: false).refreshAllData();
    });
  }

  void _showMarkPaidModal(Payout payout) {
    final provider = Provider.of<AppProvider>(context, listen: false);

    // A payment belongs to its scheduled due month, even when paid early.
    final alreadyPaidThisMonth = provider.paidPayouts.any((p) {
      if (p.investmentId != payout.investmentId) return false;
      final paidDue = DateTime.tryParse(p.dueDate);
      final targetDue = DateTime.tryParse(payout.dueDate);
      return paidDue != null &&
          targetDue != null &&
          paidDue.year == targetDue.year &&
          paidDue.month == targetDue.month;
    });

    if (alreadyPaidThisMonth) {
      final dueMonth = DateTime.tryParse(payout.dueDate) ?? DateTime.now();
      final months = [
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
      final monthLabel = '${months[dueMonth.month - 1]} ${dueMonth.year}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${payout.customerName ?? "Investor"} already paid for $monthLabel! Only 1 payout per month per investment.',
          ),
          backgroundColor: Colors.amber.shade900,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      return;
    }

    final dateController = TextEditingController(
      text: DateFormat('yyyy-MM-dd').format(DateTime.now()),
    );
    final amountController = TextEditingController(
      text: payout.percentageAmount.toStringAsFixed(2),
    );
    final refController = TextEditingController();
    final notesController = TextEditingController();
    String selectedMode = 'UPI / GPay';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.navy.withOpacity(0.12),
                    blurRadius: 30,
                    offset: const Offset(0, -6),
                  ),
                ],
              ),
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 14,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppTheme.mintLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppTheme.mint),
                              ),
                              child: const Icon(
                                Icons.check_circle_rounded,
                                color: AppTheme.teal,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Record Payout Payment',
                              style: AppFonts.font(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.navy,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppTheme.textSecondary,
                          ),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.overlayPendingBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.overlayBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                payout.customerName ?? 'Investor',
                                style: AppFonts.font(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                  color: AppTheme.navy,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.mintLight,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppTheme.mint),
                                ),
                                child: Text(
                                  'Rate: ${payout.percentageValue}%',
                                  style: AppFonts.font(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.teal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Active Principal: ${currencyFormat.format(payout.principalAmount)}',
                            style: AppFonts.font(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Divider(height: 14, color: Color(0xFFD4E3F0)),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Due Return Amount:',
                                style: AppFonts.font(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              Text(
                                currencyFormat.format(payout.percentageAmount),
                                style: AppFonts.font(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: AppTheme.teal,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Payment Date',
                      style: AppFonts.font(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: dateController,
                      readOnly: true,
                      style: AppFonts.font(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.navy,
                      ),
                      decoration: const InputDecoration(
                        suffixIcon: Icon(
                          Icons.calendar_month_rounded,
                          color: AppTheme.teal,
                        ),
                      ),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setModalState(() {
                            dateController.text = DateFormat('yyyy-MM-dd')
                                .format(picked);
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Payment Mode',
                      style: AppFonts.font(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: selectedMode,
                      dropdownColor: Colors.white,
                      style: AppFonts.font(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.navy,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Cash', child: Text('💵 Cash')),
                        DropdownMenuItem(
                          value: 'UPI / GPay',
                          child: Text('📱 UPI / GPay / PhonePe'),
                        ),
                        DropdownMenuItem(
                          value: 'Bank Transfer',
                          child: Text('🏦 Bank Transfer (NEFT/IMPS)'),
                        ),
                        DropdownMenuItem(
                          value: 'Cheque',
                          child: Text('📑 Cheque'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null)
                          setModalState(() => selectedMode = val);
                      },
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Paid Amount (₹)',
                      style: AppFonts.font(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: AppFonts.font(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                      decoration: const InputDecoration(
                        prefixIcon: Icon(
                          Icons.currency_rupee_rounded,
                          color: AppTheme.teal,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Reference / Transaction ID (Optional)',
                      style: AppFonts.font(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: refController,
                      style: AppFonts.font(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.navy,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'e.g. UPI-9283742910',
                      ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(26),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.teal.withOpacity(0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(26),
                          ),
                        ),
                        onPressed: () async {
                          final cleanAmt = amountController.text
                              .replaceAll(',', '')
                              .replaceAll('₹', '')
                              .replaceAll('Rs', '')
                              .replaceAll(' ', '')
                              .trim();
                          final paidAmt =
                              double.tryParse(cleanAmt) ??
                              payout.percentageAmount;
                          final provider = Provider.of<AppProvider>(
                            context,
                            listen: false,
                          );
                          final ok = await provider.markPayoutAsPaid(
                            payoutId: payout.id,
                            paymentDate: dateController.text.trim(),
                            paymentMode: selectedMode,
                            paidAmount: paidAmt,
                            reference: refController.text.trim(),
                            notes: notesController.text.trim(),
                          );
                          if (ok && mounted) {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Payout to ${payout.customerName} saved as PAID!',
                                ),
                                backgroundColor: AppTheme.teal,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            );
                          } else if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  (provider.errorMessage?.isNotEmpty == true)
                                      ? provider.errorMessage!
                                      : 'Failed to update payout',
                                ),
                                backgroundColor: Colors.redAccent,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            );
                          }
                        },
                        child: Text(
                          'Confirm & Save as Paid',
                          style: AppFonts.font(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openReport({
    required int capitalTabIndex,
    required int passbookTabIndex,
  }) {
    setState(() {
      _reportCapitalTabIndex = capitalTabIndex;
      _reportPassbookTabIndex = passbookTabIndex;
      _reportFilter = 'All';
      _navIndex = 4;
    });
  }

  Widget _buildDashboardContent(AppProvider provider) {
    List<Payout> currentList;
    String filterLabel;
    if (_selectedFilterIndex == 0) {
      currentList = provider.todayPayouts;
      filterLabel = "Today (${DateFormat('dd MMM').format(DateTime.now())})";
    } else if (_selectedFilterIndex == 1) {
      currentList = provider.nextWeekPayouts;
      filterLabel = "Next Week";
    } else {
      currentList = provider.thisMonthPayouts;
      filterLabel =
          "This Month (${DateFormat('MMMM yyyy').format(DateTime.now())})";
    }

    return Container(
      color: AppTheme.bgLight,
      child: RefreshIndicator(
        onRefresh: provider.refreshAllData,
        color: AppTheme.teal,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 🌟 1. SIGNATURE NAVY TOP HEADER (Navy #063B70 -> Teal #008C95)
              Container(
                decoration: const BoxDecoration(
                  gradient: AppTheme.headerGradient,
                ),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 44,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(13),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.22),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Image.asset(
                                'assets/images/payout_logo.png',
                                height: 32,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Image.asset(
                                  'assets/images/site_logo.png',
                                  height: 32,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: AppTheme.mint,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Operator: ${provider.currentUser?.fullName ?? "Staff"}',
                                  style: AppFonts.font(
                                    fontSize: 12,
                                    color: Colors.white.withOpacity(0.85),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.18),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: const Icon(
                              Icons.tune_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const SettingsScreen(),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // 🌟 2. HERO LUXURY BALANCE CARD
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF04284D),
                            Color(0xFF063B70),
                            Color(0xFF008C95),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.2),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.navy.withOpacity(0.28),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.shield_outlined,
                                    size: 14,
                                    color: AppTheme.mint,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'ACTIVE PRINCIPAL CAPITAL',
                                    style: AppFonts.font(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white.withOpacity(0.85),
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.mint.withOpacity(0.22),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: AppTheme.mint,
                                    width: 1,
                                  ),
                                ),
                                child: Text(
                                  'ACTIVE',
                                  style: AppFonts.font(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: AppTheme.mint,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            currencyFormat.format(
                              provider.totalActivePrincipal,
                            ),
                            style: AppFonts.font(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _buildCapitalBreakdown(
                            label: 'Investor Active Principal',
                            amount: provider.totalInvestorActivePrincipal,
                          ),
                          const SizedBox(height: 5),
                          _buildCapitalBreakdown(
                            label: 'Investment Active Principal',
                            amount: provider.totalInvestmentActivePrincipal,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Total Lifetime Capital: ${currencyFormat.format(provider.totalInvestedAmount)}',
                            style: AppFonts.font(
                              fontSize: 12,
                              color: Colors.white.withOpacity(0.75),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Divider(height: 22, color: Colors.white24),

                          // Clickable Capital Banner
                          GestureDetector(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const CapitalScreen(),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.2),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: _buildActiveCountMetric(
                                          icon: Icons.people_alt_rounded,
                                          label: 'Active Investors',
                                          count: provider.totalInvestorsCount,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: _buildActiveCountMetric(
                                          icon: Icons.trending_up_rounded,
                                          label: 'Active Investments',
                                          count: provider
                                              .totalActiveInvestmentCount,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'View All',
                                          style: AppFonts.font(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.mint,
                                          ),
                                        ),
                                        const Icon(
                                          Icons.chevron_right_rounded,
                                          size: 17,
                                          color: AppTheme.mint,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Capital-specific pending payouts and principal returns.
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _buildDashboardMetricCard(
                            title: 'Investor Pending Payout',
                            value: provider.totalPendingInvestorPayoutsAmount,
                            count: provider.pendingInvestorPayouts.length,
                            icon: Icons.hourglass_top_rounded,
                            backgroundColor: const Color(0xFFEAF4FF),
                            accentColor: const Color(0xFF2878C7),
                            onTap: () => _openReport(
                              capitalTabIndex: 0,
                              passbookTabIndex: 0,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildDashboardMetricCard(
                            title: 'Investment Payout Due',
                            value: provider.totalPendingInvestmentPayoutsAmount,
                            count: provider.pendingInvestmentPayouts.length,
                            icon: Icons.hourglass_top_rounded,
                            backgroundColor: const Color(0xFFE8F8F5),
                            accentColor: const Color(0xFF008C78),
                            onTap: () => _openReport(
                              capitalTabIndex: 1,
                              passbookTabIndex: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildDashboardMetricCard(
                            title: 'Investor Return Capital',
                            value: provider.totalInvestorActivePrincipal,
                            count: provider.investorCustomers.length,
                            icon: Icons.currency_exchange_rounded,
                            backgroundColor: const Color(0xFFFFF5E8),
                            accentColor: const Color(0xFFCA7A14),
                            onTap: () => _openReport(
                              capitalTabIndex: 0,
                              passbookTabIndex: 1,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildDashboardMetricCard(
                            title: 'Investment Return Capital',
                            value: provider.totalInvestmentActivePrincipal,
                            count: provider.investmentCustomers.length,
                            icon: Icons.currency_exchange_rounded,
                            backgroundColor: const Color(0xFFF3EEFF),
                            accentColor: const Color(0xFF7551B8),
                            onTap: () => _openReport(
                              capitalTabIndex: 1,
                              passbookTabIndex: 1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Payout Schedule Summary',
                      style: AppFonts.font(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _buildPayoutSummaryCard(
                            title: 'Investor Capital',
                            firstLabel: 'Received',
                            firstValue: provider.totalInvestorInvestedAmount,
                            secondLabel: 'Payouts paid',
                            secondValue:
                                provider.totalInvestorPaidPayoutsAmount,
                            icon: Icons.people_alt_rounded,
                            onTap: () => _openReport(
                              capitalTabIndex: 0,
                              passbookTabIndex: 0,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildPayoutSummaryCard(
                            title: 'Investment Capital',
                            firstLabel: 'Invested',
                            firstValue: provider.totalInvestmentInvestedAmount,
                            secondLabel: 'Payouts received',
                            secondValue:
                                provider.totalInvestmentPaidPayoutsAmount,
                            icon: Icons.trending_up_rounded,
                            onTap: () => _openReport(
                              capitalTabIndex: 1,
                              passbookTabIndex: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 🌟 4. PAYOUT SCHEDULE TITLE & SEGMENTED FILTER TABS
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 4,
                              height: 18,
                              decoration: BoxDecoration(
                                gradient: AppTheme.primaryGradient,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Payout Schedule',
                              style: AppFonts.font(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.navy,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.overlayPendingBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppTheme.overlayBorder),
                          ),
                          child: Text(
                            '${currentList.length} Items',
                            style: AppFonts.font(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.teal,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Segmented Tabs: Today / Next Week / This Month
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.cardBorder),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.navy.withOpacity(0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          _buildSegmentTab(
                            0,
                            'Today',
                            provider.todayPayouts.length,
                          ),
                          _buildSegmentTab(
                            1,
                            'Next Week',
                            provider.nextWeekPayouts.length,
                          ),
                          _buildSegmentTab(
                            2,
                            'This Month',
                            provider.thisMonthPayouts.length,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 🌟 5. DASHBOARD PAYOUT CARDS (CLEAN WHITE + HIGHLIGHTED OVERLAY BOX)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: currentList.isEmpty
                    ? Container(
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.cardBorder),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.navy.withOpacity(0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 48,
                              color: AppTheme.teal,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No payouts scheduled for $filterLabel',
                              style: AppFonts.font(
                                color: AppTheme.textSecondary,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: currentList.length,
                        itemBuilder: (ctx, i) {
                          final p = currentList[i];
                          return _buildDashboardScheduleCard(p);
                        },
                      ),
              ),
              const SizedBox(height: 36),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCapitalBreakdown({
    required String label,
    required double amount,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppFonts.font(
            fontSize: 12,
            color: Colors.white.withOpacity(0.82),
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          currencyFormat.format(amount),
          style: AppFonts.font(
            fontSize: 13,
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildActiveCountMetric({
    required IconData icon,
    required String label,
    required int count,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16, color: AppTheme.mint),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.font(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Padding(
          padding: const EdgeInsets.only(left: 22),
          child: Text(
            '$count',
            style: AppFonts.font(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: AppTheme.mint,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDashboardMetricCard({
    required String title,
    required double value,
    required int count,
    required IconData icon,
    required Color backgroundColor,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [backgroundColor, Colors.white],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accentColor.withValues(alpha: 0.18)),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(13, 12, 13, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(icon, size: 16, color: accentColor),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        title,
                        style: AppFonts.font(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textSecondary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Text(
                  currencyFormat.format(value),
                  style: AppFonts.font(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.navy,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '$count records',
                          style: AppFonts.font(
                            fontSize: 10,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        'View report',
                        style: AppFonts.font(
                          fontSize: 10,
                          color: accentColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 12,
                        color: accentColor,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPayoutSummaryCard({
    required String title,
    required String firstLabel,
    required double firstValue,
    required String secondLabel,
    required double secondValue,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 16, color: AppTheme.teal),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      style: AppFonts.font(
                        fontSize: 12,
                        color: AppTheme.navy,
                        fontWeight: FontWeight.w800,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _buildSummaryAmount(firstLabel, firstValue),
              const SizedBox(height: 8),
              _buildSummaryAmount(secondLabel, secondValue),
              const SizedBox(height: 8),
              Text(
                'Tap to view report  ›',
                style: AppFonts.font(
                  fontSize: 10,
                  color: AppTheme.teal,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryAmount(String label, double amount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppFonts.font(
            fontSize: 10,
            color: AppTheme.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          currencyFormat.format(amount),
          style: AppFonts.font(
            fontSize: 13,
            color: AppTheme.navy,
            fontWeight: FontWeight.w900,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildSegmentTab(int index, String title, int count) {
    final isSelected = _selectedFilterIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedFilterIndex = index;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            gradient: isSelected ? AppTheme.primaryGradient : null,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppTheme.teal.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                style: AppFonts.font(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? Colors.white : AppTheme.textSecondary,
                ),
              ),
              if (count > 0) ...[
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white.withOpacity(0.25)
                        : const Color(0xFFF1F6FA),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$count',
                    style: AppFonts.font(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: isSelected ? Colors.white : AppTheme.navy,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // 🌟 UNIQUE DASHBOARD PAYOUT CARD DESIGN (Clean White + Light Banking Overlay Box)
  Widget _buildDashboardScheduleCard(Payout p) {
    final isPaid = p.isPaid;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.cardBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppTheme.navy.withOpacity(0.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Card Header: Investor Name, Phone & Status
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: isPaid
                        ? AppTheme.mintTealGradient
                        : AppTheme.primaryGradient,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      p.customerName?.isNotEmpty == true
                          ? p.customerName![0].toUpperCase()
                          : 'I',
                      style: AppFonts.font(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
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
                        p.customerName ?? 'Investor',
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
                          color: AppTheme.textSecondary,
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
                        ? AppTheme.greenPaidBg
                        : AppTheme.amberPendingBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isPaid
                          ? AppTheme.greenPaidBorder
                          : AppTheme.amberPendingBorder,
                    ),
                  ),
                  child: Text(
                    isPaid ? 'PAID' : 'PENDING',
                    style: AppFonts.font(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: isPaid
                          ? AppTheme.greenPaid
                          : AppTheme.amberPending,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Middle Attributes
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Principal Capital',
                        style: AppFonts.font(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        currencyFormat.format(p.principalAmount),
                        style: AppFonts.font(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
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
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${p.percentageValue}%',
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
                        'Due Date',
                        style: AppFonts.font(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        p.dueDate,
                        style: AppFonts.font(
                          fontSize: 12,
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

          // 🌟 THE HIGHLIGHTED OVERLAY BOX (NAVY + TEAL + MINT THEME)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                  width: 1.2,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isPaid ? 'PAID AMOUNT' : 'DUE PAYOUT AMOUNT',
                      style: AppFonts.font(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.teal,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      currencyFormat.format(
                        isPaid ? p.paidAmount : p.percentageAmount,
                      ),
                      style: AppFonts.font(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.navy,
                      ),
                    ),
                    if (isPaid)
                      Text(
                        'Paid on ${p.paymentDate ?? "-"} via ${p.paymentMode ?? "Cash"}',
                        style: AppFonts.font(
                          fontSize: 11,
                          color: const Color(0xFF059669),
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    else
                      Text(
                        'Monthly payout schedule',
                        style: AppFonts.font(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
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
                if (!isPaid)
                  // 🌟 Signature Navy -> Teal -> Mint Gradient Pill Button
                  Container(
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.teal.withOpacity(0.32),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      onPressed: () => _showMarkPaidModal(p),
                      icon: const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                      label: Text(
                        'Pay Now',
                        style: AppFonts.font(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: AppTheme.greenPaid,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.verified_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppProvider>(context);

    final pages = [
      _buildDashboardContent(provider),
      const CapitalScreen(),
      const PayoutsScreen(),
      const ReturnsScreen(),
      ReportsScreen(
        key: ValueKey(
          'reports-$_reportCapitalTabIndex-$_reportPassbookTabIndex-$_reportFilter',
        ),
        initialCapitalTabIndex: _reportCapitalTabIndex,
        initialPassbookTabIndex: _reportPassbookTabIndex,
        initialFilter: _reportFilter,
      ),
    ];

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: SafeArea(child: pages[_navIndex]),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(
            top: BorderSide(color: Color(0xFFE2E8F0), width: 1.2),
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.navy.withOpacity(0.06),
              blurRadius: 12,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _navIndex,
          onTap: (i) => setState(() => _navIndex = i),
          backgroundColor: Colors.white,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: AppTheme.navy,
          unselectedItemColor: AppTheme.textSecondary,
          selectedLabelStyle: AppFonts.font(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: AppTheme.navy,
          ),
          unselectedLabelStyle: AppFonts.font(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppTheme.textSecondary,
          ),
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Dashboard',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.account_balance_outlined),
              activeIcon: Icon(Icons.account_balance_rounded),
              label: 'Capital',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.currency_rupee_rounded),
              activeIcon: Icon(Icons.currency_rupee_rounded),
              label: 'Payouts',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.rotate_left_rounded),
              activeIcon: Icon(Icons.rotate_left_rounded),
              label: 'Returns',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long_rounded),
              label: 'Reports',
            ),
          ],
        ),
      ),
    );
  }
}
