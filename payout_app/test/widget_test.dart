import 'package:flutter_test/flutter_test.dart';
import 'package:payout_app/models/customer.dart';
import 'package:payout_app/models/investment.dart';
import 'package:payout_app/models/payout.dart';
import 'package:payout_app/models/principal_return.dart';
import 'package:payout_app/providers/app_provider.dart';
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

  test(
    'Pending list hides next-month dues until that month starts for both investors and investments',
    () {
      final investorInv = Investment(
        id: 101,
        customerId: 1,
        initialAmount: 100000,
        currentBalance: 100000,
        percentageToReturn: 2,
        investmentDate: '2026-11-23',
        payoutDayOffset: 2,
        capitalType: 'investor',
      );
      final investorCustomer = Customer(
        id: 1,
        name: 'Investor One',
        mobileNo: '9876543210',
        area: 'Chennai',
        capitalType: 'investor',
        investments: [investorInv],
      );

      final investmentInv = Investment(
        id: 201,
        customerId: 2,
        initialAmount: 50000,
        currentBalance: 50000,
        percentageToReturn: 2,
        investmentDate: '2026-11-23',
        payoutDayOffset: 2,
        capitalType: 'investment',
      );
      final investmentCustomer = Customer(
        id: 2,
        name: 'thanvi2',
        mobileNo: '324234',
        area: 'fsd',
        capitalType: 'investment',
        investments: [investmentInv],
      );

      final payouts = [
        Payout(
          id: 1,
          investmentId: 101,
          customerId: 1,
          dueDate: '2026-12-25',
          principalAmount: 100000,
          percentageValue: 2,
          percentageAmount: 2000,
          paidAmount: 2000,
          status: 'paid',
          capitalType: 'investor',
          paymentDate: '2026-12-25',
          customerName: 'Investor One',
        ),
        Payout(
          id: 2,
          investmentId: 101,
          customerId: 1,
          dueDate: '2027-01-25',
          principalAmount: 100000,
          percentageValue: 2,
          percentageAmount: 2000,
          status: 'pending',
          capitalType: 'investor',
          customerName: 'Investor One',
        ),
        Payout(
          id: 3,
          investmentId: 201,
          customerId: 2,
          dueDate: '2026-12-25',
          principalAmount: 50000,
          percentageValue: 2,
          percentageAmount: 1000,
          paidAmount: 1000,
          status: 'paid',
          capitalType: 'investment',
          paymentDate: '2026-12-25',
          customerName: 'thanvi2',
        ),
        Payout(
          id: 4,
          investmentId: 201,
          customerId: 2,
          dueDate: '2027-01-25',
          principalAmount: 50000,
          percentageValue: 2,
          percentageAmount: 1000,
          status: 'pending',
          capitalType: 'investment',
          customerName: 'thanvi2',
        ),
      ];

      // On 31 Dec 2026, Jan 2027 dues must NOT appear in pending lists
      final decDate = DateTime(2026, 12, 31);
      expect(
        AppProvider.buildPendingPayoutsForMonth(
          sourceCustomers: [investorCustomer],
          allPayouts: payouts,
          referenceDate: decDate,
        ),
        isEmpty,
      );
      expect(
        AppProvider.buildPendingPayoutsForMonth(
          sourceCustomers: [investmentCustomer],
          allPayouts: payouts,
          referenceDate: decDate,
        ),
        isEmpty,
      );

      // Once Jan 2027 starts (1 Jan 2027), Jan dues appear in both lists
      final janStart = DateTime(2027, 1, 1);
      final janInvestorPending = AppProvider.buildPendingPayoutsForMonth(
        sourceCustomers: [investorCustomer],
        allPayouts: payouts,
        referenceDate: janStart,
      );
      final janInvestmentPending = AppProvider.buildPendingPayoutsForMonth(
        sourceCustomers: [investmentCustomer],
        allPayouts: payouts,
        referenceDate: janStart,
      );

      expect(janInvestorPending.length, 1);
      expect(janInvestorPending.first.dueDate, '2027-01-25');
      expect(janInvestmentPending.length, 1);
      expect(janInvestmentPending.first.dueDate, '2027-01-25');
    },
  );

  test(
    'New Dec investment with first payout in Jan stays hidden in Dec and shows in Jan',
    () {
      final newInv = Investment(
        id: 301,
        customerId: 3,
        initialAmount: 75000,
        currentBalance: 75000,
        percentageToReturn: 2,
        investmentDate: '2026-12-23',
        payoutDayOffset: 2,
        capitalType: 'investment',
      );
      final newCustomer = Customer(
        id: 3,
        name: 'New Party',
        mobileNo: '9999999999',
        area: 'Madurai',
        capitalType: 'investment',
        investments: [newInv],
      );

      // Even with no backend payout rows yet, synthetic pending must not appear in Dec 2026
      expect(
        AppProvider.buildPendingPayoutsForMonth(
          sourceCustomers: [newCustomer],
          allPayouts: const [],
          referenceDate: DateTime(2026, 12, 31),
        ),
        isEmpty,
      );

      // Appears as soon as Jan 2027 starts
      final janPending = AppProvider.buildPendingPayoutsForMonth(
        sourceCustomers: [newCustomer],
        allPayouts: const [],
        referenceDate: DateTime(2027, 1, 1),
      );
      expect(janPending.length, 1);
      expect(janPending.first.dueDate, '2027-01-25');
    },
  );

  test(
    'Pending list shows current-month unpaid due and excludes cancelled or closed records',
    () {
      final activeInv = Investment(
        id: 401,
        customerId: 4,
        initialAmount: 100000,
        currentBalance: 100000,
        percentageToReturn: 2,
        investmentDate: '2026-10-10',
        payoutDayOffset: 2,
        capitalType: 'investor',
      );
      final closedInv = Investment(
        id: 402,
        customerId: 4,
        initialAmount: 50000,
        currentBalance: 0,
        percentageToReturn: 2,
        investmentDate: '2026-10-10',
        payoutDayOffset: 2,
        status: 'closed',
        capitalType: 'investor',
      );
      final customer = Customer(
        id: 4,
        name: 'Active & Closed',
        mobileNo: '8888888888',
        area: 'Coimbatore',
        capitalType: 'investor',
        investments: [activeInv, closedInv],
      );

      final payouts = [
        // Stale past-month pending row
        Payout(
          id: 10,
          investmentId: 401,
          customerId: 4,
          dueDate: '2026-11-12',
          principalAmount: 100000,
          percentageValue: 2,
          percentageAmount: 2000,
          status: 'pending',
          capitalType: 'investor',
        ),
        // Current-month pending row
        Payout(
          id: 11,
          investmentId: 401,
          customerId: 4,
          dueDate: '2026-12-12',
          principalAmount: 100000,
          percentageValue: 2,
          percentageAmount: 2000,
          status: 'pending',
          capitalType: 'investor',
        ),
        // Cancelled row in current month for closed investment
        Payout(
          id: 12,
          investmentId: 402,
          customerId: 4,
          dueDate: '2026-12-12',
          principalAmount: 50000,
          percentageValue: 2,
          percentageAmount: 1000,
          status: 'cancelled',
          capitalType: 'investor',
        ),
      ];

      final decPending = AppProvider.buildPendingPayoutsForMonth(
        sourceCustomers: [customer],
        allPayouts: payouts,
        referenceDate: DateTime(2026, 12, 15),
      );

      expect(decPending.length, 1);
      expect(decPending.first.id, 11);
      expect(decPending.first.dueDate, '2026-12-12');
    },
  );
}
