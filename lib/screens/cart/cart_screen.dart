import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/auth_guard.dart';
import '../../core/utils/formatters.dart';
import '../../models/cart_item.dart';
import '../../providers/cart_provider.dart';
import '../../providers/profile_provider.dart';
import '../../widgets/gz_app_bar.dart';
import '../../widgets/product_image.dart';
import '../../widgets/state_views.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final CartProvider cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: const GzAppBar(showCart: false),
      body: cart.isEmpty
          ? EmptyView(
              icon: Icons.shopping_basket_outlined,
              title: 'Your cart is empty',
              message: 'Add a tablet or stylus to place an order.',
              actionLabel: 'Browse catalog',
              onAction: () => context.go(Routes.catalog),
            )
          : Column(
              children: <Widget>[
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                    children: <Widget>[
                      _CartHeader(cart: cart),
                      const SizedBox(height: 16),
                      _SelectionBox(cart: cart),
                      const SizedBox(height: 16),
                      ...cart.items.map(
                        (CartItem item) => Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _CartTile(item: item),
                        ),
                      ),
                    ],
                  ),
                ),
                _CheckoutBar(cart: cart),
              ],
            ),
    );
  }
}

class _CartHeader extends StatelessWidget {
  const _CartHeader({required this.cart});

  final CartProvider cart;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Text('Cart', style: AppTextStyles.h1(context)),
        const Spacer(),
        Material(
          color: AppColors.accentOrange,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(30),
            topRight: Radius.circular(8),
            bottomRight: Radius.circular(30),
            bottomLeft: Radius.circular(8),
          ),
          child: InkWell(
            onTap: () => cart.setAllSelected(!cart.allSelected),
            borderRadius: BorderRadius.circular(30),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
              child: Text(
                'select all',
                style: AppTextStyles.body.copyWith(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SelectionBox extends StatelessWidget {
  const _SelectionBox({required this.cart});

  final CartProvider cart;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Row(
        children: <Widget>[
          _SelectCircle(
            selected: cart.allSelected,
            size: 34,
            onTap: () => cart.setAllSelected(!cart.allSelected),
          ),
          const SizedBox(width: 14),
          Text(
            'Selected ',
            style: AppTextStyles.body.copyWith(
              fontSize: 20,
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            '${cart.selectedQuantity}',
            style: AppTextStyles.body.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            ' of ${cart.totalCount}',
            style: AppTextStyles.body.copyWith(
              fontSize: 20,
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CartTile extends StatelessWidget {
  const _CartTile({required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final CartProvider cart = context.read<CartProvider>();

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              _SelectCircle(
                selected: item.selected,
                onTap: () => cart.toggleSelected(item.product.id),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.product.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => cart.remove(item.product.id),
                icon: const Icon(Icons.close_rounded, size: 18),
                visualDensity: VisualDensity.compact,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 104,
                height: 78,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                padding: const EdgeInsets.all(4),
                child: ProductImage(
                  asset: 'assets/images/${item.product.image}.png',
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item.product.subtitle.isEmpty
                          ? item.product.category.label
                          : item.product.subtitle,
                      maxLines: 2,
                      style: AppTextStyles.body.copyWith(
                        fontSize: 13,
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formatTenge(item.product.price),
                      style: AppTextStyles.price.copyWith(fontSize: 19),
                    ),
                  ],
                ),
              ),
              _QuantityStepper(item: item),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _StepButton(
            icon: Icons.remove_rounded,
            onTap: () => context.read<CartProvider>().decrement(item.product.id),
          ),
          SizedBox(
            width: 26,
            child: Text(
              '${item.quantity}',
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          _StepButton(
            icon: Icons.add_rounded,
            onTap: () => context.read<CartProvider>().increment(item.product.id),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 16),
      ),
    );
  }
}

class _SelectCircle extends StatelessWidget {
  const _SelectCircle({
    required this.selected,
    required this.onTap,
    this.size = 28,
  });

  final bool selected;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Color outline = Theme.of(context).colorScheme.outline;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: selected ? AppColors.accentGreen : Colors.transparent,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? AppColors.accentGreen : outline,
            width: 1.5,
          ),
        ),
        child: selected
            ? Icon(
                Icons.check_rounded,
                size: size * 0.55,
                color: AppColors.textPrimary,
              )
            : null,
      ),
    );
  }
}

class _CheckoutBar extends StatelessWidget {
  const _CheckoutBar({required this.cart});

  final CartProvider cart;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool enabled = cart.selectedQuantity > 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: theme.colorScheme.outline)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(
                  'Total',
                  style: AppTextStyles.body.copyWith(
                    fontSize: 15,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                Text(
                  formatTenge(cart.selectedTotal),
                  style: AppTextStyles.price.copyWith(fontSize: 22),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: enabled
                    ? () async {
                        if (context.read<ProfileProvider>().isSignedIn) {
                          context.push(Routes.checkout);
                          return;
                        }
                        await ensureSignedIn(
                          context,
                          next: Routes.checkout,
                        );
                      }
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accentGreen,
                  foregroundColor: AppColors.textPrimary,
                  disabledBackgroundColor: theme.colorScheme.outline,
                  minimumSize: const Size(0, 50),
                ),
                child: const Text('Place order'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
