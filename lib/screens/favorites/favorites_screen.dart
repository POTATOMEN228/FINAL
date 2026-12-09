import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/router/routes.dart';
import '../../providers/favorites_provider.dart';
import '../../widgets/gz_app_bar.dart';
import '../../widgets/product_card.dart';
import '../../widgets/state_views.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final FavoritesProvider favorites = context.watch<FavoritesProvider>();

    return Scaffold(
      appBar: const GzAppBar(showCart: false),
      body: favorites.products.isEmpty
          ? EmptyView(
              icon: Icons.favorite_border_rounded,
              title: 'В желаемом пусто',
              message: 'Нажимайте на сердечко на карточке товара.',
              actionLabel: 'В каталог',
              onAction: () => context.go(Routes.catalog),
            )
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 0.62,
                  ),
              itemCount: favorites.products.length,
              itemBuilder: (BuildContext context, int index) =>
                  ProductGridCard(product: favorites.products[index]),
            ),
    );
  }
}
