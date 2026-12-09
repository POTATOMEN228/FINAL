import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/config/api_config.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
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
      appBar: const GzAppBar(showCart: false, title: 'Настройки'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: <Widget>[
          const _SectionLabel('Внешний вид'),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: theme.isDark,
            activeTrackColor: AppColors.primary,
            title: Text('Тёмная тема', style: AppTextStyles.body),
            subtitle: Text(
              'Выбор сохраняется и восстанавливается до запуска приложения',
              style: AppTextStyles.caption,
            ),
            onChanged: theme.setDark,
          ),
          const Divider(height: 28),
          const _SectionLabel('Аккаунт'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              profile.isSignedIn
                  ? Icons.lock_outline_rounded
                  : Icons.lock_open_rounded,
              color: AppColors.primary,
            ),
            title: Text(
              profile.isSignedIn ? 'Вы вошли' : 'Войти в аккаунт',
              style: AppTextStyles.body,
            ),
            subtitle: Text(
              profile.isSignedIn
                  ? 'Токен сессии хранится в зашифрованном Keychain/KeyStore'
                  : 'Email и пароль хранятся только на устройстве',
              style: AppTextStyles.caption,
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _signIn(context, profile),
          ),
          if (profile.isSignedIn)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: TextButton(
                onPressed: profile.signOut,
                child: const Text('Выйти'),
              ),
            ),
          const Divider(height: 28),
          const _SectionLabel('Deep links'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.link_rounded, color: AppColors.primary),
            title: Text('Открыть gz://product/1', style: AppTextStyles.body),
            subtitle: Text(
              'Проверка перехода по ссылке из браузера или терминала',
              style: AppTextStyles.caption,
            ),
            onTap: () => context.push(Routes.product('1')),
          ),
          const Divider(height: 28),
          const _SectionLabel('Данные'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.refresh_rounded,
              color: AppColors.primary,
            ),
            title: Text('Обновить каталог', style: AppTextStyles.body),
            subtitle: Text(ApiConfig.baseUrl, style: AppTextStyles.caption),
            onTap: () => context.read<ProductsProvider>().retry(),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.primary,
            ),
            title: Text('Очистить корзину', style: AppTextStyles.body),
            onTap: () {
              context.read<CartProvider>().clear();
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(const SnackBar(content: Text('Корзина очищена')));
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.cleaning_services_outlined,
              color: AppColors.primary,
            ),
            title: Text('Сбросить кэш каталога', style: AppTextStyles.body),
            onTap: () {
              LocalStorage.remove(LocalStorage.catalogCacheKey);
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(content: Text('Кэш каталога сброшен')),
                );
            },
          ),
          const Divider(height: 28),
          Center(
            child: Column(
              children: <Widget>[
                Text('GZ Store', style: AppTextStyles.h2(context)),
                Text(
                  'Версия 1.0.0 • Flutter',
                  style: AppTextStyles.caption.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _signIn(
    BuildContext context,
    ProfileProvider profile,
  ) async {
    if (profile.isSignedIn) {
      return;
    }
    final TextEditingController email = TextEditingController();
    final TextEditingController name = TextEditingController();
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Вход'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: name,
              decoration: const InputDecoration(hintText: 'Имя'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(hintText: 'Email'),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Войти'),
          ),
        ],
      ),
    );
    if (result == true && email.text.trim().isNotEmpty) {
      await profile.signIn(
        email: email.text.trim(),
        name: name.text.trim().isEmpty ? 'Покупатель' : name.text.trim(),
      );
    }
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
