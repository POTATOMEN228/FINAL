import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/router/routes.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../providers/cart_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/theme_provider.dart';
import 'gz_logo.dart';

/// Side menu from the mockup: Cart / Notifications / Wishlist / Profile.
class GzDrawer extends StatelessWidget {
  const GzDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int cartCount = context.watch<CartProvider>().totalCount;
    final int favoritesCount = context.watch<FavoritesProvider>().count;

    return Drawer(
      width: MediaQuery.sizeOf(context).width * 0.82,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
              child: Row(
                children: <Widget>[
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 8),
                  const GzLogo(fontSize: 30),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _DrawerItem(
              icon: Icons.home_outlined,
              label: 'Main page',
              onTap: () => _go(context, Routes.home),
            ),
            _DrawerItem(
              icon: Icons.shopping_basket_outlined,
              label: 'Cart',
              badge: cartCount,
              onTap: () => _go(context, Routes.cart),
            ),
            _DrawerItem(
              icon: Icons.notifications_none_rounded,
              label: 'Notifications',
              onTap: () => _go(context, Routes.orders),
            ),
            _DrawerItem(
              icon: Icons.favorite_border_rounded,
              label: 'Wishlist',
              badge: favoritesCount,
              onTap: () => _go(context, Routes.favorites),
            ),
            _DrawerItem(
              icon: Icons.person_outline_rounded,
              label: 'Profile',
              onTap: () => _go(context, Routes.profile),
            ),
            const Spacer(),
            const Divider(height: 1),
            _DrawerItem(
              icon: Icons.grid_view_rounded,
              label: 'Catalog',
              onTap: () => _go(context, Routes.catalog),
            ),
            _DrawerItem(
              icon: Icons.settings_outlined,
              label: 'Settings',
              onTap: () => _go(context, Routes.settings),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Row(
                children: <Widget>[
                  const Icon(Icons.dark_mode_outlined, size: 22),
                  const SizedBox(width: 18),
                  Text('Dark theme', style: AppTextStyles.body),
                  const Spacer(),
                  Switch.adaptive(
                    value: context.watch<ThemeProvider>().isDark,
                    activeTrackColor: AppColors.primary,
                    onChanged: (bool value) =>
                        context.read<ThemeProvider>().setDark(value),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _go(BuildContext context, String location) {
    Navigator.of(context).pop();
    context.go(location);
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final Color primary = Theme.of(context).colorScheme.primary;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Row(
          children: <Widget>[
            Icon(icon, color: primary, size: 28),
            const SizedBox(width: 18),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.body.copyWith(
                  color: primary,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (badge > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.accentRed,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$badge',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
