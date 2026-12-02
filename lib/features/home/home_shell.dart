import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/l10n/strings.dart';
import '../../core/settings/app_settings.dart';
import '../booking/booking_screen.dart';
import '../history/history_screen.dart';
import '../profile/profile_screen.dart';
import '../support/support_screen.dart';

const _green     = KorechaColors.deepGreen;
const _darkGreen = Color(0xFF004D26);
const _gold      = KorechaColors.gold;

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  final _screens = const [
    BookingScreen(),
    HistoryScreen(),
    SupportScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<AppSettings>().locale.languageCode;

    return Scaffold(
      key: ValueKey(lang),
      body: _screens[_index],
      bottomNavigationBar: _KorechaNavBar(
        index: _index,
        onSelect: (i) => setState(() => _index = i),
      ),
    );
  }
}

// ── Custom Korecha branded bottom nav bar ─────────────────────────────────────
class _KorechaNavBar extends StatelessWidget {
  const _KorechaNavBar({
    required this.index,
    required this.onSelect,
  });

  final int                  index;
  final ValueChanged<int>    onSelect;

  @override
  Widget build(BuildContext context) {
    final items = [
      _NavItem(
        icon:          Icons.directions_car_outlined,
        activeIcon:    Icons.directions_car_rounded,
        label:         S.of(context, 'nav.ride'),
      ),
      _NavItem(
        icon:          Icons.receipt_long_outlined,
        activeIcon:    Icons.receipt_long_rounded,
        label:         S.of(context, 'nav.trips'),
      ),
      _NavItem(
        icon:          Icons.support_agent_outlined,
        activeIcon:    Icons.support_agent_rounded,
        label:         S.of(context, 'nav.support'),
      ),
      _NavItem(
        icon:          Icons.person_outline_rounded,
        activeIcon:    Icons.person_rounded,
        label:         S.of(context, 'nav.account'),
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              for (int i = 0; i < items.length; i++)
                Expanded(
                  child: _NavButton(
                    item:     items[i],
                    selected: index == i,
                    onTap:    () => onSelect(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  final IconData icon;
  final IconData activeIcon;
  final String   label;
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItem     item;
  final bool         selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? _green.withValues(alpha: 0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon with optional gold indicator dot
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 40,
                  height: 36,
                  decoration: BoxDecoration(
                    color: selected
                        ? _green
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    selected ? item.activeIcon : item.icon,
                    size: 22,
                    color: selected ? Colors.white : const Color(0xFF999999),
                  ),
                ),
                // Gold top-border accent when selected
                if (selected)
                  Positioned(
                    top: -10,
                    child: Container(
                      width: 24,
                      height: 3,
                      decoration: BoxDecoration(
                        color: _gold,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              item.label,
              style: GoogleFonts.poppins(
                fontSize: 10,
                fontWeight:
                    selected ? FontWeight.w700 : FontWeight.w400,
                color: selected ? _green : const Color(0xFF999999),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
