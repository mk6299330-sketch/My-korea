import 'package:flutter/material.dart';
import '../core/app_routes.dart';

class BottomNavBar extends StatelessWidget {
  final AppScreen currentScreen;
  final bool isMenuOpen;
  final ValueChanged<AppScreen> onSelectScreen;
  final VoidCallback onOpenMenu;

  const BottomNavBar({
    super.key,
    required this.currentScreen,
    required this.isMenuOpen,
    required this.onSelectScreen,
    required this.onOpenMenu,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        bottom: bottomInset + 18,
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(9999),
              border: Border.all(
                color: const Color(0xFFE2E8F0).withValues(alpha: 0.9),
                width: 1,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1A0F172A),
                  blurRadius: 20,
                  offset: Offset(0, 6),
                ),
                BoxShadow(
                  color: Color(0x0D0F172A),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _NavButton(
                  tooltip: 'Menu',
                  icon: Icons.menu_rounded,
                  isActive: isMenuOpen,
                  onTap: onOpenMenu,
                ),
                _NavButton(
                  tooltip: 'EPS Library',
                  icon: Icons.local_library_outlined,
                  isActive: !isMenuOpen && currentScreen == AppScreen.booksLibraryHome,
                  onTap: () => onSelectScreen(AppScreen.booksLibraryHome),
                ),
                _NavButton(
                  tooltip: 'Home',
                  icon: Icons.home_outlined,
                  isActive: !isMenuOpen && currentScreen == AppScreen.home,
                  onTap: () => onSelectScreen(AppScreen.home),
                ),
                _NavButton(
                  tooltip: 'My Words',
                  icon: Icons.bookmark_border_rounded,
                  isActive: !isMenuOpen && currentScreen == AppScreen.myWords,
                  onTap: () => onSelectScreen(AppScreen.myWords),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  const _NavButton({
    required this.tooltip,
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 48,
            child: Center(
              child: Icon(
                icon,
                size: 22,
                color: isActive ? const Color(0xFF0F172A) : const Color(0xFF334155),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
