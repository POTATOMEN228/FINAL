import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/payment_card.dart';
import '../../models/user_profile.dart';
import '../../providers/payment_methods_provider.dart';
import '../../providers/profile_provider.dart';
import '../../widgets/gz_app_bar.dart';
import '../../widgets/state_views.dart';

/// Profile → My Info: editable name and phone, a read-only email and the
/// account's saved payment cards.
class MyInfoScreen extends StatefulWidget {
  const MyInfoScreen({super.key});

  @override
  State<MyInfoScreen> createState() => _MyInfoScreenState();
}

class _MyInfoScreenState extends State<MyInfoScreen> {
  TextEditingController? _name;
  TextEditingController? _phone;
  String? _phoneError;

  @override
  void dispose() {
    _name?.dispose();
    _phone?.dispose();
    super.dispose();
  }

  /// The screen can also be opened as a guest and signed in on the spot, so
  /// the controllers are created once the profile is available.
  void _ensureControllers(UserProfile profile) {
    _name ??= TextEditingController(text: profile.name);
    _phone ??= TextEditingController(text: profile.phone);
  }

  @override
  Widget build(BuildContext context) {
    final ProfileProvider profile = context.watch<ProfileProvider>();

    if (!profile.isSignedIn) {
      return Scaffold(
        appBar: const GzAppBar(showCart: false, title: 'My Info'),
        body: EmptyView(
          icon: Icons.person_outline_rounded,
          title: 'Sign in to manage your info',
          message:
              'Your name, phone number and saved cards are stored with your '
              'account.',
          actionLabel: 'Sign in',
          onAction: () => context.push(Routes.signInWith(next: Routes.myInfo)),
        ),
      );
    }

    _ensureControllers(profile.profile);
    final ThemeData theme = Theme.of(context);
    final List<PaymentCard> cards = context
        .watch<PaymentMethodsProvider>()
        .cardsFor(profile.profile.accountId);

    return Scaffold(
      appBar: const GzAppBar(showCart: false, title: 'My Info'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
        children: <Widget>[
          Text('Personal details', style: AppTextStyles.h2(context)),
          const SizedBox(height: 4),
          Text(
            'This information is used on orders and delivery.',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Full name',
              prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
            ),
          ),
          const SizedBox(height: 14),
          _ReadOnlyEmail(email: profile.profile.email),
          const SizedBox(height: 14),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            onChanged: (_) {
              if (_phoneError != null) {
                setState(() => _phoneError = null);
              }
            },
            decoration: InputDecoration(
              labelText: 'Phone number',
              hintText: '+7 700 123 45 67',
              prefixIcon: const Icon(Icons.phone_outlined, size: 20),
              errorText: _phoneError,
              helperText: profile.profile.phone.isEmpty
                  ? 'Add a number so the courier can reach you'
                  : null,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            child: const Text('Save changes'),
          ),
          const SizedBox(height: 26),
          const Divider(height: 1),
          const SizedBox(height: 22),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Payment methods',
                  style: AppTextStyles.h2(context),
                ),
              ),
              if (cards.isNotEmpty)
                Text('${cards.length} saved', style: AppTextStyles.caption),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Cards are used at checkout. Only masked details are kept on this '
            'device.',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: 14),
          if (cards.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.colorScheme.outline),
              ),
              child: Column(
                children: <Widget>[
                  Icon(
                    Icons.credit_card_off_outlined,
                    size: 40,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No saved cards yet',
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Add a card once and pick it at checkout.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            )
          else
            ...cards.map(
              (PaymentCard card) =>
                  _CardTile(card: card, onDelete: () => _deleteCard(card)),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _addCard,
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text('Add card'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 46),
              foregroundColor: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final ProfileProvider profile = context.read<ProfileProvider>();
    final String name = _name?.text.trim() ?? '';
    final String phone = _phone?.text.trim() ?? '';

    if (name.isEmpty) {
      _showMessage('Enter your full name');
      return;
    }
    if (phone.isNotEmpty && PaymentCard.digitsOnly(phone).length < 6) {
      setState(() => _phoneError = 'Enter a valid phone number');
      return;
    }
    setState(() => _phoneError = null);
    FocusScope.of(context).unfocus();
    await profile.updateProfile(
      profile.profile.copyWith(name: name, phone: phone),
    );
    if (!mounted) {
      return;
    }
    _showMessage('Personal details saved');
  }

  Future<void> _addCard() async {
    final bool? added = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) => const _AddCardSheet(),
    );
    if (added == true && mounted) {
      _showMessage('Card added');
    }
  }

  Future<void> _deleteCard(PaymentCard card) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Delete card?'),
        content: Text(
          '${card.brand} ending in ${card.last4} will be removed from this '
          'account.',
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
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    context.read<PaymentMethodsProvider>().remove(card.id);
    _showMessage('Card deleted');
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }
}

