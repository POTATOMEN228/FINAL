import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/router/routes.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../core/utils/auth_guard.dart';
import '../core/utils/formatters.dart';
import '../models/product.dart';
import '../models/review.dart';
import '../providers/profile_provider.dart';
import '../providers/reviews_provider.dart';

/// Opens the review composer for [product].
///
/// Guests are sent through the usual sign-in gate first. Returns `true` when
/// a review was submitted, so the caller can show a confirmation.
Future<bool> showReviewComposer(
  BuildContext context,
  Product product,
) async {
  final ProfileProvider profile = context.read<ProfileProvider>();
  if (!profile.isSignedIn) {
    await ensureSignedIn(context, next: Routes.product(product.id));
    if (!context.mounted || !context.read<ProfileProvider>().isSignedIn) {
      return false;
    }
  }

  final bool? saved = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext sheetContext) => _ReviewComposer(product: product),
  );
  return saved ?? false;
}

class _ReviewComposer extends StatefulWidget {
  const _ReviewComposer({required this.product});

  final Product product;

  @override
  State<_ReviewComposer> createState() => _ReviewComposerState();
}

class _ReviewComposerState extends State<_ReviewComposer> {
  final TextEditingController _text = TextEditingController();
  int _rating = 5;
  bool _showError = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final String text = _text.text.trim();
    if (text.length < 4) {
      setState(() => _showError = true);
      return;
    }

    final ProfileProvider profile = context.read<ProfileProvider>();
    final DateTime now = DateTime.now();
    context.read<ReviewsProvider>().add(
      Review(
        id: 'r_${now.microsecondsSinceEpoch}',
        author: profile.profile.name.isEmpty
            ? 'You'
            : profile.profile.name,
        rating: _rating,
        date: formatDate(now),
        text: text,
        productId: widget.product.id,
        productTitle: widget.product.title,
        productImage: widget.product.image,
        userKey: profile.profile.accountId,
        avatar: profile.profile.avatar,
        avatarPath: profile.profile.avatarPath,
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String author = context.watch<ProfileProvider>().profile.name;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Write a review',
                textAlign: TextAlign.center,
                style: AppTextStyles.h2(context),
              ),
              const SizedBox(height: 4),
              Text(
                widget.product.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List<Widget>.generate(5, (int index) {
                  final bool filled = index < _rating;
                  return IconButton(
                    tooltip: '${index + 1} star${index == 0 ? '' : 's'}',
                    onPressed: () => setState(() => _rating = index + 1),
                    icon: Icon(
                      filled
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: AppColors.accentOrange,
                      size: 34,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _text,
                maxLines: 4,
                maxLength: 400,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) {
                  if (_showError) {
                    setState(() => _showError = false);
                  }
                },
                decoration: InputDecoration(
                  hintText: 'Share what you liked or disliked…',
                  errorText: _showError
                      ? 'Write at least a few words about the product.'
                      : null,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Posted as ${author.isEmpty ? 'You' : author}',
                style: AppTextStyles.caption.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 50),
                ),
                child: const Text('Publish review'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
