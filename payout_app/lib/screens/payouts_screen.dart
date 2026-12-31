import 'package:flutter/material.dart';

import '../utils/app_theme.dart';

import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/payout.dart';
import '../providers/app_provider.dart';

class PayoutsScreen extends StatefulWidget {
  const PayoutsScreen({super.key});

  @override
  State<PayoutsScreen> createState() => _PayoutsScreenState();
}

class _PayoutsScreenState extends State<PayoutsScreen>
    with TickerProviderStateMixin {
  late TabController _capitalTabController;
  late TabController _tabController;
  final currencyFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  @override
  void initState() {
    super.initState();
    _capitalTabController = TabController(length: 2, vsync: this);
    _capitalTabController.addListener(() {
      setState(() {});
    });
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _capitalTabController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  String _monthLabel(DateTime d) {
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

  String _formatDate(String? raw) {
    if (raw == null || raw.isEmpty) return '—';
    final d = DateTime.tryParse(raw);
    if (d == null) return raw;
    return DateFormat('dd MMM yyyy').format(d);
  }

  // ─── Group payouts by investmentId ─────────────────────────────────────────
  /// For the PENDING tab: group pending payouts by investment, one card per investment.
  /// The card shows the pending entry for this month.
  Map<int, Payout> _groupPendingByInvestment(List<Payout> pending) {
    final map = <int, Payout>{};
    for (final p in pending) {
      // Keep the most recent due_date per investment
      if (!map.containsKey(p.investmentId)) {
        map[p.investmentId] = p;
      } else {
        final existing = map[p.investmentId]!;
        final existingDate = DateTime.tryParse(existing.dueDate);
        final newDate = DateTime.tryParse(p.dueDate);
        if (newDate != null &&
            existingDate != null &&
            newDate.isAfter(existingDate)) {
          map[p.investmentId] = p;
        }
      }
    }
    return map;
  }

  /// For the PAID tab: group paid payouts by investment.
  /// The card shows latest paid entry; full history is shown on tap.
  Map<int, List<Payout>> _groupPaidByInvestment(List<Payout> paid) {
    final map = <int, List<Payout>>{};
    for (final p in paid) {
      map.putIfAbsent(p.investmentId, () => []).add(p);
    }
    // Sort each group newest first
    for (final key in map.keys) {
      map[key]!.sort((a, b) {
        final ad = DateTime.tryParse(a.paymentDate ?? a.dueDate);
        final bd = DateTime.tryParse(b.paymentDate ?? b.dueDate);
        if (ad == null || bd == null) return 0;
        return bd.compareTo(ad);
      });
    }
    return map;
  }

  // ─── Mark Paid Modal ────────────────────────────────────────────────────────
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${payout.customerName ?? "Investor"} already paid for ${_monthLabel(dueMonth)}! Only 1 payout per month allowed.',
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

    final dateCtrl = TextEditingController(
      text: DateFormat('yyyy-MM-dd').format(DateTime.now()),
    );
    final amtCtrl = TextEditingController(
      text: payout.percentageAmount.toStringAsFixed(2),
    );
    final refCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String selectedMode = 'UPI / GPay';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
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
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Record Payment',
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
                const Divider(height: 20, color: Color(0xFFE2E8F0)),

                // Investor summary box
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.overlayPendingBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.overlayBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        payout.customerName ?? 'Investor',
                        style: AppFonts.font(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: AppTheme.navy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Investment: ${currencyFormat.format(payout.principalAmount)} • ${payout.percentageValue}% monthly',
                        style: AppFonts.font(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Divider(height: 14, color: Color(0xFFD4E3F0)),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Due Amount:',
                            style: AppFonts.font(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          Text(
                            currencyFormat.format(payout.percentageAmount),
                            style: AppFonts.font(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.teal,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                Text(
                  'Payment Date *',
                  style: AppFonts.font(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.navy,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: dateCtrl,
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
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setModalState(() {
                        dateCtrl.text = DateFormat('yyyy-MM-dd').format(picked);
                      });
                    }
                  },
                ),
                const SizedBox(height: 14),

                Text(
                  'Payment Mode *',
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
                    DropdownMenuItem(value: 'Cheque', child: Text('📑 Cheque')),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setModalState(() => selectedMode = val);
                    }
                  },
                ),
                const SizedBox(height: 14),

                Text(
                  'Paid Amount (₹) *',
                  style: AppFonts.font(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.navy,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: amtCtrl,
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
                  'Reference / Transaction ID',
                  style: AppFonts.font(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.navy,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: refCtrl,
                  style: AppFonts.font(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.navy,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'e.g. UPI-TXN-1294819',
                  ),
                ),
                const SizedBox(height: 14),

                Text(
                  'Notes (Optional)',
                  style: AppFonts.font(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.navy,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: notesCtrl,
                  style: AppFonts.font(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.navy,
                  ),
                  decoration: const InputDecoration(hintText: 'Any remark...'),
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
                      final cleanAmt = amtCtrl.text
                          .replaceAll(',', '')
                          .replaceAll('₹', '')
                          .trim();
                      final paidAmt =
                          double.tryParse(cleanAmt) ?? payout.percentageAmount;
                      final prov = Provider.of<AppProvider>(
                        context,
                        listen: false,
                      );
                      final ok = await prov.markPayoutAsPaid(
                        payoutId: payout.id,
                        paymentDate: dateCtrl.text.trim(),
                        paymentMode: selectedMode,
                        paidAmount: paidAmt,
                        reference: refCtrl.text.trim(),
                        notes: notesCtrl.text.trim(),
                      );
                      if (ok && mounted) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '✅ Payout for ${payout.customerName} marked as PAID!',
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
                              (prov.errorMessage?.isNotEmpty == true)
                                  ? prov.errorMessage!
                                  : 'Failed to record payment',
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
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Full Transaction History Modal (tap on any card) ──────────────────────
  void _showTransactionHistory(
    BuildContext context,
    List<Payout> allPayoutsForInvestment,
    Payout latest,
  ) {
    // Sort: newest first
    final sorted = [...allPayoutsForInvestment]
      ..sort((a, b) {
        final ad = DateTime.tryParse(a.paymentDate ?? a.dueDate);
        final bd = DateTime.tryParse(b.paymentDate ?? b.dueDate);
        if (ad == null || bd == null) return 0;
        return bd.compareTo(ad);
      });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        expand: false,
        builder: (_, scrollCtrl) => Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: AppTheme.navy.withOpacity(0.12),
                blurRadius: 30,
                offset: const Offset(0, -6),
              ),
            ],
          ),
          child: Column(
            children: [
              // Handle
              Padding(
                padding: const EdgeInsets.only(top: 14, bottom: 8),
                child: Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 4,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          latest.customerName?.isNotEmpty == true
                              ? latest.customerName![0].toUpperCase()
                              : 'I',
                          style: AppFonts.font(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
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
                            latest.customerName ?? 'Investor',
                            style: AppFonts.font(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.navy,
                            ),
                          ),
                          Text(
                            '${currencyFormat.format(latest.principalAmount)} • ${latest.percentageValue}% monthly',
                            style: AppFonts.font(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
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
              ),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),

              // Summary strip
              Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _historyStatChip('Total Txns', '${sorted.length}'),
                    _historyStatChip(
                      'Paid',
                      '${sorted.where((p) => p.isPaid).length}',
                    ),
                    _historyStatChip(
                      'Total Paid',
                      currencyFormat.format(
                        sorted
                            .where((p) => p.isPaid)
                            .fold(0.0, (s, p) => s + p.paidAmount),
                      ),
                    ),
                  ],
                ),
              ),

              // Heading
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                child: Row(
                  children: [
                    Container(
                      width: 3,
                      height: 16,
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Full Transaction History',
                      style: AppFonts.font(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                    ),
                  ],
                ),
              ),

              // List
              Expanded(
                child: ListView.builder(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: sorted.length,
                  itemBuilder: (_, i) =>
                      _buildHistoryTxnItem(sorted[i], i, sorted.length),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _historyStatChip(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: AppFonts.font(
            fontSize: 10,
            color: Colors.white.withOpacity(0.8),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppFonts.font(
            fontSize: 13,
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryTxnItem(Payout p, int index, int total) {
    final isPaid = p.isPaid;
    final isLast = index == total - 1;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Timeline column
        Column(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: isPaid ? AppTheme.greenPaid : AppTheme.amberPending,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isPaid ? Icons.check_rounded : Icons.hourglass_top_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
            if (!isLast)
              Container(width: 2, height: 56, color: const Color(0xFFE2E8F0)),
          ],
        ),
        const SizedBox(width: 12),

        // Content
        Expanded(
          child: Container(
            margin: EdgeInsets.only(bottom: isLast ? 0 : 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isPaid ? AppTheme.greenPaidBg : AppTheme.amberPendingBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isPaid
                    ? AppTheme.greenPaidBorder
                    : AppTheme.amberPendingBorder,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isPaid
                          ? 'Paid on ${_formatDate(p.paymentDate)}'
                          : 'Due on ${_formatDate(p.dueDate)}',
                      style: AppFonts.font(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isPaid
                            ? AppTheme.greenPaid
                            : AppTheme.amberPending,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isPaid
                            ? AppTheme.greenPaid
                            : AppTheme.amberPending,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isPaid ? 'PAID' : 'PENDING',
                        style: AppFonts.font(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                if (isPaid && p.delayDays > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Late by ${p.delayDays} day${p.delayDays == 1 ? '' : 's'}',
                      style: AppFonts.font(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.amberPending,
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Amount',
                          style: AppFonts.font(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          currencyFormat.format(
                            isPaid ? p.paidAmount : p.percentageAmount,
                          ),
                          style: AppFonts.font(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.navy,
                          ),
                        ),
                      ],
                    ),
                    if (isPaid && p.paymentMode != null)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Mode',
                            style: AppFonts.font(
                              fontSize: 11,
                              color: AppTheme.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            p.paymentMode!,
                            style: AppFonts.font(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navy,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                if (isPaid &&
                    p.paymentReference != null &&
                    p.paymentReference!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Ref: ${p.paymentReference}',
                    style: AppFonts.font(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                if (p.notes != null && p.notes!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Note: ${p.notes}',
                    style: AppFonts.font(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ─── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppProvider>(context);
    final isInvestor = _capitalTabController.index == 0;
    final pendingPayouts = isInvestor
        ? provider.pendingInvestorPayouts
        : provider.pendingInvestmentPayouts;
    final paidPayouts = isInvestor
        ? provider.paidInvestorPayouts
        : provider.paidInvestmentPayouts;
    final pendingMap = _groupPendingByInvestment(pendingPayouts);
    final paidMap = _groupPaidByInvestment(paidPayouts);

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
        ),
        backgroundColor: Colors.transparent,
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
                'Payout Disbursements',
                overflow: TextOverflow.ellipsis,
                style: AppFonts.font(
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(90),
          child: Column(
            children: [
              // ── Outer: capital type tabs ──
              TabBar(
                controller: _capitalTabController,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white.withOpacity(0.5),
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
                  Tab(text: 'Investor Payouts'),
                  Tab(text: 'Investment Payouts'),
                ],
              ),
              // ── Inner: pending / paid tabs ──
              TabBar(
                controller: _tabController,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white.withOpacity(0.7),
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
                tabs: [
                  Tab(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Pending'),
                        const SizedBox(width: 6),
                        _tabBadge('${pendingMap.length}'),
                      ],
                    ),
                  ),
                  Tab(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Paid'),
                        const SizedBox(width: 6),
                        _tabBadge('${paidMap.length}'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPendingTab(provider, pendingMap, paidPayouts, isInvestor),
          _buildPaidTab(provider, paidMap),
        ],
      ),
    );
  }

  Widget _tabBadge(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.2),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      text,
      style: AppFonts.font(
        fontSize: 11,
        color: Colors.white,
        fontWeight: FontWeight.w900,
      ),
    ),
  );

  // ─── Pending Tab ────────────────────────────────────────────────────────────
  Widget _buildPendingTab(
    AppProvider provider,
    Map<int, Payout> pendingMap,
    List<Payout> paidPayouts,
    bool isInvestor,
  ) {
    final now = DateTime.now();

    // How many investments were paid for the current month in this capital category
    final paidThisMonth = paidPayouts
        .where((p) {
          final dd = DateTime.tryParse(p.dueDate);
          final pd = p.paymentDate != null
              ? DateTime.tryParse(p.paymentDate!)
              : null;
          final ref = dd ?? pd;
          return ref != null && ref.year == now.year && ref.month == now.month;
        })
        .map((p) => p.investmentId)
        .toSet()
        .length;

    if (pendingMap.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFFE8FAF4),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFA7F3D0), width: 2),
              ),
              child: const Icon(
                Icons.check_circle_outline_rounded,
                size: 56,
                color: AppTheme.teal,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'All Paid for ${_monthLabel(now)}! ✅',
              style: AppFonts.font(
                color: AppTheme.teal,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isInvestor
                  ? 'All investors have received their monthly payout.'
                  : 'All investment payouts for this month have been settled.',
              textAlign: TextAlign.center,
              style: AppFonts.font(
                color: AppTheme.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Info banner
        if (paidThisMonth > 0)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFE8FAF4),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFA7F3D0)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: AppTheme.teal,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$paidThisMonth ${isInvestor ? 'investor(s)' : 'investment(s)'} already paid for ${_monthLabel(now)} — hidden from list.',
                    style: AppFonts.font(
                      fontSize: 12,
                      color: AppTheme.tealDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 4),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: pendingMap.length,
            itemBuilder: (ctx, i) {
              final investmentId = pendingMap.keys.elementAt(i);
              final payout = pendingMap[investmentId]!;
              // All payouts for this investment (for history)
              final allForInv = provider.payouts
                  .where((p) => p.investmentId == investmentId)
                  .toList();
              return _buildPendingInvestmentCard(payout, allForInv, provider);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPendingInvestmentCard(
    Payout payout,
    List<Payout> allForInv,
    AppProvider provider,
  ) {
    final totalPaid = allForInv
        .where((p) => p.isPaid)
        .fold(0.0, (s, p) => s + p.paidAmount);
    final txnCount = allForInv.length;

    return GestureDetector(
      onTap: () => _showTransactionHistory(context, allForInv, payout),
      child: Container(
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
            // Top row: avatar + name + "PENDING" badge
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        payout.customerName?.isNotEmpty == true
                            ? payout.customerName![0].toUpperCase()
                            : 'I',
                        style: AppFonts.font(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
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
                          payout.customerName ?? 'Investor',
                          style: AppFonts.font(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.navy,
                          ),
                        ),
                        Text(
                          '${payout.mobileNo ?? ""} • ${payout.area ?? ""}',
                          style: AppFonts.font(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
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
                      color: AppTheme.amberPendingBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.amberPendingBorder),
                    ),
                    child: Text(
                      'PENDING',
                      style: AppFonts.font(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.amberPending,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Middle: investment info
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              child: Row(
                children: [
                  Expanded(
                    child: _infoChip(
                      'Investment',
                      currencyFormat.format(payout.principalAmount),
                    ),
                  ),
                  Expanded(
                    child: _infoChip('Rate', '${payout.percentageValue}%'),
                  ),
                  Expanded(
                    child: _infoChip('Due Date', _formatDate(payout.dueDate)),
                  ),
                ],
              ),
            ),
            // History pill
            if (txnCount > 0)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F6FA),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFD4E3F0)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.history_rounded,
                            size: 13,
                            color: AppTheme.teal,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$txnCount transaction${txnCount > 1 ? "s" : ""} • Total paid: ${currencyFormat.format(totalPaid)}',
                            style: AppFonts.font(
                              fontSize: 11,
                              color: AppTheme.tealDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Tap to view history →',
                      style: AppFonts.font(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 6),

            // Bottom action strip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: AppTheme.overlayPendingBg,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(20),
                ),
                border: Border(
                  top: BorderSide(color: AppTheme.overlayBorder, width: 1.2),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PAYOUT DUE',
                        style: AppFonts.font(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.teal,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        currencyFormat.format(payout.percentageAmount),
                        style: AppFonts.font(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.navy,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(21),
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
                          borderRadius: BorderRadius.circular(21),
                        ),
                      ),
                      icon: const Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                      label: Text(
                        'Record Paid',
                        style: AppFonts.font(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: Colors.white,
                        ),
                      ),
                      onPressed: () => _showMarkPaidModal(payout),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoChip(String label, String value) => Column(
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
        value,
        style: AppFonts.font(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: AppTheme.navy,
        ),
      ),
    ],
  );

  // ─── Paid Tab ───────────────────────────────────────────────────────────────
  Widget _buildPaidTab(AppProvider provider, Map<int, List<Payout>> paidMap) {
    if (paidMap.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.history_rounded, size: 54, color: AppTheme.teal),
            const SizedBox(height: 12),
            Text(
              'No paid payouts recorded yet.',
              style: AppFonts.font(
                color: AppTheme.textSecondary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    // Sort investments by latest payment date (newest first)
    final sortedKeys = paidMap.keys.toList()
      ..sort((a, b) {
        final aLatest = paidMap[a]!.first;
        final bLatest = paidMap[b]!.first;
        final ad = DateTime.tryParse(aLatest.paymentDate ?? aLatest.dueDate);
        final bd = DateTime.tryParse(bLatest.paymentDate ?? bLatest.dueDate);
        if (ad == null || bd == null) return 0;
        return bd.compareTo(ad);
      });

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: sortedKeys.length,
      itemBuilder: (ctx, i) {
        final investmentId = sortedKeys[i];
        final payouts = paidMap[investmentId]!; // sorted newest first
        final latest = payouts.first;
        // All payouts for this investment (pending + paid)
        final allForInv = provider.payouts
            .where((p) => p.investmentId == investmentId)
            .toList();
        return _buildPaidInvestmentCard(latest, payouts, allForInv, provider);
      },
    );
  }

  Widget _buildPaidInvestmentCard(
    Payout latest,
    List<Payout> paidList,
    List<Payout> allForInv,
    AppProvider provider,
  ) {
    final totalPaid = paidList.fold(0.0, (s, p) => s + p.paidAmount);
    final txnCount = paidList.length;

    return GestureDetector(
      onTap: () => _showTransactionHistory(context, allForInv, latest),
      child: Container(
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
            // Top row
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      gradient: AppTheme.mintTealGradient,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        latest.customerName?.isNotEmpty == true
                            ? latest.customerName![0].toUpperCase()
                            : 'I',
                        style: AppFonts.font(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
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
                          latest.customerName ?? 'Investor',
                          style: AppFonts.font(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.navy,
                          ),
                        ),
                        Text(
                          '${latest.mobileNo ?? ""} • ${latest.area ?? ""}',
                          style: AppFonts.font(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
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
                      color: AppTheme.greenPaidBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.greenPaidBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 12,
                          color: AppTheme.greenPaid,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'PAID',
                          style: AppFonts.font(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.greenPaid,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Middle
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              child: Row(
                children: [
                  Expanded(
                    child: _infoChip(
                      'Investment',
                      currencyFormat.format(latest.principalAmount),
                    ),
                  ),
                  Expanded(
                    child: _infoChip('Rate', '${latest.percentageValue}%'),
                  ),
                  Expanded(
                    child: _infoChip(
                      'Last Paid',
                      _formatDate(latest.paymentDate),
                    ),
                  ),
                ],
              ),
            ),
            if (latest.delayDays > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                child: Text(
                  'Last payout was ${latest.delayDays} day${latest.delayDays == 1 ? '' : 's'} late',
                  style: AppFonts.font(
                    fontSize: 11,
                    color: AppTheme.amberPending,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

            // History pill
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.mintLight,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.greenPaidBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.receipt_long_rounded,
                          size: 13,
                          color: AppTheme.teal,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$txnCount payout${txnCount > 1 ? "s" : ""} paid',
                          style: AppFonts.font(
                            fontSize: 11,
                            color: AppTheme.tealDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Tap for full history →',
                    style: AppFonts.font(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            // Bottom strip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: AppTheme.overlayPaidBg,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(20),
                ),
                border: Border(
                  top: BorderSide(color: Color(0xFFA7F3D0), width: 1.2),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'LATEST PAID AMOUNT',
                        style: AppFonts.font(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.teal,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        currencyFormat.format(latest.paidAmount),
                        style: AppFonts.font(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.navy,
                        ),
                      ),
                      Text(
                        '${latest.paymentMode ?? "Cash"} • Total: ${currencyFormat.format(totalPaid)}',
                        style: AppFonts.font(
                          fontSize: 11,
                          color: const Color(0xFF059669),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: const BoxDecoration(
                      color: AppTheme.greenPaid,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
