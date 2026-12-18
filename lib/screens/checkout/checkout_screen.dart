import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/auth_guard.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/offline_feedback.dart';
import '../../models/cart_item.dart';
import '../../models/delivery_address.dart';
import '../../models/order.dart';
import '../../models/payment_card.dart';
import '../../providers/addresses_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/orders_provider.dart';
import '../../providers/payment_methods_provider.dart';
import '../../providers/profile_provider.dart';
import '../../services/connectivity_service.dart';
import '../../widgets/gz_app_bar.dart';
import '../../widgets/offline_views.dart';
import '../../widgets/product_image.dart';
import '../../widgets/state_views.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  bool _agreed = false;
  String? _selectedCardId;

  @override
  Widget build(BuildContext context) {
    final CartProvider cart = context.watch<CartProvider>();
    final ProfileProvider profile = context.watch<ProfileProvider>();
    final ConnectivityService connectivity = context.watch<ConnectivityService>();
    final List<CartItem> items = cart.selectedItems;
    final DeliveryAddress? selectedAddress = context
        .watch<AddressesProvider>()
        .selectedFor(profile.profile.accountId);
    final String addressText =
        selectedAddress?.summary ?? profile.profile.address;
    final List<PaymentCard> cards = context
        .watch<PaymentMethodsProvider>()
        .cardsFor(profile.profile.accountId);
    final String? selectedCardId =
        cards.any((PaymentCard card) => card.id == _selectedCardId)
        ? _selectedCardId
        : (cards.isEmpty ? null : cards.first.id);

    return Scaffold(
      appBar: const GzAppBar(showCart: false),
      body: items.isEmpty
          ? EmptyView(
              icon: Icons.receipt_long_outlined,
              title: 'No items to check out',
              message: 'Select at least one item in your cart.',
              actionLabel: 'Add to cart',
              onAction: () => context.go(Routes.cart),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: <Widget>[
                Text(
                  'Checkout',
                  style: AppTextStyles.body.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                if (connectivity.isOffline) ...<Widget>[
                  const SizedBox(height: 14),
                  OfflineNotice(
                    message:
                        'You are offline. Connect to the internet to place your order.',
                    onRetry: () => recheckConnectivity(context),
                  ),
                ],
                const SizedBox(height: 18),
                _RecipientCard(
                  profile: profile,
                  address: addressText,
                  onChangeAddress: () => _pickAddress(context, profile),
                ),
                const SizedBox(height: 18),
                _DeliveryCard(items: items, address: addressText),
                const SizedBox(height: 18),
                _PaymentSection(
                  cards: cards,
                  selectedId: selectedCardId,
                  onSelect: (String id) => setState(() => _selectedCardId = id),
                  onManage: () => context.push(Routes.myInfo),
                ),
                const SizedBox(height: 18),
                _TotalCard(
                  items: items,
                  total: cart.selectedTotal,
                  agreed: _agreed,
                  onAgreed: (bool value) => setState(() => _agreed = value),
                ),
                const SizedBox(height: 22),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _BigButton(
                        label: 'Cancel',
                        color: AppColors.accentRed,
                        onTap: () => context.pop(),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 2,
                      child: _BigButton(
                        label: 'Place order',
                        color: AppColors.accentGreen,
                        onTap: () => _placeOrder(
                          context,
                          items,
                          cart,
                          profile,
                          addressText,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Future<void> _placeOrder(
    BuildContext context,
    List<CartItem> items,
    CartProvider cart,
    ProfileProvider profile,
    String address,
  ) async {
    if (!await requireOnline(
      context,
      message:
          'No internet connection. Connect to the internet to place your order.',
    )) {
      return;
    }
    if (!context.mounted) {
      return;
    }
    if (!profile.isSignedIn) {
      await ensureSignedIn(context, next: Routes.checkout);
      return;
    }
    if (!_agreed) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Please accept the data processing terms'),
          ),
        );
      return;
    }
    if (address.trim().isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text(
              'Add a delivery address in Profile to place this order',
            ),
            action: SnackBarAction(
              label: 'Add address',
              onPressed: () =>
                  context.push(Routes.deliveryAddressFor(Routes.checkout)),
            ),
          ),
        );
      return;
    }

    final List<PaymentCard> saved = context
        .read<PaymentMethodsProvider>()
        .cardsFor(profile.profile.accountId);
    PaymentCard? card;
    for (final PaymentCard candidate in saved) {
      if (candidate.id == _selectedCardId) {
        card = candidate;
        break;
      }
    }
    card ??= saved.isEmpty ? null : saved.first;
    if (card == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text(
              'Add a payment card in My Info to place this order',
            ),
            action: SnackBarAction(
              label: 'Add card',
              onPressed: () => context.push(Routes.myInfo),
            ),
          ),
        );
      return;
    }

    final String orderNumber =
        '${4100000 + DateTime.now().millisecondsSinceEpoch % 899999}';
    final Order order = Order(
      id: orderNumber,
      items: List<CartItem>.from(items),
      total: cart.selectedTotal,
      createdAt: DateTime.now(),
      recipient: profile.profile.name,
      address: address,
      paymentMethod: card.shortLabel,
    );

    context.read<OrdersProvider>().add(order);
    cart.removeSelected();
    if (!context.mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) => _SuccessDialog(order: order),
    );
    if (!context.mounted) {
      return;
    }
    context.go(Routes.home);
  }

  Future<void> _pickAddress(
    BuildContext context,
    ProfileProvider profile,
  ) async {
    final AddressesProvider provider = context.read<AddressesProvider>();
    final List<DeliveryAddress> saved = provider.forAccount(
      profile.profile.accountId,
    );
    if (saved.isEmpty) {
      await context.push(Routes.deliveryAddressFor(Routes.checkout));
      return;
    }
    final DeliveryAddress? current = provider.selectedFor(
      profile.profile.accountId,
    );
    final String? choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext sheetContext) {
        final ThemeData theme = Theme.of(sheetContext);
        return SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  'Delivery address',
                  style: AppTextStyles.h2(sheetContext),
                ),
              ),
              for (final DeliveryAddress address in saved)
                ListTile(
                  leading: Icon(
                    current?.id == address.id
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: current?.id == address.id
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  title: Text(
                    address.title,
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    address.summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => Navigator.of(sheetContext).pop(address.id),
                ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.edit_location_alt_outlined),
                title: const Text('Add or edit addresses'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(sheetContext).pop('__manage__'),
              ),
            ],
          ),
        );
      },
    );
    if (!mounted || choice == null) {
      return;
    }
    if (choice == '__manage__') {
      await this.context.push(Routes.deliveryAddressFor(Routes.checkout));
      return;
    }
    provider.select(profile.profile.accountId, choice);
    final DeliveryAddress? picked = provider.selectedFor(
      profile.profile.accountId,
    );
    if (picked != null) {
      await profile.updateProfile(
        profile.profile.copyWith(address: picked.summary),
      );
    }
  }
}

