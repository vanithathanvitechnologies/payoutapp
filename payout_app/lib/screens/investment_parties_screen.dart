// investment_parties_screen.dart
// Tab 2 of Capital — parties we invested OUR money with.
// They pay us monthly payouts. We can record when they return principal.
// Same data model as investors, but capital_type = 'investment'.

import 'package:flutter/material.dart';

import '../utils/app_theme.dart';

import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/customer.dart';
import '../models/investment.dart';
import '../providers/app_provider.dart';
import '../widgets/responsive_field_pair.dart';

class InvestmentPartiesScreen extends StatefulWidget {
  const InvestmentPartiesScreen({super.key});

  @override
  State<InvestmentPartiesScreen> createState() =>
      _InvestmentPartiesScreenState();
}

class _InvestmentPartiesScreenState extends State<InvestmentPartiesScreen> {
  final _searchController = TextEditingController();
  final currencyFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );
  String _searchQuery = '';

  // ─── Add Investment Party modal ───────────────────────────────────────────
  void _showAddModal() {
    final nameCtrl = TextEditingController();
    final mobileCtrl = TextEditingController();
    final areaCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final percentageCtrl = TextEditingController(text: '2.0');
    final dateCtrl = TextEditingController(
      text: DateFormat('yyyy-MM-dd').format(DateTime.now()),
    );
    final offsetCtrl = TextEditingController(text: '2');
    final notesCtrl = TextEditingController();
    bool isSubmitting = false;
    String? modalError;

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
                                color: const Color(0xFFE0F2FE),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFF7DD3FC),
                                ),
                              ),
                              child: const Icon(
                                Icons.trending_up_rounded,
                                color: Color(0xFF0284C7),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Add Investment Party',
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
                    const Divider(height: 24, color: Color(0xFFE2E8F0)),

                    Text(
                      '1. Party Details',
                      style: AppFonts.font(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0284C7),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: nameCtrl,
                      style: AppFonts.font(
                        fontSize: 14,
                        color: AppTheme.navy,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Party / Company Name *',
                        prefixIcon: Icon(
                          Icons.business_rounded,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: mobileCtrl,
                      keyboardType: TextInputType.phone,
                      style: AppFonts.font(
                        fontSize: 14,
                        color: AppTheme.navy,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Mobile Number *',
                        prefixIcon: Icon(
                          Icons.phone_outlined,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: areaCtrl,
                      style: AppFonts.font(
                        fontSize: 14,
                        color: AppTheme.navy,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Area / City *',
                        prefixIcon: Icon(
                          Icons.location_on_outlined,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: addressCtrl,
                      style: AppFonts.font(fontSize: 14),
                      decoration: const InputDecoration(
                        labelText: 'Full Address (Optional)',
                        prefixIcon: Icon(
                          Icons.home_outlined,
                          color: AppTheme.cyanAccent,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    Text(
                      '2. Investment Details',
                      style: AppFonts.font(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0284C7),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: AppFonts.font(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Amount We Invested (₹) *',
                        prefixIcon: Icon(
                          Icons.currency_rupee_rounded,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: percentageCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            style: AppFonts.font(
                              fontSize: 14,
                              color: AppTheme.navy,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Return % *',
                              prefixIcon: Icon(
                                Icons.percent_rounded,
                                color: Color(0xFF0284C7),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: offsetCtrl,
                            keyboardType: TextInputType.number,
                            style: AppFonts.font(
                              fontSize: 14,
                              color: AppTheme.navy,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Payout Day Offset',
                              prefixIcon: Icon(
                                Icons.timelapse_rounded,
                                color: Color(0xFF0284C7),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: dateCtrl,
                      readOnly: true,
                      style: AppFonts.font(
                        fontSize: 14,
                        color: AppTheme.navy,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Investment Date *',
                        prefixIcon: Icon(
                          Icons.calendar_today_rounded,
                          color: Color(0xFF0284C7),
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
                            dateCtrl.text = DateFormat('yyyy-MM-dd')
                                .format(picked);
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesCtrl,
                      style: AppFonts.font(fontSize: 14, color: AppTheme.navy),
                      decoration: const InputDecoration(
                        labelText: 'Notes (Optional)',
                      ),
                    ),
                    const SizedBox(height: 20),

                    if (modalError != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: Colors.redAccent,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                modalError!,
                                style: AppFonts.font(
                                  color: Colors.red.shade900,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    Container(
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF0369A1),
                            const Color(0xFF0284C7),
                            const Color(0xFF38BDF8),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(26),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0284C7).withOpacity(0.35),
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
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                final name = nameCtrl.text.trim();
                                final mobile = mobileCtrl.text.trim();
                                final area = areaCtrl.text.trim();
                                final cleanAmount = amountCtrl.text
                                    .replaceAll(',', '')
                                    .replaceAll('₹', '')
                                    .replaceAll(' ', '')
                                    .trim();
                                final cleanPct = percentageCtrl.text
                                    .replaceAll('%', '')
                                    .trim();
                                final amount =
                                    double.tryParse(cleanAmount) ?? 0;
                                final pct = double.tryParse(cleanPct) ?? 0;
                                final date = dateCtrl.text.trim();
                                final offset =
                                    int.tryParse(offsetCtrl.text.trim()) ?? 2;

                                if (name.isEmpty ||
                                    mobile.isEmpty ||
                                    amount <= 0 ||
                                    pct <= 0) {
                                  setModalState(() {
                                    modalError = 'Please fill all required fields with valid amount & return %';
                                  });
                                  return;
                                }

                                setModalState(() {
                                  isSubmitting = true;
                                  modalError = null;
                                });

                                final provider = Provider.of<AppProvider>(
                                  context,
                                  listen: false,
                                );
                                final ok = await provider.addCustomer(
                                  name: name,
                                  mobileNo: mobile,
                                  area: area,
                                  address: addressCtrl.text.trim(),
                                  initialAmount: amount,
                                  percentageToReturn: pct,
                                  investmentDate: date,
                                  payoutDayOffset: offset,
                                  capitalType: 'investment',
                                  notes: notesCtrl.text.trim(),
                                );

                                if (ok && mounted) {
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Investment with $name added — ₹$amount @ $pct%',
                                      ),
                                      backgroundColor: const Color(0xFF0284C7),
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  );
                                } else if (mounted) {
                                  setModalState(() {
                                    isSubmitting = false;
                                    modalError =
                                        provider.errorMessage ??
                                        'Failed to add investment party';
                                  });
                                }
                              },
                        child: isSubmitting
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : Text(
                                'Add Investment Party',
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
            );
          },
        );
      },
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppProvider>(context);
    // Only show investment-type customers (parties we gave money to)
    final parties = provider.investmentCustomers.where((c) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return c.name.toLowerCase().contains(q) ||
          c.mobileNo.contains(q) ||
          c.area.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: Column(
        children: [
          // Search + summary header
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.cardBorder),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.navy.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  style: AppFonts.font(
                    fontSize: 14,
                    color: AppTheme.navy,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search party name, mobile, area...',
                    hintStyle: AppFonts.font(
                      fontSize: 13,
                      color: AppTheme.textMuted,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: Color(0xFF0284C7),
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(
                              Icons.clear_rounded,
                              color: AppTheme.textSecondary,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFFF1F6FA),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFD4E3F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFD4E3F0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: Color(0xFF0284C7),
                        width: 1.8,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val.trim()),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${parties.length} Investment Parties',
                      style: AppFonts.font(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                    ),
                    Text(
                      'Capital: ${currencyFormat.format(parties.fold(0.0, (s, c) => s + c.activePrincipal))}',
                      style: AppFonts.font(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0284C7),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Info banner
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFE0F2FE),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF7DD3FC)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: Color(0xFF0284C7),
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Parties we invested our money with. They pay us monthly returns & return the principal.',
                    style: AppFonts.font(
                      fontSize: 11.5,
                      color: const Color(0xFF0369A1),
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Party cards list
          Expanded(
            child: parties.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.trending_up_rounded,
                          size: 54,
                          color: Color(0xFF7DD3FC),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No investment parties added yet',
                          style: AppFonts.font(
                            color: AppTheme.textSecondary,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Tap + to add a party you invested with',
                          style: AppFonts.font(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                    itemCount: parties.length,
                    itemBuilder: (ctx, i) =>
                        _buildPartyCard(parties[i], provider),
                  ),
          ),
        ],
      ),
      floatingActionButton: Container(
        height: 50,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0369A1), Color(0xFF0284C7), Color(0xFF38BDF8)],
          ),
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0284C7).withOpacity(0.35),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_business_rounded, color: Colors.white),
          label: Text(
            'Add Investment',
            style: AppFonts.font(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: Colors.white,
            ),
          ),
          onPressed: _showAddModal,
        ),
      ),
    );
  }

  // ─── Party Card ───────────────────────────────────────────────────────────
  Widget _buildPartyCard(Customer c, AppProvider provider) {
    final totalInv = c.totalInvested;
    final activeBal = c.activePrincipal;
    final totalReturned = totalInv - activeBal;
    final invCount = c.investments.length;
    final canDelete = provider.canDeleteCustomer(c);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFBAE6FD), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0284C7).withOpacity(0.07),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0369A1), Color(0xFF38BDF8)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      c.name.isNotEmpty ? c.name[0].toUpperCase() : '?',
                      style: AppFonts.font(
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                        color: Colors.white,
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
                        c.name,
                        style: AppFonts.font(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: AppTheme.navy,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '📞 ${c.mobileNo}  •  📍 ${c.area}',
                        style: AppFonts.font(
                          fontSize: 11.5,
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                // Edit Party
                SizedBox(
                  width: 36,
                  height: 36,
                  child: IconButton(
                    tooltip: 'Edit party details',
                    onPressed: () => _showEditPartyModal(c),
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: Color(0xFF0284C7),
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFF0F9FF),
                      shape: RoundedRectangleBorder(
                        side: const BorderSide(color: Color(0xFFBAE6FD)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ),
                if (canDelete) ...[
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 36,
                    height: 36,
                    child: IconButton(
                      tooltip: 'Delete party',
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.redAccent,
                        size: 18,
                      ),
                      onPressed: () => _confirmDelete(c, provider),
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFFFEF2F2),
                        shape: RoundedRectangleBorder(
                          side: const BorderSide(color: Color(0xFFFECACA)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // KPI chips
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _chip(
                  '💰 Invested',
                  currencyFormat.format(totalInv),
                  const Color(0xFF0284C7),
                ),
                _chip(
                  '⚡ Active Balance',
                  currencyFormat.format(activeBal),
                  AppTheme.teal,
                ),
                _chip(
                  '↩ Returned',
                  currencyFormat.format(totalReturned > 0 ? totalReturned : 0),
                  AppTheme.textSecondary,
                ),
                _chip('📋 Investments', '$invCount', AppTheme.navy),
              ],
            ),
          ),

          // Investment details
          if (c.investments.isNotEmpty) ...[
            const Divider(height: 1, color: Color(0xFFBAE6FD)),
            ...c.investments.map(
              (inv) => _buildInvestmentRow(inv, c, provider),
            ),
          ],

          // Add more investment button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
            child: OutlinedButton.icon(
              onPressed: () => _showAddMoreInvestmentModal(c),
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('+ Add Another Investment'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF0284C7),
                side: const BorderSide(color: Color(0xFF7DD3FC)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                textStyle: AppFonts.font(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, String value, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: color.withOpacity(0.2)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppFonts.font(
            fontSize: 10,
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          value,
          style: AppFonts.font(
            fontSize: 12,
            color: color,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );

  Widget _buildInvestmentRow(Investment inv, Customer c, AppProvider provider) {
    final canDelInv = provider.canDeleteInvestment(inv);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F9FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBAE6FD)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${currencyFormat.format(inv.initialAmount)} @ ${inv.percentageToReturn}%',
                  style: AppFonts.font(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: AppTheme.navy,
                  ),
                ),
                Text(
                  'Bal: ${currencyFormat.format(inv.currentBalance)}  •  Since: ${inv.investmentDate}',
                  style: AppFonts.font(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          // Status badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: inv.status == 'active'
                  ? const Color(0xFF059669).withOpacity(0.1)
                  : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: inv.status == 'active'
                    ? const Color(0xFF059669).withOpacity(0.3)
                    : Colors.grey.shade300,
              ),
            ),
            child: Text(
              inv.status.toUpperCase(),
              style: AppFonts.font(
                fontSize: 10,
                fontWeight: FontWeight.w900,
                color: inv.status == 'active'
                    ? const Color(0xFF059669)
                    : AppTheme.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 4),
          // Edit investment button
          IconButton(
            tooltip: 'Edit investment',
            icon: const Icon(
              Icons.edit_outlined,
              color: Color(0xFF0284C7),
              size: 18,
            ),
            onPressed: () => _showEditInvestmentModal(c, inv),
          ),
          if (canDelInv)
            IconButton(
              tooltip: 'Delete investment',
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: Colors.redAccent,
                size: 18,
              ),
              onPressed: () => _confirmDeleteInvestment(inv, provider),
            ),
        ],
      ),
    );
  }

  void _showAddMoreInvestmentModal(Customer party) {
    final amountCtrl = TextEditingController();
    final pctCtrl = TextEditingController(text: '2.0');
    final dateCtrl = TextEditingController(
      text: DateFormat('yyyy-MM-dd').format(DateTime.now()),
    );
    final offsetCtrl = TextEditingController(text: '2');
    final notesCtrl = TextEditingController();
    bool isSubmitting = false;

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
                Text(
                  'Add Investment — ${party.name}',
                  style: AppFonts.font(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.navy,
                  ),
                ),
                const Divider(height: 20, color: Color(0xFFE2E8F0)),
                TextField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Amount (₹) *',
                    prefixIcon: Icon(
                      Icons.currency_rupee_rounded,
                      color: Color(0xFF0284C7),
                    ),
                  ),
                  style: AppFonts.font(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.navy,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: pctCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Return %',
                          prefixIcon: Icon(
                            Icons.percent_rounded,
                            color: Color(0xFF0284C7),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: offsetCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Day Offset',
                          prefixIcon: Icon(
                            Icons.timelapse_rounded,
                            color: Color(0xFF0284C7),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: dateCtrl,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Investment Date',
                    prefixIcon: Icon(
                      Icons.calendar_today_rounded,
                      color: Color(0xFF0284C7),
                    ),
                  ),
                  onTap: () async {
                    final p = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (p != null) {
                      setModalState(() {
                        dateCtrl.text = DateFormat('yyyy-MM-dd').format(p);
                      });
                    }
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Notes'),
                ),
                const SizedBox(height: 20),
                Container(
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF0369A1),
                        Color(0xFF0284C7),
                        Color(0xFF38BDF8),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    onPressed: isSubmitting
                        ? null
                        : () async {
                            final amount =
                                double.tryParse(
                                  amountCtrl.text.replaceAll(',', '').trim(),
                                ) ??
                                0;
                            final pct =
                                double.tryParse(pctCtrl.text.trim()) ?? 0;
                            if (amount <= 0 || pct <= 0) return;
                            setModalState(() => isSubmitting = true);
                            final ok =
                                await Provider.of<AppProvider>(
                                  context,
                                  listen: false,
                                ).addInvestmentToCustomer(
                                  customerId: party.id,
                                  amount: amount,
                                  percentageToReturn: pct,
                                  investmentDate: dateCtrl.text,
                                  payoutDayOffset:
                                      int.tryParse(offsetCtrl.text) ?? 2,
                                  notes: notesCtrl.text.trim(),
                                );
                            if (ok && mounted)
                              Navigator.pop(ctx);
                            else
                              setModalState(() => isSubmitting = false);
                          },
                    child: isSubmitting
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(
                            'Add Investment',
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

  void _showEditPartyModal(Customer party) {
    final nameCtrl = TextEditingController(text: party.name);
    final mobileCtrl = TextEditingController(text: party.mobileNo);
    final areaCtrl = TextEditingController(text: party.area);
    final addressCtrl = TextEditingController(text: party.address ?? '');
    bool isSubmitting = false;
    String? modalError;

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
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.92,
              ),
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 12,
                bottom:
                    (MediaQuery.of(context).viewInsets.bottom > 0
                        ? MediaQuery.of(context).viewInsets.bottom
                        : MediaQuery.of(context).viewPadding.bottom) +
                    16,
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
                                color: const Color(0xFFE0F2FE),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFF7DD3FC),
                                ),
                              ),
                              child: const Icon(
                                Icons.edit_note_rounded,
                                color: Color(0xFF0284C7),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Edit Investment Party',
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
                    const Divider(height: 24, color: Color(0xFFE2E8F0)),

                    TextField(
                      controller: nameCtrl,
                      style: AppFonts.font(
                        fontSize: 14,
                        color: AppTheme.navy,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Party / Company Name *',
                        prefixIcon: Icon(
                          Icons.business_rounded,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: mobileCtrl,
                      keyboardType: TextInputType.phone,
                      style: AppFonts.font(
                        fontSize: 14,
                        color: AppTheme.navy,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Mobile Number *',
                        prefixIcon: Icon(
                          Icons.phone_outlined,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: areaCtrl,
                      style: AppFonts.font(
                        fontSize: 14,
                        color: AppTheme.navy,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Area / Location *',
                        prefixIcon: Icon(
                          Icons.location_on_outlined,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: addressCtrl,
                      style: AppFonts.font(fontSize: 14, color: AppTheme.navy),
                      decoration: const InputDecoration(
                        labelText: 'Address Details (Optional)',
                        prefixIcon: Icon(
                          Icons.home_outlined,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    if (modalError != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: Colors.redAccent,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                modalError!,
                                style: AppFonts.font(
                                  color: Colors.red.shade900,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    Container(
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF0369A1),
                            Color(0xFF0284C7),
                            Color(0xFF38BDF8),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(26),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0284C7).withOpacity(0.35),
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
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                final name = nameCtrl.text.trim();
                                final mobile = mobileCtrl.text.trim();
                                final area = areaCtrl.text.trim();
                                final addr = addressCtrl.text.trim();

                                if (name.isEmpty ||
                                    mobile.isEmpty ||
                                    area.isEmpty) {
                                  setModalState(
                                    () => modalError =
                                        'Please fill all required fields',
                                  );
                                  return;
                                }

                                setModalState(() {
                                  isSubmitting = true;
                                  modalError = null;
                                });

                                final provider = Provider.of<AppProvider>(
                                  context,
                                  listen: false,
                                );
                                final ok = await provider.updateCustomer(
                                  id: party.id,
                                  name: name,
                                  mobileNo: mobile,
                                  area: area,
                                  address: addr,
                                );

                                if (ok && mounted) {
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Investment party $name updated successfully!',
                                      ),
                                      backgroundColor: const Color(0xFF0284C7),
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  );
                                } else if (mounted) {
                                  setModalState(() {
                                    isSubmitting = false;
                                    modalError =
                                        (provider.errorMessage?.isNotEmpty ==
                                            true)
                                        ? provider.errorMessage!
                                        : 'Failed to update investment party';
                                  });
                                }
                              },
                        child: isSubmitting
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : Text(
                                'Save Party Changes',
                                style: AppFonts.font(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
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

  void _showEditInvestmentModal(Customer party, Investment investment) {
    final amountCtrl = TextEditingController(
      text: investment.initialAmount.toStringAsFixed(0),
    );
    final balanceCtrl = TextEditingController(
      text: investment.currentBalance.toStringAsFixed(0),
    );
    final percentageCtrl = TextEditingController(
      text: investment.percentageToReturn.toString(),
    );
    final dateCtrl = TextEditingController(text: investment.investmentDate);
    final offsetCtrl = TextEditingController(
      text: investment.payoutDayOffset.toString(),
    );
    final notesCtrl = TextEditingController(text: investment.notes ?? '');
    String selectedStatus = investment.status;
    bool isSubmitting = false;
    String? modalError;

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
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.92,
              ),
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 12,
                bottom:
                    (MediaQuery.of(context).viewInsets.bottom > 0
                        ? MediaQuery.of(context).viewInsets.bottom
                        : MediaQuery.of(context).viewPadding.bottom) +
                    16,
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
                                color: const Color(0xFFE0F2FE),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFF7DD3FC),
                                ),
                              ),
                              child: const Icon(
                                Icons.edit_note_rounded,
                                color: Color(0xFF0284C7),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Edit Investment Details',
                                  style: AppFonts.font(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.navy,
                                  ),
                                ),
                                Text(
                                  'Party: ${party.name}',
                                  style: AppFonts.font(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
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
                    const Divider(height: 24, color: Color(0xFFE2E8F0)),

                    ResponsiveFieldPair(
                      first: TextField(
                        controller: amountCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: AppFonts.font(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.navy,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Initial Amount (₹) *',
                          prefixIcon: Icon(
                            Icons.currency_rupee_rounded,
                            color: Color(0xFF0284C7),
                          ),
                        ),
                      ),
                      second: TextField(
                        controller: balanceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: AppFonts.font(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.navy,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Current Balance (₹) *',
                          prefixIcon: Icon(
                            Icons.account_balance_wallet_outlined,
                            color: Color(0xFF0284C7),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ResponsiveFieldPair(
                      first: TextField(
                        controller: percentageCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: AppFonts.font(
                          fontSize: 14,
                          color: AppTheme.navy,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Return % *',
                          prefixIcon: Icon(
                            Icons.percent_rounded,
                            color: Color(0xFF0284C7),
                          ),
                        ),
                      ),
                      second: TextField(
                        controller: offsetCtrl,
                        keyboardType: TextInputType.number,
                        style: AppFonts.font(
                          fontSize: 14,
                          color: AppTheme.navy,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Offset Days',
                          prefixIcon: Icon(
                            Icons.timelapse_rounded,
                            color: Color(0xFF0284C7),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ResponsiveFieldPair(
                      first: TextField(
                        controller: dateCtrl,
                        readOnly: true,
                        style: AppFonts.font(
                          fontSize: 14,
                          color: AppTheme.navy,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Investment Date *',
                          prefixIcon: Icon(
                            Icons.calendar_today_rounded,
                            color: Color(0xFF0284C7),
                          ),
                        ),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate:
                                DateTime.tryParse(dateCtrl.text) ??
                                DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setModalState(
                              () =>
                                  dateCtrl.text = DateFormat('yyyy-MM-dd')
                                      .format(picked),
                            );
                          }
                        },
                      ),
                      second: DropdownButtonFormField<String>(
                        value: selectedStatus,
                        decoration: const InputDecoration(
                          labelText: 'Status',
                          prefixIcon: Icon(
                            Icons.flag_outlined,
                            color: Color(0xFF0284C7),
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'active',
                            child: Text('Active'),
                          ),
                          DropdownMenuItem(
                            value: 'closed',
                            child: Text('Closed'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => selectedStatus = val);
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesCtrl,
                      style: AppFonts.font(fontSize: 14, color: AppTheme.navy),
                      decoration: const InputDecoration(
                        labelText: 'Notes (Optional)',
                      ),
                    ),
                    const SizedBox(height: 20),

                    if (modalError != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: Colors.redAccent,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                modalError!,
                                style: AppFonts.font(
                                  color: Colors.red.shade900,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    Container(
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF0369A1),
                            Color(0xFF0284C7),
                            Color(0xFF38BDF8),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(26),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0284C7).withOpacity(0.35),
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
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                final cleanAmt = amountCtrl.text
                                    .replaceAll(',', '')
                                    .replaceAll('₹', '')
                                    .replaceAll('Rs', '')
                                    .replaceAll(' ', '')
                                    .trim();
                                final cleanBal = balanceCtrl.text
                                    .replaceAll(',', '')
                                    .replaceAll('₹', '')
                                    .replaceAll('Rs', '')
                                    .replaceAll(' ', '')
                                    .trim();
                                final cleanPct = percentageCtrl.text
                                    .replaceAll(',', '')
                                    .replaceAll('%', '')
                                    .replaceAll(' ', '')
                                    .trim();
                                final cleanOffset = offsetCtrl.text
                                    .replaceAll(',', '')
                                    .replaceAll(' ', '')
                                    .trim();

                                final amount = double.tryParse(cleanAmt) ?? 0;
                                final balance = double.tryParse(cleanBal) ?? 0;
                                final pct = double.tryParse(cleanPct) ?? 0;
                                final offset = int.tryParse(cleanOffset) ?? 2;

                                if (amount <= 0 || pct <= 0) {
                                  setModalState(
                                    () => modalError = 'Please enter valid amount and percentage',
                                  );
                                  return;
                                }

                                setModalState(() {
                                  isSubmitting = true;
                                  modalError = null;
                                });

                                final provider = Provider.of<AppProvider>(
                                  context,
                                  listen: false,
                                );
                                final ok = await provider.updateInvestment(
                                  id: investment.id,
                                  initialAmount: amount,
                                  currentBalance: balance,
                                  percentageToReturn: pct,
                                  investmentDate: dateCtrl.text.trim(),
                                  payoutDayOffset: offset,
                                  status: selectedStatus,
                                  notes: notesCtrl.text.trim(),
                                );

                                if (ok && mounted) {
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: const Text(
                                        'Investment updated successfully!',
                                      ),
                                      backgroundColor: const Color(0xFF0284C7),
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  );
                                } else if (mounted) {
                                  setModalState(() {
                                    isSubmitting = false;
                                    modalError =
                                        (provider.errorMessage?.isNotEmpty ==
                                            true)
                                        ? provider.errorMessage!
                                        : 'Failed to update investment';
                                  });
                                }
                              },
                        child: isSubmitting
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : Text(
                                'Save Investment Changes',
                                style: AppFonts.font(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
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

  void _confirmDelete(Customer c, AppProvider provider) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Investment Party?'),
        content: Text(
          'Remove "${c.name}" and all their investment records? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await provider.deleteCustomer(c.id);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteInvestment(Investment inv, AppProvider provider) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Investment?'),
        content: Text(
          'Delete investment of ₹${inv.initialAmount.toStringAsFixed(0)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await provider.deleteInvestment(inv.id);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
