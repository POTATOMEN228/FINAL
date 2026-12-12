import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/cart_item.dart';
import '../../models/product.dart';
import '../../providers/orders_provider.dart';
import '../../providers/products_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/reviews_provider.dart';
import '../../widgets/gz_app_bar.dart';
import '../../widgets/gz_drawer.dart';
import '../../widgets/product_card.dart';
import '../../widgets/section_title.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ProfileProvider profile = context.watch<ProfileProvider>();
    final OrdersProvider orders = context.watch<OrdersProvider>();
    final ProductsProvider catalog = context.watch<ProductsProvider>();
    final int myReviews = profile.isSignedIn
        ? context.watch<ReviewsProvider>().countByUser(
            profile.profile.accountId,
          )
        : 0;

    final List<Product> history = orders.orders
        .expand((dynamic order) => order.items as List<CartItem>)
        .map((CartItem item) => item.product)
        .toList(growable: false);

    final List<Product> recommended = history.isEmpty
        ? catalog.featured.take(4).toList(growable: false)
        : history.take(6).toList(growable: false);

    return Scaffold(
      appBar: const GzAppBar(),
      drawer: const GzDrawer(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 0, 28),
        children: <Widget>[
          _AvatarHeader(profile: profile),
          const SizedBox(height: 22),
          _MenuRow(
            icon: Icons.inventory_2_outlined,
            label: 'Orders',
            onTap: () => context.push(Routes.orders),
          ),
          _MenuRow(
            icon: Icons.shopping_basket_outlined,
            label: 'Cart',
            onTap: () => context.push(Routes.cart),
          ),
          _MenuRow(
            icon: Icons.favorite_border_rounded,
            label: 'Wishlist',
            onTap: () => context.push(Routes.favorites),
          ),
          _MenuRow(
            icon: Icons.chat_bubble_outline_rounded,
            label: 'Reviews',
            subtitle: myReviews == 0
                ? null
                : '$myReviews ${myReviews == 1 ? 'review' : 'reviews'} written',
            onTap: () => context.push(Routes.reviews),
          ),
          _MenuRow(
            icon: Icons.person_outline_rounded,
            label: 'My Info',
            subtitle: profile.profile.phone.isEmpty
                ? 'Name, phone and payment cards'
                : profile.profile.phone,
            onTap: () => context.push(Routes.myInfo),
          ),
          _MenuRow(
            icon: Icons.location_on_outlined,
            label: 'Delivery address',
            subtitle: profile.profile.address,
            onTap: () => _editAddress(context, profile),
          ),
          if (!profile.isSignedIn)
            _MenuRow(
              icon: Icons.login_rounded,
              label: 'Sign in or create account',
              subtitle: 'Unlock checkout and order history',
              onTap: () =>
                  context.push(Routes.signInWith(next: Routes.profile)),
            ),
          _SignOutRow(profile: profile),
          const SizedBox(height: 8),
          const Divider(height: 1),
          const SizedBox(height: 18),
          Center(
            child: Text(
              'Purchase history',
              style: AppTextStyles.h2(context).copyWith(fontSize: 18),
            ),
          ),
          const SizedBox(height: 14),
          if (history.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
              child: Column(
                children: <Widget>[
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 92,
                    color: Theme.of(context).colorScheme.onSurfaceVariant
                        .withValues(alpha: 0.55),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Nothing here yet.',
                    style: AppTextStyles.body.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            )
          else
            SizedBox(
              height: 224,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(right: 20),
                itemCount: history.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (BuildContext context, int index) =>
                    ProductGridCard(product: history[index], width: 150),
              ),
            ),
          const SizedBox(height: 24),
          SectionTitle(
            title: 'Recommended',
            actionLabel: 'History',
            onAction: () => context.push(Routes.orders),
            padding: const EdgeInsets.only(right: 20, bottom: 10),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Text(
              'Based on your purchases',
              style: AppTextStyles.caption,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 224,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 20),
              itemCount: recommended.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (BuildContext context, int index) =>
                  ProductGridCard(product: recommended[index], width: 150),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editAddress(
    BuildContext context,
    ProfileProvider profile,
  ) async {
    final TextEditingController controller = TextEditingController(
      text: profile.profile.address,
    );
    final String? value = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Delivery address'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'City, street, building'),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (value != null && value.trim().isNotEmpty) {
      await profile.updateProfile(
        profile.profile.copyWith(address: value.trim()),
      );
    }
  }
}

class _AvatarHeader extends StatelessWidget {
  const _AvatarHeader({required this.profile});

  /// Guards against a second tap while the system picker is still open, which
  /// would throw `PlatformException(already_active, ...)`.
  static bool _pickingAvatar = false;

  final ProfileProvider profile;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Stack(
          children: <Widget>[
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Theme.of(context).colorScheme.surface,
              ),
              clipBehavior: Clip.antiAlias,
              child: _avatarImage(),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Tooltip(
                message: 'Change profile photo',
                child: GestureDetector(
                  onTap: () => _pickAvatar(context, profile),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                    child: const Icon(
                      Icons.edit_outlined,
                      size: 17,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          profile.isSignedIn
              ? (profile.profile.name.isEmpty
                    ? 'Customer'
                    : profile.profile.name)
              : 'Guest',
          style: AppTextStyles.h1(context).copyWith(fontSize: 24),
        ),
        if (!profile.isSignedIn)
          Text(
            'Browsing as a guest · sign in to buy',
            style: AppTextStyles.caption.copyWith(fontSize: 13),
          )
        else if (profile.profile.phone.isNotEmpty)
          Text(
            profile.profile.phone,
            style: AppTextStyles.caption.copyWith(fontSize: 13),
          ),
      ],
    );
  }

  Widget _avatarImage() {
    final String path = profile.profile.avatarPath;
    if (path.isNotEmpty && File(path).existsSync()) {
      return Image.file(
        File(path),
        fit: BoxFit.cover,
        errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
            _assetAvatar(),
      );
    }
    return _assetAvatar();
  }

  Widget _assetAvatar() => Image.asset(
    'assets/images/${profile.profile.avatar}.png',
    fit: BoxFit.cover,
  );

  Future<void> _pickAvatar(
    BuildContext context,
    ProfileProvider profile,
  ) async {
    if (!profile.isSignedIn) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Sign in to change your profile photo')),
        );
      return;
    }
    if (_pickingAvatar) {
      return;
    }
    _pickingAvatar = true;

    try {
      final XFile? picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 88,
      );
      if (picked == null || !context.mounted) {
        return;
      }

      // The chosen photo is copied into app storage so it survives cache
      // clean-ups. If that directory is unavailable (for example a build whose
      // path_provider plugin did not register), fall back to the picker's own
      // app-private file instead of failing the whole update.
      String path = picked.path;
      final Directory? directory = await _documentsDirectory();
      if (directory != null) {
        try {
          final String extension = _imageExtension(picked.name);
          final File saved = await File(picked.path).copy(
            '${directory.path}${Platform.pathSeparator}'
            'gz_avatar_${DateTime.now().millisecondsSinceEpoch}$extension',
          );
          path = saved.path;
        } on Object catch (error) {
          debugPrint('Avatar copy failed, using picker file: $error');
        }
      }

      final String previous = profile.profile.avatarPath;
      await profile.updateProfile(profile.profile.copyWith(avatarPath: path));
      if (directory != null &&
          previous.isNotEmpty &&
          previous != path &&
          previous.startsWith(directory.path)) {
        try {
          await File(previous).delete();
        } on Object catch (_) {
          // A stale avatar file is harmless if it cannot be removed.
        }
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Profile photo updated')),
          );
      }
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text('Could not update photo: $error')),
          );
      }
    } finally {
      _pickingAvatar = false;
    }
  }

  Future<Directory?> _documentsDirectory() async {
    try {
      return await getApplicationDocumentsDirectory();
    } on Object catch (error) {
      debugPrint('Documents directory unavailable: $error');
      return null;
    }
  }

  String _imageExtension(String name) {
    final int dot = name.lastIndexOf('.');
    final String extension = dot >= 0 ? name.substring(dot).toLowerCase() : '';
    return RegExp(r'^\.(png|jpe?g|webp)$').hasMatch(extension)
        ? extension
        : '.jpg';
  }
}

class _SignOutRow extends StatelessWidget {
  const _SignOutRow({required this.profile});

  final ProfileProvider profile;

  Future<void> _confirm(BuildContext context) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'You will return to the welcome screen. Your cart and wishlist '
          'stay saved on this device.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accentRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await profile.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _confirm(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: <Widget>[
            const Icon(
              Icons.logout_rounded,
              color: AppColors.accentRed,
              size: 26,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                'Sign Out',
                style: AppTextStyles.body.copyWith(
                  fontSize: 16,
                  color: AppColors.accentRed,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 16),
          ],
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: <Widget>[
            Icon(icon, color: AppColors.primary, size: 26),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(label, style: AppTextStyles.body.copyWith(fontSize: 16)),
                  if (subtitle != null && subtitle!.isNotEmpty)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(fontSize: 11),
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 20),
            const SizedBox(width: 16),
          ],
        ),
      ),
    );
  }
}
