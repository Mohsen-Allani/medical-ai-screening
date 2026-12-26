import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:line_icons/line_icons.dart';

/// Shows a screen above the bottom navigation bar.
class NavWrapper extends StatelessWidget {
  const NavWrapper({super.key, required this.location, required this.child});

  static const _routes = ['/home-patient', '/history', '/trash', '/doctor-account'];

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    // Screens that are not in the bar belong to Account or Home.
    final index = location.startsWith('/change-') ? 3 : _routes.indexOf(location);
    return Scaffold(
      body: child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            child: GNav(
              rippleColor: primaryColor.withValues(alpha: 0.2),
              hoverColor: Colors.grey[200]!,
              haptic: true,
              tabBorderRadius: 15,
              curve: Curves.easeInOut,
              duration: const Duration(milliseconds: 400),
              gap: 8,
              color: Colors.grey[600],
              activeColor: primaryColor,
              iconSize: 26,
              tabBackgroundColor: primaryColor.withValues(alpha: 0.1),
              padding: const EdgeInsets.all(10),
              textStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: primaryColor),
              selectedIndex: index < 0 ? 0 : index,
              onTabChange: (index) => context.go(_routes[index]),
              tabs: const [
                GButton(icon: LineIcons.home, text: 'Home'),
                GButton(icon: LineIcons.history, text: 'History'),
                GButton(icon: LineIcons.trash, text: 'Trash'),
                GButton(icon: LineIcons.user, text: 'Account'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
