import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/router/routes.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../core/utils/auth_guard.dart';
import '../core/utils/formatters.dart';
import '../core/utils/offline_feedback.dart';
import '../core/utils/picked_image_storage.dart';
import '../models/product.dart';
import '../models/review.dart';
import '../providers/profile_provider.dart';
import '../providers/reviews_provider.dart';
import '../services/connectivity_service.dart';
import 'offline_views.dart';

/// Opens the review composer for [product].
///
/// Guests are sent through the usual sign-in gate first. Returns `true` when
/// a review was submitted, so the caller can show a confirmation.
Future<bool> showReviewComposer(BuildContext context, Product product) async {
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
  /// Matches the most photos a marketplace review usually shows.
  static const int _maxPhotos = 5;

  final TextEditingController _text = TextEditingController();
  final List<String> _photos = <String>[];
  int _rating = 5;
  bool _showError = false;
  bool _pickingPhotos = false;
  bool _submitting = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pickPhotos() async {
    if (_pickingPhotos) {
      return;
    }
    final int remaining = _maxPhotos - _photos.length;
    if (remaining <= 0) {
      _showMessage('You can add up to $_maxPhotos photos.');
      return;
    }

    _pickingPhotos = true;
    try {
      if (!await requireOnline(
        context,
        message:
            'No internet connection. Connect to the internet to add photos.',
      )) {
        return;
      }
      if (!mounted) {
        return;
      }
      final List<XFile> picked = await ImagePicker().pickMultiImage(
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 88,
        limit: remaining,
      );
      if (!mounted || picked.isEmpty) {
        return;
      }
      setState(() {
        for (final XFile file in picked.take(remaining)) {
          if (!_photos.contains(file.path)) {
            _photos.add(file.path);
          }
        }
      });
      if (picked.length > remaining) {
        _showMessage('Only the first $remaining photo(s) were added.');
      }
    } on Object catch (error) {
      if (mounted) {
        _showMessage('Could not add photos: $error');
      }
    } finally {
      _pickingPhotos = false;
    }
  }

  void _removePhoto(int index) {
    setState(() => _photos.removeAt(index));
  }

  Future<void> _submit() async {
    if (_submitting) {
      return;
    }
    final String text = _text.text.trim();
    if (text.length < 4) {
      setState(() => _showError = true);
      return;
    }
    setState(() => _submitting = true);
    if (!await requireOnline(
      context,
      message:
          'No internet connection. Connect to the internet to publish your review.',
    )) {
      if (mounted) {
        setState(() => _submitting = false);
      }
      return;
    }
    if (!mounted) {
      return;
    }

    final List<String> photoPaths = <String>[];
    for (final String path in _photos) {
      photoPaths.add(await persistPickedImage(path, prefix: 'gz_review_'));
    }
    if (!mounted) {
      return;
    }

    final ProfileProvider profile = context.read<ProfileProvider>();
    final DateTime now = DateTime.now();
    context.read<ReviewsProvider>().add(
      Review(
        id: 'r_${now.microsecondsSinceEpoch}',
        author: profile.profile.name.isEmpty ? 'You' : profile.profile.name,
        rating: _rating,
        date: formatDate(now),
        text: text,
        productId: widget.product.id,
        productTitle: widget.product.title,
        productImage: widget.product.image,
        userKey: profile.profile.accountId,
        avatar: profile.profile.avatar,
        avatarPath: profile.profile.avatarPath,
        photoPaths: photoPaths,
      ),
    );
    Navigator.of(context).pop(true);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String author = context.watch<ProfileProvider>().profile.name;
    final bool offline = context.watch<ConnectivityService>().isOffline;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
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
              if (offline) ...<Widget>[
                const OfflineNotice(
                  message:
                      'You are offline. Connect to the internet to publish a review or add photos.',
                ),
                const SizedBox(height: 12),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List<Widget>.generate(5, (int index) {
                  final bool filled = index < _rating;
                  return IconButton(
                    tooltip: '${index + 1} star${index == 0 ? '' : 's'}',
                    onPressed: () => setState(() => _rating = index + 1),
                    icon: Icon(
                      filled ? Icons.star_rounded : Icons.star_outline_rounded,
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
              const SizedBox(height: 4),
              Row(
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: _photos.length >= _maxPhotos
                        ? null
                        : _pickPhotos,
                    icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                    label: Text(
                      _photos.isEmpty
                          ? 'Add photos'
                          : 'Add photos (${_photos.length}/$_maxPhotos)',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Up to $_maxPhotos photos of the product.',
                      style: AppTextStyles.caption.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              if (_photos.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                SizedBox(
                  height: 96,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _photos.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (BuildContext context, int index) =>
                        _PhotoPreview(
                          path: _photos[index],
                          onRemove: () => _removePhoto(index),
                        ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'Posted as ${author.isEmpty ? 'You' : author}',
                style: AppTextStyles.caption.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 50)),
                child: Text(_submitting ? 'Publishing…' : 'Publish review'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A picked photo with a remove badge, shown before the review is published.
class _PhotoPreview extends StatelessWidget {
  const _PhotoPreview({required this.path, required this.onRemove});

  final String path;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return SizedBox(
      width: 92,
      height: 92,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ColoredBox(
                color: theme.colorScheme.surfaceContainerHighest,
                child: Image.file(
                  File(path),
                  fit: BoxFit.cover,
                  errorBuilder:
                      (BuildContext context, Object error, StackTrace? stack) =>
                          Icon(
                            Icons.broken_image_outlined,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 3,
            right: 3,
            child: Material(
              color: theme.colorScheme.surface,
              shape: const CircleBorder(),
              elevation: 2,
              child: IconButton(
                tooltip: 'Remove photo',
                onPressed: onRemove,
                iconSize: 16,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 28,
                  height: 28,
                ),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
