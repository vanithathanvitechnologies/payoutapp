class PrincipalReturn {
  final int id;
  final int investmentId;
  final int customerId;
  final double returnAmount;
  final double previousBalance;
  final double newBalance;
  final String returnDate;
  final String paymentMode;
  final String? referenceNo;
  final String? notes;
  final String? customerName;
  final String? mobileNo;
  final double percentageToReturn;
  final String capitalType; // 'investor' or 'investment'

  PrincipalReturn({
    required this.id,
    required this.investmentId,
    required this.customerId,
    required this.returnAmount,
    required this.previousBalance,
    required this.newBalance,
    required this.returnDate,
    required this.paymentMode,
    this.referenceNo,
    this.notes,
    this.customerName,
    this.mobileNo,
    this.percentageToReturn = 0.0,
    this.capitalType = 'investor',
  });

  bool get isInvestor => capitalType != 'investment';
  bool get isInvestment => capitalType == 'investment';

  double get newMonthlyPayout => (newBalance * percentageToReturn) / 100.0;

  factory PrincipalReturn.fromJson(Map<String, dynamic> json) {
    final rawType = (json['capital_type'] ?? json['type'] ?? 'investor').toString().trim().toLowerCase();
    final capType = rawType == 'investment' ? 'investment' : 'investor';

    return PrincipalReturn(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      investmentId: json['investment_id'] is int ? json['investment_id'] : int.tryParse(json['investment_id'].toString()) ?? 0,
      customerId: json['customer_id'] is int ? json['customer_id'] : int.tryParse(json['customer_id'].toString()) ?? 0,
      returnAmount: (json['return_amount'] is num) ? (json['return_amount'] as num).toDouble() : double.tryParse(json['return_amount'].toString()) ?? 0.0,
      previousBalance: (json['previous_balance'] is num) ? (json['previous_balance'] as num).toDouble() : double.tryParse(json['previous_balance'].toString()) ?? 0.0,
      newBalance: (json['new_balance'] is num) ? (json['new_balance'] as num).toDouble() : double.tryParse(json['new_balance'].toString()) ?? 0.0,
      returnDate: json['return_date'] ?? '',
      paymentMode: json['payment_mode'] ?? 'Cash',
      referenceNo: json['reference_no'],
      notes: json['notes'],
      customerName: json['customer_name'],
      mobileNo: json['mobile_no'],
      percentageToReturn: (json['percentage_to_return'] is num) ? (json['percentage_to_return'] as num).toDouble() : double.tryParse(json['percentage_to_return']?.toString() ?? '0') ?? 0.0,
      capitalType: capType,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'investment_id': investmentId,
    'customer_id': customerId,
    'return_amount': returnAmount,
    'previous_balance': previousBalance,
    'new_balance': newBalance,
    'return_date': returnDate,
    'payment_mode': paymentMode,
    'reference_no': referenceNo,
    'notes': notes,
    'customer_name': customerName,
    'mobile_no': mobileNo,
    'percentage_to_return': percentageToReturn,
    'capital_type': capitalType,
  };
}
