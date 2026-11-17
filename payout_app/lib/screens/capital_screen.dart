// capital_screen.dart
// "Capital" section — 2 tabs:
//   Tab 1 "Investors"   : people who gave money TO US  (we pay them)
//   Tab 2 "Investments" : parties we gave money TO     (they pay us)

import 'package:flutter/material.dart';
import '../utils/app_theme.dart';
import 'investors_screen.dart';
import 'investment_parties_screen.dart';

class CapitalScreen extends StatefulWidget {
  /// If non-null, the tab bar opens on this index (0 = Investors, 1 = Investments).
  final int initialTab;
  const CapitalScreen({super.key, this.initialTab = 0});

  @override
  State<CapitalScreen> createState() => _CapitalScreenState();
}

class _CapitalScreenState extends State<CapitalScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController =
        TabController(length: 2, vsync: this, initialIndex: widget.initialTab);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        // ── Title row ──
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
                'Capital',
                overflow: TextOverflow.ellipsis,
                style: AppFonts.font(
                  fontWeight: FontWeight.w900,
                  fontSize: 19,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        // ── Tabs ──
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withOpacity(0.65),
          indicatorColor: AppTheme.mint,
          indicatorWeight: 3,
          labelStyle:
              AppFonts.font(fontWeight: FontWeight.w800, fontSize: 14),
          unselectedLabelStyle:
              AppFonts.font(fontWeight: FontWeight.w600, fontSize: 14),
          tabs: const [
            Tab(
              icon: Icon(Icons.people_alt_rounded, size: 18),
              text: 'Investors',
            ),
            Tab(
              icon: Icon(Icons.trending_up_rounded, size: 18),
              text: 'Investments',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          // Tab 1 — Investors (people who gave money to us)
          InvestorsScreen(),
          // Tab 2 — Investments (places we put our money into)
          InvestmentPartiesScreen(),
        ],
      ),
    );
  }
}
