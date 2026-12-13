import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../models/cart_item.dart';
import '../../models/order.dart';
import '../../providers/orders_provider.dart';
import '../../widgets/gz_app_bar.dart';
import '../../widgets/product_image.dart';
import '../../widgets/state_views.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final OrdersProvider orders = context.watch<OrdersProvider>();

    return Scaffold(
      appBar: const GzAppBar(showCart: false, title: 'Orders'),
      body: orders.orders.isEmpty
          ? EmptyView(
              icon: Icons.receipt_long_outlined,
              title: 'No orders yet',
              message: 'Place your first order — it will appear here and stay '
                  'even after the app restarts.',
              actionLabel: 'Browse catalog',
              onAction: () => context.go(Routes.catalog),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              itemCount: orders.orders.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (BuildContext context, int index) =>
                  _OrderCard(order: orders.orders[index]),
            ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                'Order #${order.id}',
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.accentGreen.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  order.status.label,
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 10,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            formatDate(order.createdAt),
            style: AppTextStyles.caption.copyWith(fontSize: 11),
          ),
          const SizedBox(height: 12),
          ...order.items.take(2).map(
            (CartItem item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: <Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: ProductImage(
                        asset: 'assets/images/${item.product.image}.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${item.product.title} × ${item.quantity}',
                      style: AppTextStyles.body.copyWith(fontSize: 13),
                    ),
                  ),
                  Text(
                    formatTenge(item.lineTotal),
                    style: AppTextStyles.body.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 18),
          Row(
            children: <Widget>[
              Text(
                'Total',
                style: AppTextStyles.caption.copyWith(fontSize: 12),
              ),
              const Spacer(),
              Text(
                formatTenge(order.total),
                style: AppTextStyles.price.copyWith(fontSize: 18),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
