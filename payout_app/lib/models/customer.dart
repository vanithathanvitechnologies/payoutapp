import 'investment.dart';

class Customer {
  final int id;
  final String name;
  final String mobileNo;
  final String area;
  final String? address;
  final String capitalType; // 'investor' (we pay return) or 'investment' (they pay return)
  final double totalInvested;
  final double activePrincipal;
  final List<Investment> investments;

  Customer({
    required this.id,
    required this.name,
    required this.mobileNo,
    required this.area,
    this.address,
    this.capitalType = 'investor',
    this.totalInvested = 0.0,
    this.activePrincipal = 0.0,
    this.investments = const [],
  });

  bool get isInvestor => capitalType != 'investment';
  bool get isInvestment => capitalType == 'investment';

  factory Customer.fromJson(Map<String, dynamic> json) {
    var invList = <Investment>[];
    if (json['investments'] != null && json['investments'] is List) {
      invList = (json['investments'] as List)
          .map((i) => Investment.fromJson(i))
          .toList();
    }

    double totInv = (json['total_invested'] is num)
        ? (json['total_invested'] as num).toDouble()
        : double.tryParse(json['total_invested']?.toString() ?? '0') ?? 0.0;

    double actPrinc = (json['active_principal'] is num)
        ? (json['active_principal'] as num).toDouble()
        : double.tryParse(json['active_principal']?.toString() ?? '0') ?? 0.0;

    // If aggregate was not provided by SQL, compute from investments list
    if (totInv == 0.0 && invList.isNotEmpty) {
      totInv = invList.fold(0.0, (sum, i) => sum + i.initialAmount);
    }
    if (actPrinc == 0.0 && invList.isNotEmpty) {
      actPrinc = invList.fold(0.0, (sum, i) => sum + i.currentBalance);
    }

    final rawType = (json['capital_type'] ?? json['type'] ?? 'investor').toString().trim().toLowerCase();
    final capType = rawType == 'investment' ? 'investment' : 'investor';

    return Customer(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      name: json['name'] ?? '',
      mobileNo: json['mobile_no'] ?? '',
      area: json['area'] ?? '',
      address: json['address'],
      capitalType: capType,
      totalInvested: totInv,
      activePrincipal: actPrinc,
      investments: invList,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'mobile_no': mobileNo,
    'area': area,
    'address': address,
    'capital_type': capitalType,
    'total_invested': totalInvested,
    'active_principal': activePrincipal,
    'investments': investments.map((i) => i.toJson()).toList(),
  };
}
