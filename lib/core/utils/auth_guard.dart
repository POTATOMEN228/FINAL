import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/profile_provider.dart';
import '../router/routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

enum _AuthChoice { signIn, signUp }

/// Gate in front of every purchase action.
///
/// Guests may browse the whole marketplace, add items to the cart and use
/// the wishlist. Completing an order needs an account, so this shows the
/// sign in / sign up choice and returns `true` only when the shopper is
/// authenticated afterwards.
Future<bool> ensureSignedIn(BuildContext context, {String? next}) async {
  final ProfileProvider profile = context.read<ProfileProvider>();
  if (profile.isSignedIn) {
    return true;
  }

  final _AuthChoice? choice = await showModalBottomSheet<_AuthChoice>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext sheetContext) {
      final ThemeData theme = Theme.of(sheetContext);
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    color: AppColors.primary,
                    size: 30,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Sign in to continue',
                textAlign: TextAlign.center,
                style: AppTextStyles.h2(sheetContext),
              ),
              const SizedBox(height: 8),
              Text(
                'Browsing is free — an account is only needed to place and '
                'track an order.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  fontSize: 13,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 22),
              FilledButton(
                onPressed: () =>
                    Navigator.of(sheetContext).pop(_AuthChoice.signIn),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 50)),
                child: const Text('Sign In'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () =>
                    Navigator.of(sheetContext).pop(_AuthChoice.signUp),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 50),
                ),
                child: const Text('Create Account'),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text('Keep browsing'),
              ),
            ],
          ),
        ),
      );
    },
  );

  if (choice == null || !context.mounted) {
    return false;
  }

  await context.push(
    Routes.signInWith(
      mode: choice == _AuthChoice.signUp ? 'signUp' : 'signIn',
      next: next,
    ),
  );

  if (!context.mounted) {
    return false;
  }
  return context.read<ProfileProvider>().isSignedIn;
}
