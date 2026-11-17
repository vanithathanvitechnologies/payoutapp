import 'package:flutter_test/flutter_test.dart';
import 'package:payout_app/models/customer.dart';
import 'package:payout_app/models/investment.dart';
import 'package:payout_app/models/payout.dart';
import 'package:payout_app/models/principal_return.dart';
import 'package:payout_app/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('API requests use the active logged-in user ID', () async {
    SharedPreferences.setMockInitialValues({});
    AuthService.setCurrentUserId(42);

    expect(await AuthService().getCurrentUserId(), 42);

    AuthService.setCurrentUserId(null);
  });

  test('Payout App Models and Calculations Test', () {
    // 1. Initial Investment: 10,00,000 at 2% on 10th of month
    final inv = Investment(
      id: 1,
      customerId: 1,
      initialAmount: 1000000.0,
      currentBalance: 1000000.0,
      percentageToReturn: 2.0,
      investmentDate: '2026-10-10',
      payoutDayOffset: 2,
    );

    expect(inv.monthlyPayoutAmount, 20000.0);
    // Payout cycle is 10 + 2 = 12th
    expect(inv.payoutCycleDay, 12);

    // 2. Customer returns 5,00,000
    // "ipo oru customer 10,00,000 vangirukanga 5,00,000 ku mattum dhan next month la iruka payout generate aganum"
    final returnTransaction = PrincipalReturn(
      id: 1,
      investmentId: 1,
      customerId: 1,
      returnAmount: 500000.0,
      previousBalance: 1000000.0,
      newBalance: 500000.0,
      returnDate: '2026-10-25',
      paymentMode: 'Bank Transfer',
      percentageToReturn: 2.0,
    );

    expect(returnTransaction.newBalance, 500000.0);
    // Next monthly payout is strictly on 5,00,000 * 2% = 10,000!
    expect(returnTransaction.newMonthlyPayout, 10000.0);

    // 3. New Payout record generated on remaining 5,00,000 balance
    final nextPayout = Payout(
      id: 2,
      investmentId: 1,
      customerId: 1,
      dueDate: '2026-11-12',
      principalAmount: 500000.0,
      percentageValue: 2.0,
      percentageAmount: 10000.0,
      status: 'pending',
      customerName: 'Karthik Raja',
    );

    expect(nextPayout.principalAmount, 500000.0);
    expect(nextPayout.percentageAmount, 10000.0);
    expect(nextPayout.isPaid, false);
  });

  test('Payout starts next month on the date plus the configured offset', () {
    final investment = Investment(
      id: 2,
      customerId: 1,
      initialAmount: 100000,
      currentBalance: 100000,
      percentageToReturn: 2,
      investmentDate: '2026-11-13',
      payoutDayOffset: 2,
    );

    expect(investment.firstPayoutDate, DateTime(2026, 12, 15));
    expect(
      investment.payoutDateForMonth(DateTime(2026, 11)),
      DateTime(2026, 12, 15),
    );
    expect(
      investment.payoutDateForMonth(DateTime(2027, 1)),
      DateTime(2027, 1, 15),
    );
  });

  test('Payout delay is measured from the scheduled due date', () {
    final paidLate = Payout(
      id: 1,
      investmentId: 1,
      customerId: 1,
      dueDate: '2026-12-15',
      principalAmount: 100000,
      percentageValue: 2,
      percentageAmount: 2000,
      status: 'paid',
      paymentDate: '2026-12-17',
    );
    final paidEarly = Payout(
      id: 2,
      investmentId: 1,
      customerId: 1,
      dueDate: '2026-12-15',
      principalAmount: 100000,
      percentageValue: 2,
      percentageAmount: 2000,
      status: 'paid',
      paymentDate: '2026-12-14',
    );

    expect(paidLate.delayDays, 2);
    expect(paidEarly.delayDays, 0);
  });
}
