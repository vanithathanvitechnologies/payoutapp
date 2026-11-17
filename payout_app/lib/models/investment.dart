class Investment {
  final int id;
  final int customerId;
  final double initialAmount;
  final double currentBalance;
  final double percentageToReturn;
  final String investmentDate;
  final int payoutDayOffset;
  final String status;
  final String capitalType; // 'investor' or 'investment'
  final String? notes;

  Investment({
    required this.id,
    required this.customerId,
    required this.initialAmount,
    required this.currentBalance,
    required this.percentageToReturn,
    required this.investmentDate,
    this.payoutDayOffset = 2,
    this.status = 'active',
    this.capitalType = 'investor',
    this.notes,
  });

  bool get isInvestor => capitalType != 'investment';
  bool get isInvestment => capitalType == 'investment';

  double get monthlyPayoutAmount =>
      (currentBalance * percentageToReturn) / 100.0;

  static DateTime? firstPayoutDateFor({
    required String investmentDate,
    required int payoutDayOffset,
  }) {
    final date = DateTime.tryParse(investmentDate);
    if (date == null) return null;

    final payoutAnchor = date.add(Duration(days: payoutDayOffset));
    final nextMonth = DateTime(date.year, date.month + 1);
    final daysInNextMonth = DateTime(
      nextMonth.year,
      nextMonth.month + 1,
      0,
    ).day;
    return DateTime(
      nextMonth.year,
      nextMonth.month,
      payoutAnchor.day.clamp(1, daysInNextMonth).toInt(),
    );
  }

  DateTime? get firstPayoutDate => firstPayoutDateFor(
    investmentDate: investmentDate,
    payoutDayOffset: payoutDayOffset,
  );

  DateTime? payoutDateForMonth(DateTime month) {
    final firstPayout = firstPayoutDate;
    if (firstPayout == null) return null;

    final requestedMonth = DateTime(month.year, month.month);
    final firstPayoutMonth = DateTime(firstPayout.year, firstPayout.month);
    if (requestedMonth.isBefore(firstPayoutMonth)) return firstPayout;

    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    return DateTime(
      month.year,
      month.month,
      firstPayout.day.clamp(1, daysInMonth).toInt(),
    );
  }

  int get payoutCycleDay {
    return firstPayoutDate?.day ?? 12;
  }

  factory Investment.fromJson(Map<String, dynamic> json) {
    final rawType = (json['capital_type'] ?? json['type'] ?? 'investor')
        .toString()
        .trim()
        .toLowerCase();
    final capType = rawType == 'investment' ? 'investment' : 'investor';

    return Investment(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id'].toString()) ?? 0,
      customerId: json['customer_id'] is int
          ? json['customer_id']
          : int.tryParse(json['customer_id'].toString()) ?? 0,
      initialAmount: (json['initial_amount'] is num)
          ? (json['initial_amount'] as num).toDouble()
          : double.tryParse(json['initial_amount'].toString()) ?? 0.0,
      currentBalance: (json['current_balance'] is num)
          ? (json['current_balance'] as num).toDouble()
          : double.tryParse(json['current_balance'].toString()) ?? 0.0,
      percentageToReturn: (json['percentage_to_return'] is num)
          ? (json['percentage_to_return'] as num).toDouble()
          : double.tryParse(json['percentage_to_return'].toString()) ?? 0.0,
      investmentDate: json['investment_date'] ?? '',
      payoutDayOffset: json['payout_day_offset'] is int
          ? json['payout_day_offset']
          : int.tryParse(json['payout_day_offset']?.toString() ?? '2') ?? 2,
      status: json['status'] ?? 'active',
      capitalType: capType,
      notes: json['notes'],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'customer_id': customerId,
    'initial_amount': initialAmount,
    'current_balance': currentBalance,
    'percentage_to_return': percentageToReturn,
    'investment_date': investmentDate,
    'payout_day_offset': payoutDayOffset,
    'status': status,
    'capital_type': capitalType,
    'notes': notes,
  };
}
