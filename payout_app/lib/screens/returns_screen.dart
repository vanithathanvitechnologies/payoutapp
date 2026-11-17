import 'package:flutter/material.dart';
import '../utils/app_theme.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/investment.dart';
import '../models/principal_return.dart';
import '../models/payout.dart';
import '../models/customer.dart';
import '../providers/app_provider.dart';

class ReturnsScreen extends StatefulWidget {
  const ReturnsScreen({super.key});

  @override
  State<ReturnsScreen> createState() => _ReturnsScreenState();
}

/// Helper model representing one grouped customer summary in Returns section
class CustomerReturnSummary {
  final int customerId;
  final String customerName;
  final String mobileNo;
  final String area;
  final double totalInvested;
  final double activePrincipal;
  final double totalReturned;
  final double percentageToReturn;
  final List<PrincipalReturn> returns;
  final PrincipalReturn latestReturn;

  CustomerReturnSummary({
    required this.customerId,
    required this.customerName,
    required this.mobileNo,
    required this.area,
    required this.totalInvested,
    required this.activePrincipal,
    required this.totalReturned,
    required this.percentageToReturn,
    required this.returns,
    required this.latestReturn,
  });

  double get monthlyPayout => (activePrincipal * percentageToReturn) / 100.0;
}

/// Unified date-wise transaction item for the timeline sheet
class DatewiseTransactionItem {
  final DateTime date;
  final String dateStr;
  final String type; // 'return' or 'payout_paid' or 'payout_pending'
  final String title;
  final double amount;
  final String paymentMode;
  final String? reference;
  final String? notes;
  final String? extraSubtitle;

  DatewiseTransactionItem({
    required this.date,
    required this.dateStr,
    required this.type,
    required this.title,
    required this.amount,
    required this.paymentMode,
    this.reference,
    this.notes,
    this.extraSubtitle,
  });
}

