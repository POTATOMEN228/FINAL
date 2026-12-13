import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/router/routes.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../providers/cart_provider.dart';
import 'gz_logo.dart';

/// App bar used on every screen: burger / back on the left, the GZ wordmark
/// in the middle, search and the cart badge on the right.
class GzAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GzAppBar({
    super.key,
    this.showCart = true,
    this.showSearch = true,
    this.title,
    this.onBack,
  });

  final bool showCart;
  final bool showSearch;
  final String? title;
  final VoidCallback? onBack;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    final ScaffoldState? scaffold = Scaffold.maybeOf(context);
    final bool hasDrawer = scaffold?.hasDrawer ?? false;
    // Check whether *this* page is the first one, not whether the navigator
    // currently has something on top. A page kept alive underneath another
    // route would otherwise see canPop == true and swap its menu for a back
    // arrow while it is off-screen.
    final bool isFirstRoute = ModalRoute.of(context)?.isFirst ?? true;
    final bool canPop = onBack != null || !isFirstRoute;
    // A route opened directly by a deep link has no stack to pop and may not
    // own a drawer (cart, favorites...). Show Back there instead of a menu
    // button that would do nothing when tapped.
    final bool showsMenu = hasDrawer && !canPop;
    final int cartCount = context.select<CartProvider, int>(
      (CartProvider cart) => cart.totalCount,
    );

    return AppBar(
      toolbarHeight: 56,
      centerTitle: true,
      leadingWidth: 56,
      leading: Padding(
        padding: const EdgeInsets.only(left: 8),
        child: IconButton(
          tooltip: showsMenu ? 'Menu' : 'Back',
          icon: Icon(
            showsMenu ? Icons.menu_rounded : Icons.arrow_back_ios_new_rounded,
            size: showsMenu ? 26 : 20,
          ),
          onPressed: () {
            if (onBack != null) {
              onBack!();
            } else if (canPop) {
              context.pop();
            } else if (hasDrawer) {
              scaffold?.openDrawer();
            } else {
              context.go(Routes.home);
            }
          },
        ),
      ),
      title: title == null
          ? const GzLogo(fontSize: 28)
          : Text(title!, style: AppTextStyles.h2(context)),
      actions: <Widget>[
        if (showSearch)
          IconButton(
            tooltip: 'Search',
            icon: const Icon(Icons.search_rounded, size: 26),
            onPressed: () => context.push(Routes.search),
          ),
        if (showCart)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _CartButton(count: cartCount),
          ),
      ],
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, thickness: 1),
      ),
    );
  }
}

class _CartButton extends StatelessWidget {
  const _CartButton({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        IconButton(
          tooltip: 'Cart',
          icon: const Icon(Icons.shopping_cart_outlined, size: 24),
          onPressed: () => context.push(Routes.cart),
        ),
        if (count > 0)
          Positioned(
            right: 4,
            top: 4,
            child: IgnorePointer(
              child: Container(
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: AppColors.accentRed,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.surface,
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    count > 99 ? '99+' : '$count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      height: 1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
