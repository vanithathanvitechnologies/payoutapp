import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/customer.dart';
import '../models/investment.dart';
import '../models/payout.dart';
import '../models/principal_return.dart';
import 'auth_service.dart';

class ApiService {
  final AuthService _authService = AuthService();

  static const _jsonHeaders = {'Content-Type': 'application/json'};

  Future<Map<String, dynamic>> _postMutation(
    String endpoint,
    Map<String, dynamic> body,
    String action,
  ) async {
    try {
      final baseUrl = await _authService.getServerUrl();
      final response = await http
          .post(
            Uri.parse('$baseUrl/$endpoint'),
            headers: _jsonHeaders,
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 8));
      return _parseMutationResponse(response, action);
    } catch (error) {
      return {
        'success': false,
        'message': 'Unable to connect to the server to $action: $error',
      };
    }
  }

  Map<String, dynamic> _parseMutationResponse(
    http.Response response,
    String action,
  ) {
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      return {
        'success': false,
        'message':
            'The server returned an invalid response while trying to $action.',
      };
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      return {
        ...decoded,
        'success': false,
        'message':
            decoded['message'] ??
            'The server rejected the request to $action (HTTP ${response.statusCode}).',
      };
    }
    return decoded;
  }

  Future<List<T>> _getList<T>(
    Uri uri,
    T Function(Map<String, dynamic>) parseItem,
    String resourceName,
  ) async {
    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw StateError('Server returned HTTP ${response.statusCode}.');
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> ||
          decoded['success'] != true ||
          decoded['data'] is! List) {
        final message = decoded is Map ? decoded['message'] : null;
        throw StateError(
          message?.toString() ??
              'The server returned invalid $resourceName data.',
        );
      }
      return (decoded['data'] as List).map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('The server returned an invalid item.');
        }
        return parseItem(item);
      }).toList();
    } catch (error) {
      throw StateError('Unable to load $resourceName from the server: $error');
    }
  }

  Future<Uri> _endpoint(
    String path,
    Map<String, String> queryParameters,
  ) async {
    final baseUrl = await _authService.getServerUrl();
    return Uri.parse('$baseUrl/$path').replace(
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );
  }

  Future<Map<String, dynamic>> login(String username, String password) async {
    return _postMutation('login.php', {
      'username': username,
      'password': password,
    }, 'log in');
  }

  Future<List<Customer>> getCustomers({String? search}) async {
    final userId = await _authService.getCurrentUserId();
    final query = <String, String>{'user_id': '$userId'};
    if (search != null && search.isNotEmpty) {
      query['search'] = search;
    }
    return _getList(
      await _endpoint('investors.php', query),
      Customer.fromJson,
      'investors',
    );
  }

  Future<Map<String, dynamic>> addCustomer({
    required String name,
    required String mobileNo,
    required String area,
    String? address,
    required double initialAmount,
    required double percentageToReturn,
    required String investmentDate,
    int payoutDayOffset = 2,
    String capitalType = 'investor',
    String? notes,
  }) async {
    final userId = await _authService.getCurrentUserId();
    return _postMutation('investors.php', {
      'name': name,
      'mobile_no': mobileNo,
      'area': area,
      'address': address,
      'initial_amount': initialAmount,
      'percentage_to_return': percentageToReturn,
      'investment_date': investmentDate,
      'payout_day_offset': payoutDayOffset,
      'first_payout_date': Investment.firstPayoutDateFor(
        investmentDate: investmentDate,
        payoutDayOffset: payoutDayOffset,
      )?.toIso8601String().substring(0, 10),
      'capital_type': capitalType,
      'notes': notes,
      'user_id': userId,
      'created_by_user_id': userId,
    }, 'create the customer');
  }

  Future<Map<String, dynamic>> addInvestment({
    required int customerId,
    required double amount,
    required double percentageToReturn,
    required String investmentDate,
    int payoutDayOffset = 2,
    String? notes,
  }) async {
    return _postMutation('investments.php', {
      'customer_id': customerId,
      'initial_amount': amount,
      'percentage_to_return': percentageToReturn,
      'investment_date': investmentDate,
      'payout_day_offset': payoutDayOffset,
      'first_payout_date': Investment.firstPayoutDateFor(
        investmentDate: investmentDate,
        payoutDayOffset: payoutDayOffset,
      )?.toIso8601String().substring(0, 10),
      'notes': notes,
    }, 'add the investment');
  }

  Future<List<Payout>> getPayouts({String? filter, String? status}) async {
    final userId = await _authService.getCurrentUserId();
    final query = <String, String>{'user_id': '$userId'};
    if (filter != null) query['filter'] = filter;
    if (status != null) query['status'] = status;
    return _getList(
      await _endpoint('payouts.php', query),
      Payout.fromJson,
      'payouts',
    );
  }

  Future<Map<String, dynamic>> markPayoutPaid({
    required int payoutId,
    required String paymentDate,
    required String paymentMode,
    required double paidAmount,
    String? reference,
    String? notes,
  }) async {
    final userId = await _authService.getCurrentUserId();
    return _postMutation('payouts.php', {
      'action': 'mark_paid',
      'payout_id': payoutId,
      'payment_date': paymentDate,
      'payment_mode': paymentMode,
      'paid_amount': paidAmount,
      'payment_reference': reference,
      'notes': notes,
      'paid_by_user_id': userId,
    }, 'mark payout as paid');
  }

  Future<Map<String, dynamic>> processPrincipalReturn({
    required int investmentId,
    required double returnAmount,
    required String returnDate,
    required String paymentMode,
    String? referenceNo,
    String? notes,
  }) async {
    final userId = await _authService.getCurrentUserId();
    return _postMutation('returns.php', {
      'investment_id': investmentId,
      'return_amount': returnAmount,
      'return_date': returnDate,
      'payment_mode': paymentMode,
      'reference_no': referenceNo,
      'notes': notes,
      'user_id': userId,
    }, 'process principal return');
  }

  Future<List<PrincipalReturn>> getReturnsHistory() async {
    final userId = await _authService.getCurrentUserId();
    return _getList(
      await _endpoint('returns.php', {'user_id': '$userId'}),
      PrincipalReturn.fromJson,
      'return history',
    );
  }

  Future<Map<String, dynamic>> updateCustomer({
    required int id,
    required String name,
    required String mobileNo,
    required String area,
    String? address,
  }) {
    return _postMutation('investors.php', {
      'action': 'update',
      'id': id,
      'name': name,
      'mobile_no': mobileNo,
      'area': area,
      'address': address,
    }, 'update the investor');
  }

  Future<Map<String, dynamic>> deleteCustomer(int id) {
    return _postMutation('investors.php', {
      'action': 'delete',
      'id': id,
    }, 'delete the investor');
  }

  Future<Map<String, dynamic>> updateInvestment({
    required int id,
    required double initialAmount,
    required double currentBalance,
    required double percentageToReturn,
    required String investmentDate,
    int payoutDayOffset = 2,
    String status = 'active',
    String? notes,
  }) {
    return _postMutation('investments.php', {
      'action': 'update',
      'id': id,
      'initial_amount': initialAmount,
      'current_balance': currentBalance,
      'percentage_to_return': percentageToReturn,
      'investment_date': investmentDate,
      'payout_day_offset': payoutDayOffset,
      'first_payout_date': Investment.firstPayoutDateFor(
        investmentDate: investmentDate,
        payoutDayOffset: payoutDayOffset,
      )?.toIso8601String().substring(0, 10),
      'status': status,
      'notes': notes,
    }, 'update the investment');
  }

  Future<Map<String, dynamic>> deleteInvestment(int id) {
    return _postMutation('investments.php', {
      'action': 'delete',
      'id': id,
    }, 'delete the investment');
  }

  Future<Map<String, dynamic>> updatePayout({
    required int id,
    required String dueDate,
    required double percentageAmount,
    double paidAmount = 0.0,
    String status = 'pending',
    String? paymentDate,
    String? paymentMode,
    String? paymentReference,
    String? notes,
  }) {
    return _postMutation('payouts.php', {
      'action': 'update',
      'payout_id': id,
      'due_date': dueDate,
      'percentage_amount': percentageAmount,
      'paid_amount': paidAmount,
      'status': status,
      'payment_date': paymentDate,
      'payment_mode': paymentMode,
      'payment_reference': paymentReference,
      'notes': notes,
    }, 'update the payout');
  }

  Future<Map<String, dynamic>> deletePayout(int id) {
    return _postMutation('payouts.php', {
      'action': 'delete',
      'payout_id': id,
    }, 'delete the payout');
  }

  Future<Map<String, dynamic>> updatePrincipalReturn({
    required int id,
    required String returnDate,
    required String paymentMode,
    String? referenceNo,
    String? notes,
  }) {
    return _postMutation('returns.php', {
      'action': 'update',
      'id': id,
      'return_date': returnDate,
      'payment_mode': paymentMode,
      'reference_no': referenceNo,
      'notes': notes,
    }, 'update the return');
  }

  Future<Map<String, dynamic>> deletePrincipalReturn(int id) {
    return _postMutation('returns.php', {
      'action': 'delete',
      'id': id,
    }, 'delete the return');
  }
}