class _RecipientCard extends StatelessWidget {
  const _RecipientCard({
    required this.profile,
    required this.address,
    required this.onChangeAddress,
  });

  final ProfileProvider profile;
  final String address;
  final VoidCallback onChangeAddress;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String name = profile.profile.name.isEmpty
        ? 'Customer'
        : profile.profile.name;
    final String phone = profile.profile.phone;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('Recipient', style: AppTextStyles.h2(context)),
              const Spacer(),
              TextButton(
                onPressed: () => _showInfo(context, 'Recipient'),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 24),
                ),
                child: Text(
                  'Change recipient',
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 11,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
          Text(
            phone.isEmpty ? name : '$name, $phone',
            style: AppTextStyles.body.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  address.isEmpty ? 'No delivery address yet' : address,
                  style: AppTextStyles.body.copyWith(
                    fontSize: 13,
                    color: address.isEmpty
                        ? AppColors.accentRed
                        : theme.colorScheme.onSurface,
                  ),
                ),
              ),
              TextButton(
                onPressed: onChangeAddress,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 24),
                ),
                child: Text(
                  address.isEmpty ? 'Add address' : 'Change address',
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 11,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showInfo(BuildContext context, String title) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$title can be changed in your profile'),
          action: SnackBarAction(
            label: 'Profile',
            onPressed: () => context.push(Routes.profile),
          ),
        ),
      );
  }
}

class _DeliveryCard extends StatefulWidget {
  const _DeliveryCard({required this.items, required this.address});

  final List<CartItem> items;
  final String address;

  @override
  State<_DeliveryCard> createState() => _DeliveryCardState();
}