/// Email cannot be edited, so it is shown as a locked field.
class _ReadOnlyEmail extends StatelessWidget {
  const _ReadOnlyEmail({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.alternate_email_rounded,
            size: 20,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Email',
                  style: AppTextStyles.caption.copyWith(fontSize: 11),
                ),
                const SizedBox(height: 2),
                Text(
                  email.isEmpty ? '—' : email,
                  style: AppTextStyles.body.copyWith(fontSize: 14),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Tooltip(
            message: 'Email cannot be changed',
            child: Icon(
              Icons.lock_outline_rounded,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _CardTile extends StatelessWidget {
  const _CardTile({required this.card, required this.onDelete});

  final PaymentCard card;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 42,
            height: 30,
            decoration: BoxDecoration(
              color: AppColors.primarySoft.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(
              Icons.credit_card_rounded,
              size: 20,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  card.maskedNumber,
                  style: AppTextStyles.body.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${card.holder} · Expires ${card.expiry}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Delete card',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded, size: 22),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet with the card form. The full number and CVV are kept in
/// memory only; the saved [PaymentCard] stores the last four digits.
class _AddCardSheet extends StatefulWidget {
  const _AddCardSheet();

  @override
  State<_AddCardSheet> createState() => _AddCardSheetState();
}

class _AddCardSheetState extends State<_AddCardSheet> {
  final TextEditingController _holder = TextEditingController();
  final TextEditingController _number = TextEditingController();
  final TextEditingController _expiry = TextEditingController();
  final TextEditingController _cvv = TextEditingController();

  String? _holderError;
  String? _numberError;
  String? _expiryError;
  String? _cvvError;

  @override
  void dispose() {
    _holder.dispose();
    _number.dispose();
    _expiry.dispose();
    _cvv.dispose();
    super.dispose();
  }

  void _submit() {
    final String holder = _holder.text.trim();
    final String digits = PaymentCard.digitsOnly(_number.text);
    final String expiry = _expiry.text.trim();
    final String cvv = _cvv.text.trim();

    setState(() {
      _holderError = holder.isEmpty ? 'Enter the name on the card' : null;
      _numberError = PaymentCard.isValidNumber(digits)
          ? null
          : 'Enter a valid card number';
      _expiryError = PaymentCard.isValidExpiry(expiry)
          ? null
          : 'Use MM/YY and check the date';
      _cvvError = PaymentCard.isValidCvv(cvv) ? null : '3 or 4 digits';
    });

    if (_holderError != null ||
        _numberError != null ||
        _expiryError != null ||
        _cvvError != null) {
      return;
    }

    final ProfileProvider profile = context.read<ProfileProvider>();
    context.read<PaymentMethodsProvider>().add(
      PaymentCard(
        id: 'card_${DateTime.now().microsecondsSinceEpoch}',
        holder: holder,
        last4: digits.substring(digits.length - 4),
        expiry: expiry,
        brand: PaymentCard.brandFor(digits),
        accountKey: profile.profile.accountId,
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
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
                'Add card',
                textAlign: TextAlign.center,
                style: AppTextStyles.h2(context),
              ),
              const SizedBox(height: 4),
              Text(
                'Only the masked number, holder and expiry are saved.',
                textAlign: TextAlign.center,
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _holder,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Cardholder name',
                  prefixIcon: const Icon(
                    Icons.person_outline_rounded,
                    size: 20,
                  ),
                  errorText: _holderError,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _number,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                  _CardNumberFormatter(),
                ],
                decoration: InputDecoration(
                  labelText: 'Card number',
                  hintText: '4242 4242 4242 4242',
                  prefixIcon: const Icon(Icons.credit_card_rounded, size: 20),
                  errorText: _numberError,
                  counterText: '',
                ),
                maxLength: 23,
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _expiry,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.digitsOnly,
                        _ExpiryFormatter(),
                      ],
                      decoration: InputDecoration(
                        labelText: 'Expiry',
                        hintText: 'MM/YY',
                        errorText: _expiryError,
                        counterText: '',
                      ),
                      maxLength: 5,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _cvv,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      obscureText: true,
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                      ],
                      decoration: InputDecoration(
                        labelText: 'CVV',
                        hintText: '123',
                        errorText: _cvvError,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _submit,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 50)),
                child: const Text('Save card'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Groups card digits in blocks of four as the shopper types.
class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < digits.length && i < 19; i++) {
      if (i > 0 && i % 4 == 0) {
        buffer.write(' ');
      }
      buffer.write(digits[i]);
    }
    final String text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Inserts the slash in `MM/YY` automatically.
class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < digits.length && i < 4; i++) {
      if (i == 2) {
        buffer.write('/');
      }
      buffer.write(digits[i]);
    }
    final String text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