class _ReturnsScreenState extends State<ReturnsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _capitalTabController;
  final currencyFormat =
      NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

  @override
  void initState() {
    super.initState();
    _capitalTabController = TabController(length: 2, vsync: this);
    _capitalTabController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _capitalTabController.dispose();
    super.dispose();
  }

  String _formatDate(String? raw) {
    if (raw == null || raw.isEmpty) return '—';
    final d = DateTime.tryParse(raw);
    if (d == null) return raw;
    return DateFormat('dd MMM yyyy').format(d);
  }

  // ─── Group Returns by Customer: 1 Entry per Customer ─────────────────────────
  List<CustomerReturnSummary> _getCustomerReturnSummaries(
      List<PrincipalReturn> filteredReturns, List<Customer> filteredCustomers) {
    final Map<int, List<PrincipalReturn>> returnsByCust = {};
    for (final r in filteredReturns) {
      returnsByCust.putIfAbsent(r.customerId, () => []).add(r);
    }

    final summaries = <CustomerReturnSummary>[];

    returnsByCust.forEach((custId, returnList) {
      // Sort newest return first
      returnList.sort((a, b) {
        final ad = DateTime.tryParse(a.returnDate);
        final bd = DateTime.tryParse(b.returnDate);
        if (ad == null || bd == null) return 0;
        return bd.compareTo(ad);
      });

      final latest = returnList.first;
      final totalRet = returnList.fold(0.0, (sum, r) => sum + r.returnAmount);

      // Match customer from filtered customers list if available
      final cust = filteredCustomers.firstWhere(
        (c) => c.id == custId,
        orElse: () => Customer(
          id: custId,
          name: latest.customerName ?? 'Investor #$custId',
          mobileNo: latest.mobileNo ?? '',
          area: '',
          totalInvested: latest.previousBalance +
              (returnList.length == 1 ? latest.returnAmount : 0),
          activePrincipal: latest.newBalance,
        ),
      );

      final totalInv = cust.totalInvested > 0
          ? cust.totalInvested
          : (latest.previousBalance +
              (returnList.length == 1 ? latest.returnAmount : 0));
      final actPrinc =
          cust.activePrincipal > 0 ? cust.activePrincipal : latest.newBalance;
      final rate = latest.percentageToReturn > 0
          ? latest.percentageToReturn
          : (cust.investments.isNotEmpty
              ? cust.investments.first.percentageToReturn
              : 0.0);

      summaries.add(CustomerReturnSummary(
        customerId: custId,
        customerName: cust.name.isNotEmpty
            ? cust.name
            : (latest.customerName ?? 'Investor'),
        mobileNo: cust.mobileNo.isNotEmpty
            ? cust.mobileNo
            : (latest.mobileNo ?? ''),
        area: cust.area,
        totalInvested: totalInv,
        activePrincipal: actPrinc,
        totalReturned: totalRet,
        percentageToReturn: rate,
        returns: returnList,
        latestReturn: latest,
      ));
    });

    // Sort customer entries: most recent return first
    summaries.sort((a, b) {
      final ad = DateTime.tryParse(a.latestReturn.returnDate);
      final bd = DateTime.tryParse(b.latestReturn.returnDate);
      if (ad == null || bd == null) return 0;
      return bd.compareTo(ad);
    });

    return summaries;
  }

  // ─── Record Return Modal ─────────────────────────────────────────────────────
  void _showRecordReturnModal() {
    final provider = Provider.of<AppProvider>(context, listen: false);
    final isInvestor = _capitalTabController.index == 0;
    final filteredCustomers = isInvestor
        ? provider.investorCustomers
        : provider.investmentCustomers;

    final activeEntries = <Map<String, dynamic>>[];
    for (var c in filteredCustomers) {
      for (var inv in c.investments) {
        if (inv.status == 'active' && inv.currentBalance > 0) {
          activeEntries.add({
            'customer': c,
            'investment': inv,
            'label':
                '${c.name} — Bal: ₹${inv.currentBalance.toStringAsFixed(0)} (${inv.percentageToReturn}%)',
          });
        }
      }
    }

    if (activeEntries.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No active investments available for principal return.'),
          backgroundColor: Colors.amber,
        ),
      );
      return;
    }

    Map<String, dynamic>? selectedEntry = activeEntries.first;
    final returnAmtCtrl = TextEditingController(text: '500000');
    final returnDateCtrl = TextEditingController(
        text: DateFormat('yyyy-MM-dd').format(DateTime.now()));
    final refCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String selectedMode = 'Bank Transfer';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final inv = selectedEntry?['investment'] as Investment?;
            final currentBal = inv?.currentBalance ?? 0.0;
            final rate = inv?.percentageToReturn ?? 0.0;
            final cleanRet = returnAmtCtrl.text
                .replaceAll(',', '')
                .replaceAll('₹', '')
                .replaceAll('Rs', '')
                .replaceAll(' ', '')
                .trim();
            final retAmt = double.tryParse(cleanRet) ?? 0.0;
            final newBal = (currentBal - retAmt).clamp(0.0, double.infinity);
            final nextMonthlyPayout = (newBal * rate) / 100.0;

            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(
                      color: Color(0x1A063B70),
                      blurRadius: 20,
                      offset: Offset(0, -4)),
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
                            borderRadius: BorderRadius.circular(10)),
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
                                color: const Color(0xFFE8FAF4),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppTheme.mint),
                              ),
                              child: const Icon(Icons.rotate_left_rounded,
                                  color: AppTheme.teal, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Text('Record Principal Return',
                                style: AppFonts.font(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.navy)),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded,
                              color: AppTheme.textSecondary),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const Divider(height: 20, color: Color(0xFFE2E8F0)),

                    Text('Select Investor & Investment *',
                        style: AppFonts.font(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.navy)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<Map<String, dynamic>>(
                      initialValue: selectedEntry,
                      isExpanded: true,
                      dropdownColor: Colors.white,
                      style: AppFonts.font(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.navy),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF1F6FA),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: Color(0xFFD4E3F0))),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: Color(0xFFD4E3F0))),
                      ),
                      items: activeEntries.map((e) {
                        return DropdownMenuItem<Map<String, dynamic>>(
                          value: e,
                          child: Text(e['label'] as String,
                              overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() {
                            selectedEntry = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 14),

                    Text('Return Amount (₹) *',
                        style: AppFonts.font(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.navy)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: returnAmtCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      style: AppFonts.font(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.navy),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF1F6FA),
                        prefixIcon: const Icon(Icons.currency_rupee_rounded,
                            color: AppTheme.teal),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: Color(0xFFD4E3F0))),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: Color(0xFFD4E3F0))),
                      ),
                      onChanged: (_) => setModalState(() {}),
                    ),
                    const SizedBox(height: 12),

                    // Live calculation box
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.overlayPendingBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.overlayBorder),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Current Active Balance:',
                                  style: AppFonts.font(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.slate)),
                              Text(currencyFormat.format(currentBal),
                                  style: AppFonts.font(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.navy)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('New Balance After Return:',
                                  style: AppFonts.font(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.navy)),
                              Text(currencyFormat.format(newBal),
                                  style: AppFonts.font(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.teal)),
                            ],
                          ),
                          const Divider(height: 16, color: Color(0xFFD4E3F0)),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Next Monthly Payout ($rate%):',
                                  style: AppFonts.font(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.navy)),
                              Text(currencyFormat.format(nextMonthlyPayout),
                                  style: AppFonts.font(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.navy)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    Text('Return Date *',
                        style: AppFonts.font(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.navy)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: returnDateCtrl,
                      readOnly: true,
                      style:
                          AppFonts.font(fontSize: 14, color: AppTheme.navy),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF1F6FA),
                        suffixIcon: const Icon(Icons.calendar_month_rounded,
                            color: AppTheme.teal),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: Color(0xFFD4E3F0))),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: Color(0xFFD4E3F0))),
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
                            returnDateCtrl.text =
                                DateFormat('yyyy-MM-dd').format(picked);
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 14),

                    Text('Payment Mode *',
                        style: AppFonts.font(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.navy)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: selectedMode,
                      dropdownColor: Colors.white,
                      style: AppFonts.font(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.navy),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF1F6FA),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: Color(0xFFD4E3F0))),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: Color(0xFFD4E3F0))),
                      ),
                      items: const [
                        DropdownMenuItem(
                            value: 'Bank Transfer',
                            child: Text('🏦 Bank Transfer (NEFT/IMPS)')),
                        DropdownMenuItem(
                            value: 'UPI / GPay',
                            child: Text('📱 UPI / GPay / PhonePe')),
                        DropdownMenuItem(
                            value: 'Cash', child: Text('💵 Cash')),
                        DropdownMenuItem(
                            value: 'Cheque', child: Text('📑 Cheque')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedMode = val);
                        }
                      },
                    ),
                    const SizedBox(height: 20),

                    Container(
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                              color: AppTheme.teal.withOpacity(0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4)),
                        ],
                      ),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () async {
                          if (selectedEntry == null) return;
                          final invId = (selectedEntry!['investment']
                                  as Investment)
                              .id;
                          final cleanRet = returnAmtCtrl.text
                              .replaceAll(',', '')
                              .replaceAll('₹', '')
                              .replaceAll('Rs', '')
                              .replaceAll(' ', '')
                              .trim();
                          final retAmount = double.tryParse(cleanRet) ?? 0;

                          if (retAmount <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text(
                                    'Please enter a valid return amount'),
                                behavior: SnackBarBehavior.floating,
                                backgroundColor: Colors.redAccent,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                            );
                            return;
                          }

                          if (retAmount > currentBal) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    'Return amount cannot exceed current balance of ₹$currentBal'),
                                behavior: SnackBarBehavior.floating,
                                backgroundColor: Colors.redAccent,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                            );
                            return;
                          }

                          final prov = Provider.of<AppProvider>(context,
                              listen: false);
                          final ok = await prov.processPrincipalReturn(
                            investmentId: invId,
                            returnAmount: retAmount,
                            returnDate: returnDateCtrl.text.trim(),
                            paymentMode: selectedMode,
                            referenceNo: refCtrl.text.trim(),
                            notes: notesCtrl.text.trim(),
                          );

                          if (ok && mounted) {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    '✅ Return of ${currencyFormat.format(retAmount)} processed!'),
                                backgroundColor: AppTheme.teal,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                            );
                          } else if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text((prov.errorMessage?.isNotEmpty ==
                                        true)
                                    ? prov.errorMessage!
                                    : 'Failed to process return'),
                                backgroundColor: Colors.redAccent,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                            );
                          }
                        },
                        child: Text('Confirm Principal Return',
                            style: AppFonts.font(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: Colors.white)),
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

  // ─── Date-Wise Full Transaction History Modal ────────────────────────────────
  void _showCustomerDatewiseHistory(
      BuildContext context, CustomerReturnSummary summary, AppProvider provider) {
    // 1. Gather all Returns for this customer
    final custReturns = provider.returns
        .where((r) => r.customerId == summary.customerId)
        .toList();

    // 2. Gather all Payouts for this customer
    final custPayouts = provider.payouts
        .where((p) => p.customerId == summary.customerId)
        .toList();

    // 3. Build unified transaction list
    final List<DatewiseTransactionItem> items = [];

    for (final r in custReturns) {
      final d = DateTime.tryParse(r.returnDate) ?? DateTime(2020);
      items.add(DatewiseTransactionItem(
        date: d,
        dateStr: r.returnDate,
        type: 'return',
        title: 'Principal Capital Return',
        amount: r.returnAmount,
        paymentMode: r.paymentMode,
        reference: r.referenceNo,
        notes: r.notes,
        extraSubtitle:
            'Balance: ${currencyFormat.format(r.previousBalance)} ➔ ${currencyFormat.format(r.newBalance)}',
      ));
    }

    // Deduplicate pending payouts: only keep one pending payout per investment & due date
    final Set<String> seenPendingCycles = {};
    for (final p in custPayouts) {
      final isPaid = p.isPaid;
      if (!isPaid) {
        final cycleKey = '${p.investmentId}_${p.dueDate}';
        if (seenPendingCycles.contains(cycleKey)) continue;
        seenPendingCycles.add(cycleKey);
      }
      final d = DateTime.tryParse(p.paymentDate ?? p.dueDate) ?? DateTime(2020);
      items.add(DatewiseTransactionItem(
        date: d,
        dateStr: isPaid ? (p.paymentDate ?? p.dueDate) : p.dueDate,
        type: isPaid ? 'payout_paid' : 'payout_pending',
        title: isPaid ? 'Monthly Payout (Paid)' : 'Monthly Payout (Pending)',
        amount: isPaid ? p.paidAmount : p.percentageAmount,
        paymentMode: p.paymentMode ?? (isPaid ? 'Cash' : 'Scheduled'),
        reference: p.paymentReference,
        notes: p.notes,
        extraSubtitle: 'Rate: ${p.percentageValue}% monthly return',
      ));
    }

    // Sort strictly date-wise (newest to oldest)
    items.sort((a, b) => b.date.compareTo(a.date));

    final totalPayoutsPaid = custPayouts
        .where((p) => p.isPaid)
        .fold(0.0, (sum, p) => sum + p.paidAmount);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.85,
          minChildSize: 0.45,
          maxChildSize: 0.96,
          expand: false,
          builder: (_, scrollCtrl) {
            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(
                      color: AppTheme.navy.withOpacity(0.12),
                      blurRadius: 30,
                      offset: const Offset(0, -6)),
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
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),

                  // Header
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: const BoxDecoration(
                              gradient: AppTheme.primaryGradient,
                              shape: BoxShape.circle),
                          child: Center(
                            child: Text(
                              summary.customerName.isNotEmpty
                                  ? summary.customerName[0].toUpperCase()
                                  : 'C',
                              style: AppFonts.font(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 19),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(summary.customerName,
                                  style: AppFonts.font(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.navy)),
                              Text(
                                  '${summary.mobileNo} • ${summary.area.isNotEmpty ? summary.area : "Investor"}',
                                  style: AppFonts.font(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary,
                                      fontWeight: FontWeight.w500)),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded,
                              color: AppTheme.textSecondary),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: Color(0xFFE2E8F0)),

                  // Financial Summary 4-Chip Strip
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _modalSummaryChip('Total Invested',
                            currencyFormat.format(summary.totalInvested)),
                        _modalSummaryChip('Returned',
                            '- ${currencyFormat.format(summary.totalReturned)}'),
                        _modalSummaryChip('Active Bal',
                            currencyFormat.format(summary.activePrincipal)),
                        _modalSummaryChip('Payouts Paid',
                            currencyFormat.format(totalPayoutsPaid)),
                      ],
                    ),
                  ),

                  // Section Title
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                    child: Row(
                      children: [
                        Container(
                          width: 3,
                          height: 16,
                          decoration: BoxDecoration(
                              gradient: AppTheme.primaryGradient,
                              borderRadius: BorderRadius.circular(4)),
                        ),
                        const SizedBox(width: 8),
                        Text('Complete Date-Wise History (${items.length} Events)',
                            style: AppFonts.font(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.navy)),
                      ],
                    ),
                  ),

                  // Unified Timeline List
                  Expanded(
                    child: items.isEmpty
                        ? Center(
                            child: Text('No transactions recorded yet.',
                                style: AppFonts.font(
                                    color: AppTheme.textSecondary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600)),
                          )
                        : ListView.builder(
                            controller: scrollCtrl,
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                            itemCount: items.length,
                            itemBuilder: (_, i) =>
                                _buildDatewiseItem(items[i], i, items.length),
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _modalSummaryChip(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(label,
            style: AppFonts.font(
                fontSize: 9.5,
                color: Colors.white.withOpacity(0.85),
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        Text(value,
            style: AppFonts.font(
                fontSize: 12,
                color: Colors.white,
                fontWeight: FontWeight.w900)),
      ],
    );
  }

  Widget _buildDatewiseItem(
      DatewiseTransactionItem item, int index, int total) {
    final isLast = index == total - 1;
    final isReturn = item.type == 'return';
    final isPayoutPaid = item.type == 'payout_paid';

    Color badgeColor;
    Color badgeBg;
    Color borderColor;
    IconData icon;
    String badgeLabel;

    if (isReturn) {
      badgeColor = AppTheme.teal;
      badgeBg = const Color(0xFFE8FAF4);
      borderColor = const Color(0xFFA7F3D0);
      icon = Icons.rotate_left_rounded;
      badgeLabel = 'PRINCIPAL RETURN';
    } else if (isPayoutPaid) {
      badgeColor = AppTheme.greenPaid;
      badgeBg = AppTheme.greenPaidBg;
      borderColor = AppTheme.greenPaidBorder;
      icon = Icons.check_circle_rounded;
      badgeLabel = 'PAYOUT PAID';
    } else {
      badgeColor = AppTheme.amberPending;
      badgeBg = AppTheme.amberPendingBg;
      borderColor = AppTheme.amberPendingBorder;
      icon = Icons.hourglass_top_rounded;
      badgeLabel = 'PAYOUT PENDING';
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Timeline Column
        Column(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration:
                  BoxDecoration(color: badgeColor, shape: BoxShape.circle),
              child: Icon(icon, color: Colors.white, size: 16),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 60,
                color: const Color(0xFFE2E8F0),
              ),
          ],
        ),
        const SizedBox(width: 12),

        // Content Card
        Expanded(
          child: Container(
            margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Row 1: Date on left, Status Badge on right
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_formatDate(item.dateStr),
                        style: AppFonts.font(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: badgeColor)),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                          color: badgeColor,
                          borderRadius: BorderRadius.circular(8)),
                      child: Text(badgeLabel,
                          style: AppFonts.font(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              color: Colors.white)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Row 2: Title on left, Amount on right
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: AppFonts.font(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.navy,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${isReturn ? "- " : ""}${currencyFormat.format(item.amount)}',
                      style: AppFonts.font(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: isReturn
                            ? AppTheme.teal
                            : (isPayoutPaid
                                ? AppTheme.navy
                                : AppTheme.amberPending),
                      ),
                    ),
                  ],
                ),

                // Row 3: Subtitle / Balance / Rate (full width, no overlap)
                if (item.extraSubtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.extraSubtitle!,
                    style: AppFonts.font(
                      fontSize: 11.5,
                      color: isReturn
                          ? AppTheme.navy.withOpacity(0.75)
                          : AppTheme.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (item.paymentMode.isNotEmpty && item.paymentMode != 'Scheduled') ...[
                  const SizedBox(height: 4),
                  Text('Mode: ${item.paymentMode}',
                      style: AppFonts.font(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w500)),
                ],
                if (item.reference != null && item.reference!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text('Ref: ${item.reference}',
                      style: AppFonts.font(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w500)),
                ],
                if (item.notes != null && item.notes!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text('Note: ${item.notes}',
                      style: AppFonts.font(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w500)),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ─── Build Screen ────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppProvider>(context);
    final isInvestor = _capitalTabController.index == 0;
    final filteredReturns = isInvestor
        ? provider.investorReturns
        : provider.investmentReturns;
    final filteredCustomers = isInvestor
        ? provider.investorCustomers
        : provider.investmentCustomers;
    final summaries =
        _getCustomerReturnSummaries(filteredReturns, filteredCustomers);
    final totalReturned =
        filteredReturns.fold(0.0, (sum, r) => sum + r.returnAmount);

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: AppTheme.headerGradient,
          ),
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
                'Return Principal Capital',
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
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded,
                color: Colors.white),
            onPressed: _showRecordReturnModal,
          ),
        ],
        bottom: TabBar(
          controller: _capitalTabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withOpacity(0.5),
          indicatorColor: AppTheme.mint,
          indicatorWeight: 3,
          labelStyle:
              AppFonts.font(fontWeight: FontWeight.w800, fontSize: 13),
          unselectedLabelStyle:
              AppFonts.font(fontWeight: FontWeight.w600, fontSize: 13),
          tabs: const [
            Tab(text: 'Investor Returns'),
            Tab(text: 'Investment Returns'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Rule Banner
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.cardBorder),
              boxShadow: [
                BoxShadow(
                    color: AppTheme.navy.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2)),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded,
                    color: AppTheme.teal, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Principal Return Rule: If ₹5,00,000 is returned from ₹10,00,000, subsequent payouts are calculated strictly on the remaining ₹5,00,000 active principal.',
                    style: AppFonts.font(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w600,
                        height: 1.4),
                  ),
                ),
              ],
            ),
          ),

          // Overview Header
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.cardBorder),
              boxShadow: [
                BoxShadow(
                    color: AppTheme.navy.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2)),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                    '${summaries.length} ${isInvestor ? "Investor" : "Party"}${summaries.length != 1 ? "s" : ""} Returned',
                    style: AppFonts.font(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy)),
                Text(
                    'Total Returned: ${currencyFormat.format(totalReturned)}',
                    style: AppFonts.font(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.teal)),
              ],
            ),
          ),

          // Customer Summary Cards List (1 Entry Per Customer!)
          Expanded(
            child: summaries.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.assignment_return_outlined,
                            size: 54, color: Color(0xFFCBD5E1)),
                        const SizedBox(height: 12),
                        Text(
                            'No ${isInvestor ? "investor" : "investment"} returns recorded yet.',
                            style: AppFonts.font(
                                color: AppTheme.textSecondary,
                                fontSize: 15,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 80),
                    itemCount: summaries.length,
                    itemBuilder: (ctx, i) {
                      final summary = summaries[i];
                      return _buildCustomerReturnSummaryCard(summary, provider);
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: Container(
        height: 50,
        decoration: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
                color: AppTheme.teal.withOpacity(0.35),
                blurRadius: 12,
                offset: const Offset(0, 4)),
          ],
        ),
        child: FloatingActionButton.extended(
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.rotate_left_rounded, color: Colors.white),
          label: Text('Record Return',
              style: AppFonts.font(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: Colors.white)),
          onPressed: _showRecordReturnModal,
        ),
      ),
    );
  }

  // ─── 1 Entry Per Customer Summary Card ───────────────────────────────────────
  Widget _buildCustomerReturnSummaryCard(
      CustomerReturnSummary summary, AppProvider provider) {
    final retCount = summary.returns.length;

    return GestureDetector(
      onTap: () =>
          _showCustomerDatewiseHistory(context, summary, provider),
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
                offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Row: Avatar + Name + Return Count Badge
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        shape: BoxShape.circle),
                    child: Center(
                      child: Text(
                        summary.customerName.isNotEmpty
                            ? summary.customerName[0].toUpperCase()
                            : 'C',
                        style: AppFonts.font(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 18),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(summary.customerName,
                            style: AppFonts.font(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.navy)),
                        Text(
                            '${summary.mobileNo} • ${summary.area.isNotEmpty ? summary.area : "Investor"}',
                            style: AppFonts.font(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                                fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8FAF4),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: Text(
                        '$retCount Return${retCount > 1 ? "s" : ""}',
                        style: AppFonts.font(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.teal)),
                  ),
                ],
              ),
            ),

            // Middle: Summary Amount Details (Invested vs Returned vs Active Balance)
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: _summaryChip('Total Invested',
                        currencyFormat.format(summary.totalInvested)),
                  ),
                  Expanded(
                    child: _summaryChip(
                        'Total Returned',
                        '- ${currencyFormat.format(summary.totalReturned)}',
                        highlightColor: AppTheme.teal),
                  ),
                  Expanded(
                    child: _summaryChip(
                        'Active Balance',
                        currencyFormat.format(summary.activePrincipal),
                        highlightColor: AppTheme.navy),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Highlighted Bottom Overlay Box
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: AppTheme.overlayPendingBg,
                borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(20)),
                border: Border(
                    top: BorderSide(
                        color: AppTheme.overlayBorder, width: 1.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('MONTHLY PAYOUT (${summary.percentageToReturn}%)',
                              style: AppFonts.font(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.teal,
                                  letterSpacing: 0.6)),
                          const SizedBox(height: 2),
                          Text(
                              currencyFormat
                                  .format(summary.monthlyPayout),
                              style: AppFonts.font(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: AppTheme.navy)),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: const Color(0xFFD4E3F0)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.history_rounded,
                                size: 14, color: AppTheme.teal),
                            const SizedBox(width: 4),
                            Text('View History →',
                                style: AppFonts.font(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.teal)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Last return: -${currencyFormat.format(summary.latestReturn.returnAmount)} on ${_formatDate(summary.latestReturn.returnDate)} via ${summary.latestReturn.paymentMode}',
                    style: AppFonts.font(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryChip(String label, String value, {Color? highlightColor}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: AppFonts.font(
                  fontSize: 10,
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(value,
              style: AppFonts.font(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: highlightColor ?? AppTheme.navy)),
        ],
      );
}