class _DeliveryCardState extends State<_DeliveryCard> {
  String _delivery = 'Courier';

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final CartItem first = widget.items.first;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Delivery', style: AppTextStyles.h2(context)),
          const SizedBox(height: 8),
          Text(
            'Delivery type',
            style: AppTextStyles.body.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: _DeliveryOption(
                  label: 'Courier — 0 ₸',
                  icon: Icons.local_shipping_outlined,
                  selected: _delivery == 'Courier',
                  onTap: () => setState(() => _delivery = 'Courier'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DeliveryOption(
                  label: 'Pickup — 0 ₸',
                  icon: Icons.storefront_outlined,
                  selected: _delivery == 'Pickup',
                  onTap: () => setState(() => _delivery = 'Pickup'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              CircleAvatar(
                radius: 16,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                child: Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.address.isEmpty
                      ? 'Choose a delivery address'
                      : widget.address,
                  style: AppTextStyles.body.copyWith(
                    fontSize: 13,
                    color: widget.address.isEmpty
                        ? AppColors.accentRed
                        : theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 96,
                height: 84,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: ProductImage(
                  asset: 'assets/images/${first.product.image}.png',
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      formatTenge(first.product.price),
                      style: AppTextStyles.price.copyWith(fontSize: 22),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      first.product.subtitle.isEmpty
                          ? first.product.category.label
                          : first.product.subtitle,
                      style: AppTextStyles.body.copyWith(fontSize: 13),
                    ),
                    Text(
                      'Color: ${first.product.brand} • Delivery: KZ',
                      style: AppTextStyles.caption.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DeliveryOption extends StatelessWidget {
  const _DeliveryOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color foreground = selected
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.onSurface;
    final Color background = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.surfaceContainerHighest;
    final Color border = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.outline;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: 17, color: foreground),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaymentSection extends StatelessWidget {
  const _PaymentSection({
    required this.cards,
    required this.selectedId,
    required this.onSelect,
    required this.onManage,
  });

  final List<PaymentCard> cards;
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('Payment', style: AppTextStyles.h2(context)),
              const Spacer(),
              TextButton(
                onPressed: onManage,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 24),
                ),
                child: Text(
                  cards.isEmpty ? 'Add card' : 'Manage cards',
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 11,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
          if (cards.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 8),
              child: Text(
                'No saved cards yet. Add one in My Info to pay for this '
                'order.',
                style: AppTextStyles.body.copyWith(
                  fontSize: 13,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            ...cards.map(
              (PaymentCard card) => _PaymentOption(
                card: card,
                selected: card.id == selectedId,
                onTap: () => onSelect(card.id),
              ),
            ),
        ],
      ),
    );
  }
}

class _PaymentOption extends StatelessWidget {
  const _PaymentOption({
    required this.card,
    required this.selected,
    required this.onTap,
  });

  final PaymentCard card;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: <Widget>[
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outline,
                  width: 2,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Icon(
              Icons.credit_card_rounded,
              size: 20,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    card.shortLabel,
                    style: AppTextStyles.body.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${card.holder} · Expires ${card.expiry}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({
    required this.items,
    required this.total,
    required this.agreed,
    required this.onAgreed,
  });

  final List<CartItem> items;
  final double total;
  final bool agreed;
  final ValueChanged<bool> onAgreed;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Total', style: AppTextStyles.h2(context)),
              const Spacer(),
              Text(
                formatTenge(total),
                style: AppTextStyles.price.copyWith(fontSize: 24),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...items.map(
            (CartItem item) => Text(
              '${item.product.title} × ${item.quantity}',
              style: AppTextStyles.caption.copyWith(fontSize: 11),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'By placing an order, you accept the '
            'user agreement and consent to the processing of '
            'personal data under the privacy policy.',
            style: AppTextStyles.caption.copyWith(fontSize: 9.5, height: 1.35),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Material(
                color: AppColors.accentGreen,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  onTap: () => onAgreed(!agreed),
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    child: Text(
                      'I agree',
                      style: AppTextStyles.body.copyWith(
                        fontSize: 12,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: () => onAgreed(!agreed),
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: agreed
                      ? const Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: AppColors.primary,
                        )
                      : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BigButton extends StatelessWidget {
  const _BigButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          height: 46,
          child: Center(
            child: Text(
              label,
              style: AppTextStyles.button.copyWith(
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SuccessDialog extends StatelessWidget {
  const _SuccessDialog({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      backgroundColor: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
                visualDensity: VisualDensity.compact,
              ),
            ),
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppColors.accentGreen.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.inventory_2_rounded,
                size: 46,
                color: AppColors.accentGreen,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Order placed',
              textAlign: TextAlign.center,
              style: AppTextStyles.h1(context).copyWith(fontSize: 19),
            ),
            const SizedBox(height: 10),
            Text(
              'Your order has been placed. We will contact you shortly. '
              'Your order number is ${order.id}',
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(fontSize: 12.5, height: 1.45),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primarySoft,
                  foregroundColor: AppColors.textPrimary,
                  minimumSize: const Size(0, 46),
                ),
                child: const Text('Back to store'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
