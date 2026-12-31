class Payout {
  final int id;
  final int investmentId;
  final int customerId;
  final String dueDate;
  final double principalAmount;
  final double percentageValue;
  final double percentageAmount;
  final double paidAmount;
  final String status; // 'pending' or 'paid'
  final String capitalType; // 'investor' or 'investment'
  final String? paymentDate;
  final String? paymentMode;
  final String? paymentReference;
  final String? notes;
  final String? customerName;
  final String? mobileNo;
  final String? area;

  Payout({
    required this.id,
    required this.investmentId,
    required this.customerId,
    required this.dueDate,
    required this.principalAmount,
    required this.percentageValue,
    required this.percentageAmount,
    this.paidAmount = 0.0,
    this.status = 'pending',
    this.capitalType = 'investor',
    this.paymentDate,
    this.paymentMode,
    this.paymentReference,
    this.notes,
    this.customerName,
    this.mobileNo,
    this.area,
  });

  bool get isPaid => status.toLowerCase() == 'paid';
  bool get isPending => status.toLowerCase() == 'pending';
  bool get isInvestor => capitalType != 'investment';
  bool get isInvestment => capitalType == 'investment';

  int get delayDays {
    if (!isPaid || paymentDate == null) return 0;
    final due = DateTime.tryParse(dueDate);
    final paid = DateTime.tryParse(paymentDate!);
    if (due == null || paid == null) return 0;
    return paid.difference(due).inDays.clamp(0, 999999).toInt();
  }

  Payout copyWith({String? dueDate}) => Payout(
    id: id,
    investmentId: investmentId,
    customerId: customerId,
    dueDate: dueDate ?? this.dueDate,
    principalAmount: principalAmount,
    percentageValue: percentageValue,
    percentageAmount: percentageAmount,
    paidAmount: paidAmount,
    status: status,
    capitalType: capitalType,
    paymentDate: paymentDate,
    paymentMode: paymentMode,
    paymentReference: paymentReference,
    notes: notes,
    customerName: customerName,
    mobileNo: mobileNo,
    area: area,
  );

  factory Payout.fromJson(Map<String, dynamic> json) {
    final rawType = (json['capital_type'] ?? json['type'] ?? 'investor')
        .toString()
        .trim()
        .toLowerCase();
    final capType = rawType == 'investment' ? 'investment' : 'investor';

    return Payout(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id'].toString()) ?? 0,
      investmentId: json['investment_id'] is int
          ? json['investment_id']
          : int.tryParse(json['investment_id'].toString()) ?? 0,
      customerId: json['customer_id'] is int
          ? json['customer_id']
          : int.tryParse(json['customer_id'].toString()) ?? 0,
      dueDate: json['due_date'] ?? '',
      principalAmount: (json['principal_amount'] is num)
          ? (json['principal_amount'] as num).toDouble()
          : double.tryParse(json['principal_amount'].toString()) ?? 0.0,
      percentageValue: (json['percentage_value'] is num)
          ? (json['percentage_value'] as num).toDouble()
          : double.tryParse(json['percentage_value'].toString()) ?? 0.0,
      percentageAmount: (json['percentage_amount'] is num)
          ? (json['percentage_amount'] as num).toDouble()
          : double.tryParse(json['percentage_amount'].toString()) ?? 0.0,
      paidAmount: (json['paid_amount'] is num)
          ? (json['paid_amount'] as num).toDouble()
          : double.tryParse(json['paid_amount']?.toString() ?? '0') ?? 0.0,
      status: json['status'] ?? 'pending',
      capitalType: capType,
      paymentDate: json['payment_date'],
      paymentMode: json['payment_mode'],
      paymentReference: json['payment_reference'],
      notes: json['notes'],
      customerName: json['customer_name'],
      mobileNo: json['mobile_no'],
      area: json['area'],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'investment_id': investmentId,
    'customer_id': customerId,
    'due_date': dueDate,
    'principal_amount': principalAmount,
    'percentage_value': percentageValue,
    'percentage_amount': percentageAmount,
    'paid_amount': paidAmount,
    'status': status,
    'capital_type': capitalType,
    'payment_date': paymentDate,
    'payment_mode': paymentMode,
    'payment_reference': paymentReference,
    'notes': notes,
    'customer_name': customerName,
    'mobile_no': mobileNo,
    'area': area,
  };
}
