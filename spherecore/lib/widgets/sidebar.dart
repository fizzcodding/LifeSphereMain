import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/auth_services.dart';
import '../themes/app_theme.dart';
import '../utils/toast.dart';
import 'sphere_ui.dart';

class AppLogoTitle extends StatelessWidget {
  const AppLogoTitle({super.key});

  @override
  Widget build(BuildContext context) {
    return Image.asset('assets/images/logo_main.png', height: 28);
  }
}

class AppBottomNav extends StatelessWidget {
  final String currentRoute;

  const AppBottomNav({super.key, required this.currentRoute});

  static const _routes = [
    '/dashboard',
    '/vital32',
    '/control',
    '/reminders',
    '/members',
    '/profile',
  ];

  static const _icons = [
    Icons.home_rounded,
    Icons.bar_chart_rounded,
    Icons.sports_esports_rounded,
    Icons.medication_rounded,
    Icons.people_outline_rounded,
    Icons.person_outline_rounded,
  ];

  static const _labels = [
    'Home',
    'Statistic',
    'Rover',
    'Meds',
    'Family',
    'Profile',
  ];

  @override
  Widget build(BuildContext context) {
    final idx = _routes.indexOf(currentRoute).clamp(0, _routes.length - 1);
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        14,
        0,
        14,
        bottomPad > 0 ? bottomPad + 6 : 14,
      ),
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: AppTheme.pine,
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < _routes.length; i++)
              _PillNavItem(
                icon: _icons[i],
                label: _labels[i],
                selected: i == idx,
                onTap: () {
                  final route = _routes[i];
                  if (route != currentRoute) {
                    HapticFeedback.selectionClick();
                    Navigator.pushReplacementNamed(
                      context,
                      route,
                      arguments: i > idx ? 1 : -1,
                    );
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _PillNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PillNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SphereTapScale(
      onTap: onTap,
      pressedScale: 0.92,
      haptic: false,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: selected ? 14 : 11,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 19,
              color: AppTheme.pine,
            ),
            if (selected) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.pine,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class AppLogoutButton extends StatelessWidget {
  final bool onHero;

  const AppLogoutButton({super.key, this.onHero = false});

  @override
  Widget build(BuildContext context) {
    return SphereRoundIconButton(
      tooltip: 'Sign Out',
      icon: Icons.logout_rounded,
      onTap: () async {
        await AuthService.logout();
        if (!context.mounted) return;
        Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
        showSuccessToast('Signed out.');
      },
    );
  }
}

class AppUserAvatar extends StatelessWidget {
  final bool onHero;

  const AppUserAvatar({super.key, this.onHero = false});

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email;
    return SphereRoundIconButton(
      tooltip: email ?? 'Profile',
      icon: Icons.person_outline_rounded,
      onTap: () => Navigator.pushReplacementNamed(context, '/profile'),
    );
  }
}

class AppleCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  const AppleCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SphereFrostedCard(
      padding: padding,
      onTap: onTap,
      child: child,
    );
  }
}

class PremiumPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const PremiumPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return SphereFrostedCard(padding: padding, child: child);
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? trailing;

  const SectionHeader(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 16, 2, 10),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15.5,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
          const Spacer(),
          if (trailing != null)
            Text(
              trailing!,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: Colors.white.withValues(alpha: 0.72),
              ),
            ),
        ],
      ),
    );
  }
}
