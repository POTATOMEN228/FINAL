import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/config/api_config.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/offline_feedback.dart';
import '../../providers/cart_provider.dart';
import '../../providers/products_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/local_storage.dart';
import '../../widgets/gz_app_bar.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeProvider theme = context.watch<ThemeProvider>();
    final ProfileProvider profile = context.watch<ProfileProvider>();

    return Scaffold(
      appBar: const GzAppBar(showCart: false, title: 'Settings'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: <Widget>[
          const _SectionLabel('Appearance'),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: theme.isDark,
            activeTrackColor: AppColors.primary,
            title: Text('Dark theme', style: AppTextStyles.body),
            subtitle: Text(
              'Your choice is saved and restored before the app starts',
              style: AppTextStyles.caption,
            ),
            onChanged: theme.setDark,
          ),
          const Divider(height: 28),
          const _SectionLabel('Account'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              profile.isSignedIn
                  ? Icons.lock_outline_rounded
                  : Icons.lock_open_rounded,
              color: AppColors.primary,
            ),
            title: Text(
              profile.isSignedIn
                  ? 'Signed in'
                  : 'Sign in to your account',
              style: AppTextStyles.body,
            ),
            subtitle: Text(
              profile.isSignedIn
                  ? 'Your session token is stored in encrypted Keychain/KeyStore'
                  : 'Browsing as a guest — sign in to check out',
              style: AppTextStyles.caption,
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: profile.isSignedIn
                ? null
                : () => context.push(
                    Routes.signInWith(next: Routes.settings),
                  ),
          ),
          if (profile.isSignedIn)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: TextButton(
                onPressed: profile.signOut,
                child: const Text('Sign out'),
              ),
            ),
          const Divider(height: 28),
          const _SectionLabel('Deep links'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.link_rounded, color: AppColors.primary),
            title: Text(
              'Open narxoz://store/product/1',
              style: AppTextStyles.body,
            ),
            subtitle: Text(
              'gz://product/1 and https://gz.store/product/1 work too',
              style: AppTextStyles.caption,
            ),
            onTap: () => context.push(Routes.product('1')),
          ),
          const Divider(height: 28),
          const _SectionLabel('Data'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.refresh_rounded,
              color: AppColors.primary,
            ),
            title: Text('Refresh catalog', style: AppTextStyles.body),
            subtitle: Text(ApiConfig.baseUrl, style: AppTextStyles.caption),
            onTap: () => retryOnlineContent(
              context,
              reload: context.read<ProductsProvider>().retry,
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.primary,
            ),
            title: Text('Clear cart', style: AppTextStyles.body),
            onTap: () {
              context.read<CartProvider>().clear();
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(const SnackBar(content: Text('Cart cleared')));
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.cleaning_services_outlined,
              color: AppColors.primary,
            ),
            title: Text('Reset catalog cache', style: AppTextStyles.body),
            onTap: () {
              LocalStorage.remove(LocalStorage.catalogCacheKey);
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(content: Text('Catalog cache cleared')),
                );
            },
          ),
          const Divider(height: 28),
          Center(
            child: Column(
              children: <Widget>[
                Text('GZ Store', style: AppTextStyles.h2(context)),
                Text(
                  'Version 1.0.0 • Flutter',
                  style: AppTextStyles.caption.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label.toUpperCase(),
        style: AppTextStyles.caption.copyWith(
          fontSize: 10,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
