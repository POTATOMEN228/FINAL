import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/offline_feedback.dart';
import '../../models/product.dart';
import '../../providers/products_provider.dart';
import '../../services/connectivity_service.dart';
import '../../services/local_storage.dart';
import '../../widgets/offline_views.dart';
import '../../widgets/product_card.dart';
import '../../widgets/state_views.dart';

/// Live search with a 350 ms debounce (bonus feature).
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductsProvider>().load();
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    context.read<ProductsProvider>().clearSearch();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ProductsProvider catalog = context.watch<ProductsProvider>();
    final ConnectivityService connectivity = context.watch<ConnectivityService>();
    final bool offline = connectivity.isOffline;
    final bool hasQuery = catalog.query.trim().isNotEmpty;
    final List<Product> results =
        hasQuery ? catalog.visibleProducts : const <Product>[];
    final List<String> recent = LocalStorage.recentSearches;
    void retry() {
      retryOnlineContent(context, reload: catalog.retry);
    }

    final Widget body;
    if (!hasQuery) {
      body = _RecentSearches(
        values: recent,
        onPick: (String value) {
          _controller.text = value;
          catalog.onSearchChanged(value);
          setState(() {});
        },
      );
    } else if (results.isEmpty) {
      if (offline && !catalog.hasData) {
        body = Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: OfflinePlaceholderCard(
              message: 'No internet connection. Unable to search the catalog.',
              onRetry: retry,
            ),
          ),
        );
      } else if (catalog.status == CatalogStatus.error && !catalog.hasData) {
        body = ErrorView(
          message: catalog.errorMessage ?? 'Check your connection.',
          onRetry: retry,
        );
      } else {
        body = const EmptyView(
          icon: Icons.search_off_rounded,
          title: 'Nothing found',
          message: 'Try another term — for example “Deco” or “stylus”.',
        );
      }
    } else {
      final Widget list = ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: results.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (BuildContext context, int index) =>
            ProductCard(product: results[index]),
      );
      body = offline || catalog.fromCache
          ? Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: OfflineNotice(
                    message: "You're offline. Searching saved catalog data.",
                    onRetry: retry,
                  ),
                ),
                Expanded(child: list),
              ],
            )
          : list;
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          focusNode: _focusNode,
          textInputAction: TextInputAction.search,
          onChanged: catalog.onSearchChanged,
          onSubmitted: (String value) {
            catalog.onSearchChanged(value);
            LocalStorage.addRecentSearch(value);
          },
          style: AppTextStyles.body,
          decoration: InputDecoration(
            hintText: 'Search the catalog',
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            suffixIcon: _controller.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () {
                      _controller.clear();
                      catalog.clearSearch();
                      setState(() {});
                    },
                  ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
      body: body,
    );
  }
}

class _RecentSearches extends StatelessWidget {
  const _RecentSearches({required this.values, required this.onPick});

  final List<String> values;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) {
      return const EmptyView(
        icon: Icons.search_rounded,
        title: 'Start typing a product name',
        message: 'For example: Deco, tablet, stylus, nibs.',
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: <Widget>[
        Text('Recent searches', style: AppTextStyles.h2(context)),
        const SizedBox(height: 12),
        ...values.map(
          (String value) => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.history_rounded,
              color: AppColors.textMuted,
            ),
            title: Text(value, style: AppTextStyles.body),
            trailing: const Icon(Icons.north_west_rounded, size: 16),
            onTap: () => onPick(value),
          ),
        ),
      ],
    );
  }
}
