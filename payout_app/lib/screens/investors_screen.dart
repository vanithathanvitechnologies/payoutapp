import 'package:flutter/material.dart';

import '../utils/app_theme.dart';

import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/customer.dart';
import '../models/investment.dart';
import '../providers/app_provider.dart';
import '../widgets/responsive_field_pair.dart';

class InvestorsScreen extends StatefulWidget {
  const InvestorsScreen({super.key});

  @override
  State<InvestorsScreen> createState() => _InvestorsScreenState();
}

class _InvestorsScreenState extends State<InvestorsScreen> {
  final _searchController = TextEditingController();
  final currencyFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );
  String _searchQuery = '';

  void _showAddCustomerModal() {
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
                                color: AppTheme.mintLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppTheme.mint),
                              ),
                              child: const Icon(
                                Icons.person_add_rounded,
                                color: AppTheme.teal,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Add New Investor',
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
                      '1. Personal Details',
                      style: AppFonts.font(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.teal,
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
                        labelText: 'Customer Full Name *',
                        prefixIcon: Icon(
                          Icons.person_outline_rounded,
                          color: AppTheme.teal,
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
                          color: AppTheme.teal,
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
                        labelText: 'Area / City * (e.g. T. Nagar)',
                        prefixIcon: Icon(
                          Icons.location_on_outlined,
                          color: AppTheme.teal,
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
                      '2. Initial Investment Details',
                      style: AppFonts.font(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.teal,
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
                        labelText: 'Invested Amount (₹) *',
                        prefixIcon: Icon(
                          Icons.currency_rupee_rounded,
                          color: AppTheme.teal,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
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
                          labelText: 'Return % * (e.g. 2.0)',
                          prefixIcon: Icon(
                            Icons.percent_rounded,
                            color: AppTheme.teal,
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
                          labelText: 'Payout Days Offset',
                          prefixIcon: Icon(
                            Icons.timelapse_rounded,
                            color: AppTheme.teal,
                          ),
                        ),
                      ),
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

                    // Signature Navy -> Teal -> Mint Gradient Pill Button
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
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                final name = nameCtrl.text.trim();
                                final mobile = mobileCtrl.text.trim();
                                final area = areaCtrl.text.trim();
                                final cleanAmount = amountCtrl.text
                                    .replaceAll(',', '')
                                    .replaceAll('₹', '')
                                    .replaceAll('Rs', '')
                                    .replaceAll('rs', '')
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

                                final amount =
                                    double.tryParse(cleanAmount) ?? 0;
                                final pct = double.tryParse(cleanPct) ?? 0;
                                final date = dateCtrl.text.trim();
                                final offset = int.tryParse(cleanOffset) ?? 2;

                                if (name.isEmpty ||
                                    mobile.isEmpty ||
                                    amount <= 0 ||
                                    pct <= 0) {
                                  setModalState(() {
                                    modalError = 'Please fill all required fields correctly with valid amount & return rate';
                                  });
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: const Text(
                                        'Please fill all required fields correctly',
                                      ),
                                      behavior: SnackBarBehavior.floating,
                                      backgroundColor: Colors.redAccent,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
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
                                final ok = await provider.addCustomer(
                                  name: name,
                                  mobileNo: mobile,
                                  area: area,
                                  address: addressCtrl.text.trim(),
                                  initialAmount: amount,
                                  percentageToReturn: pct,
                                  investmentDate: date,
                                  payoutDayOffset: offset,
                                  capitalType: 'investor',
                                  notes: notesCtrl.text.trim(),
                                );

                                if (ok && mounted) {
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Investor $name created with ₹$amount investment!',
                                      ),
                                      backgroundColor: AppTheme.teal,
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
                                        : 'Failed to create investor';
                                  });
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        (provider.errorMessage?.isNotEmpty ==
                                                true)
                                            ? provider.errorMessage!
                                            : 'Failed to create investor',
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
                                'Create Investor Account',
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

  void _showAddInvestmentModal(Customer customer) {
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
                                color: AppTheme.mintLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppTheme.mint),
                              ),
                              child: const Icon(
                                Icons.add_card_rounded,
                                color: AppTheme.teal,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Add Multiple Investment',
                                  style: AppFonts.font(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.navy,
                                  ),
                                ),
                                Text(
                                  'Investor: ${customer.name}',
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
                        labelText: 'Investment Amount (₹) *',
                        prefixIcon: Icon(
                          Icons.currency_rupee_rounded,
                          color: AppTheme.teal,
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
                            color: AppTheme.teal,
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
                          labelText: 'Payout Days Offset',
                          prefixIcon: Icon(
                            Icons.timelapse_rounded,
                            color: AppTheme.teal,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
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
                            dateCtrl.text = DateFormat('yyyy-MM-dd')
                                .format(picked);
                          });
                        }
                      },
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

                    // Signature Navy -> Teal -> Mint Gradient Pill Button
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
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                final cleanAmount = amountCtrl.text
                                    .replaceAll(',', '')
                                    .replaceAll('₹', '')
                                    .replaceAll('Rs', '')
                                    .replaceAll('rs', '')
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

                                final amount =
                                    double.tryParse(cleanAmount) ?? 0;
                                final pct = double.tryParse(cleanPct) ?? 0;
                                final date = dateCtrl.text.trim();
                                final offset = int.tryParse(cleanOffset) ?? 2;

                                if (amount <= 0 || pct <= 0) {
                                  setModalState(() {
                                    modalError = 'Please enter a valid investment amount and return percentage';
                                  });
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: const Text(
                                        'Please enter valid amount and return percentage',
                                      ),
                                      behavior: SnackBarBehavior.floating,
                                      backgroundColor: Colors.redAccent,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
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
                                final ok = await provider
                                    .addInvestmentToCustomer(
                                      customerId: customer.id,
                                      amount: amount,
                                      percentageToReturn: pct,
                                      investmentDate: date,
                                      payoutDayOffset: offset,
                                      notes: notesCtrl.text.trim(),
                                    );

                                if (ok && mounted) {
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Added investment of ₹$amount to ${customer.name}!',
                                      ),
                                      backgroundColor: AppTheme.teal,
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
                                        : 'Failed to add investment';
                                  });
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        (provider.errorMessage?.isNotEmpty ==
                                                true)
                                            ? provider.errorMessage!
                                            : 'Failed to add investment',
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
                                'Confirm Add Investment',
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

  void _showEditCustomerModal(Customer customer) {
    final nameCtrl = TextEditingController(text: customer.name);
    final mobileCtrl = TextEditingController(text: customer.mobileNo);
    final areaCtrl = TextEditingController(text: customer.area);
    final addressCtrl = TextEditingController(text: customer.address ?? '');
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
                                color: AppTheme.mintLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppTheme.mint),
                              ),
                              child: const Icon(
                                Icons.edit_note_rounded,
                                color: AppTheme.teal,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Edit Investor Details',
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
                        labelText: 'Customer Full Name *',
                        prefixIcon: Icon(
                          Icons.person_outline_rounded,
                          color: AppTheme.teal,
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
                          color: AppTheme.teal,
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
                          color: AppTheme.teal,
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
                          color: AppTheme.teal,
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
                                  id: customer.id,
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
                                        'Investor $name updated successfully!',
                                      ),
                                      backgroundColor: AppTheme.teal,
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
                                        : 'Failed to update investor';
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
                                'Save Changes',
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

  void _confirmDeleteCustomer(Customer customer, bool canDelete) {
    if (!canDelete) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: Colors.orange,
                size: 28,
              ),
              const SizedBox(width: 10),
              Text(
                'Cannot Delete Investor',
                style: AppFonts.font(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                  color: AppTheme.navy,
                ),
              ),
            ],
          ),
          content: Text(
            'Monthly payouts have already started on ${customer.name}\'s active investments. According to business policy, an investor cannot be deleted until all principal is returned.',
            style: AppFonts.font(
              fontSize: 14,
              color: AppTheme.slate,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Understood',
                style: AppFonts.font(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.teal,
                ),
              ),
            ),
          ],
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(
              Icons.delete_forever_rounded,
              color: Colors.redAccent,
              size: 28,
            ),
            const SizedBox(width: 10),
            Text(
              'Delete Investor?',
              style: AppFonts.font(
                fontWeight: FontWeight.w800,
                fontSize: 17,
                color: AppTheme.navy,
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to delete "${customer.name}"? This action cannot be undone.',
          style: AppFonts.font(fontSize: 14, color: AppTheme.slate),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: AppFonts.font(
                fontWeight: FontWeight.w700,
                color: AppTheme.slate,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final provider = Provider.of<AppProvider>(context, listen: false);
              final ok = await provider.deleteCustomer(customer.id);
              if (ok && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Investor ${customer.name} deleted.'),
                    backgroundColor: Colors.redAccent,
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
                      provider.errorMessage ?? 'Failed to delete investor.',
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
              'Delete',
              style: AppFonts.font(
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showEditInvestmentModal(Customer customer, Investment investment) {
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
                                color: AppTheme.mintLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppTheme.mint),
                              ),
                              child: const Icon(
                                Icons.edit_note_rounded,
                                color: AppTheme.teal,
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
                                  'Investor: ${customer.name}',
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
                            color: AppTheme.teal,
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
                            color: AppTheme.teal,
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
                            color: AppTheme.teal,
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
                            color: AppTheme.teal,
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
                            color: AppTheme.teal,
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
                            color: AppTheme.teal,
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
                                    () => modalError = 'Please enter valid amount and return percentage',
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
                                      content: Text(
                                        'Investment details updated!',
                                      ),
                                      backgroundColor: AppTheme.teal,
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

  void _confirmDeleteInvestment(Customer customer, Investment investment) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(
              Icons.delete_forever_rounded,
              color: Colors.redAccent,
              size: 28,
            ),
            const SizedBox(width: 10),
            Text(
              'Delete Investment?',
              style: AppFonts.font(
                fontWeight: FontWeight.w800,
                fontSize: 17,
                color: AppTheme.navy,
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to delete investment of ${currencyFormat.format(investment.initialAmount)} for ${customer.name}?',
          style: AppFonts.font(fontSize: 14, color: AppTheme.slate),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: AppFonts.font(
                fontWeight: FontWeight.w700,
                color: AppTheme.slate,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              final provider = Provider.of<AppProvider>(context, listen: false);
              final ok = await provider.deleteInvestment(investment.id);
              if (ok && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Investment of ${currencyFormat.format(investment.initialAmount)} deleted.',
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
              'Delete',
              style: AppFonts.font(
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppProvider>(context);
    // Only show investor-type customers (people who invested WITH US)
    final customers = provider.investorCustomers.where((c) {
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
          // Clean White Search & Summary Header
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
                    hintText: 'Search by Customer Name, Mobile, Area...',
                    hintStyle: AppFonts.font(
                      fontSize: 13,
                      color: AppTheme.textMuted,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppTheme.teal,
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
                        color: AppTheme.teal,
                        width: 1.8,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  onChanged: (val) {
                    setState(() => _searchQuery = val.trim());
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${customers.length} Registered Investors',
                      style: AppFonts.font(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                      ),
                    ),
                    Text(
                      'Total: ${currencyFormat.format(provider.totalInvestorActivePrincipal)}',
                      style: AppFonts.font(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.teal,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Customer Cards List
          Expanded(
            child: customers.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.person_search_rounded,
                          size: 54,
                          color: AppTheme.teal,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No investors found',
                          style: AppFonts.font(
                            color: AppTheme.textSecondary,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: customers.length,
                    itemBuilder: (ctx, i) {
                      final c = customers[i];
                      return _buildInvestorPortfolioCard(c, provider);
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
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.person_add_rounded, color: Colors.white),
          label: Text(
            'Add Investor',
            style: AppFonts.font(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: Colors.white,
            ),
          ),
          onPressed: _showAddCustomerModal,
        ),
      ),
    );
  }

  // 🌟 UNIQUE INVESTOR PORTFOLIO CARD WITH LIGHT BANKING OVERLAY BOX
  Widget _buildInvestorPortfolioCard(Customer c, AppProvider provider) {
    final canDeleteCust = provider.canDeleteCustomer(c);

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
          // Header: Avatar, Name, Area, Badge & Customer Actions
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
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
                      c.name.isNotEmpty ? c.name[0].toUpperCase() : 'I',
                      style: AppFonts.font(
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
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
                        c.name,
                        style: AppFonts.font(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.navy,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${c.mobileNo} • ${c.area}',
                        style: AppFonts.font(
                          fontSize: 12,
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
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.mintLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.mint),
                  ),
                  child: Text(
                    '${c.investments.length} Inv',
                    style: AppFonts.font(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.teal,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                // Edit Investor Button
                SizedBox(
                  width: 44,
                  height: 44,
                  child: IconButton(
                    tooltip: 'Edit investor',
                    onPressed: () => _showEditCustomerModal(c),
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 20,
                      color: AppTheme.teal,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFF1F6FA),
                      shape: RoundedRectangleBorder(
                        side: const BorderSide(color: Color(0xFFD4E3F0)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                // Delete Investor Button
                SizedBox(
                  width: 44,
                  height: 44,
                  child: IconButton(
                    tooltip: canDeleteCust
                        ? 'Delete investor'
                        : 'Investor has active paid payouts',
                    onPressed: () => _confirmDeleteCustomer(c, canDeleteCust),
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 20,
                      color: canDeleteCust
                          ? Colors.redAccent
                          : Colors.grey.shade400,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: canDeleteCust
                          ? const Color(0xFFFEE2E2)
                          : const Color(0xFFF1F5F9),
                      shape: RoundedRectangleBorder(
                        side: BorderSide(
                          color: canDeleteCust
                              ? const Color(0xFFFECACA)
                              : const Color(0xFFE2E8F0),
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Sub-Items: Multiple Investments list
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: c.investments.map((inv) {
                // Business rule:
                // "once investment ku payment paid start panita return panra varaikum delete option vara kudathu"
                final canDeleteInv = provider.canDeleteInvestment(inv);

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F6FA),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text(
                            currencyFormat.format(inv.currentBalance),
                            style: AppFonts.font(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.navy,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.overlayPendingBg,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppTheme.overlayBorder),
                            ),
                            child: Text(
                              '${inv.percentageToReturn}%',
                              style: AppFonts.font(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.teal,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Date: ${inv.investmentDate}',
                                style: AppFonts.font(
                                  fontSize: 11,
                                  color: AppTheme.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                'Payout: ${inv.payoutCycleDay}th of month',
                                style: AppFonts.font(
                                  fontSize: 10,
                                  color: AppTheme.teal,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 8),
                          // Edit Investment Button
                          InkWell(
                            onTap: () => _showEditInvestmentModal(c, inv),
                            borderRadius: BorderRadius.circular(6),
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(
                                Icons.edit_outlined,
                                size: 16,
                                color: AppTheme.teal,
                              ),
                            ),
                          ),
                          // Delete Investment Button ONLY when payouts haven't started OR principal is fully returned!
                          if (canDeleteInv) ...[
                            const SizedBox(width: 4),
                            InkWell(
                              onTap: () => _confirmDeleteInvestment(c, inv),
                              borderRadius: BorderRadius.circular(6),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 16,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),

          // 🌟 UNIQUE HIGHLIGHTED OVERLAY BOX FOR INVESTORS
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: AppTheme.overlayPendingBg,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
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
                      'TOTAL ACTIVE PRINCIPAL',
                      style: AppFonts.font(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.teal,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      currencyFormat.format(c.activePrincipal),
                      style: AppFonts.font(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.navy,
                      ),
                    ),
                  ],
                ),
                // Signature Navy -> Teal -> Mint Gradient Pill Button
                Container(
                  height: 38,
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
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    onPressed: () => _showAddInvestmentModal(c),
                    icon: const Icon(
                      Icons.add_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                    label: Text(
                      'Add Inv',
                      style: AppFonts.font(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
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
