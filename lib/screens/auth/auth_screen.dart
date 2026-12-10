import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/cart_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/orders_provider.dart';
import '../../providers/profile_provider.dart';
import '../../widgets/gz_logo.dart';

/// Which face of the authentication flow is visible.
enum AuthMode { welcome, signIn, signUp }

/// First launch gate and the form behind "Sign In" / "Sign Up".
///
/// The screen never navigates by itself after a successful submit: the
/// router listens to [ProfileProvider] and redirects to the home screen (or
/// to `nextLocation`, e.g. `/checkout`) as soon as the status changes.
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    this.initialMode = AuthMode.welcome,
    this.nextLocation,
  });

  final AuthMode initialMode;
  final String? nextLocation;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();

  late AuthMode _mode = widget.initialMode;
  bool _busy = false;
  bool _obscurePassword = true;
  bool _acceptedTerms = true;

  bool get _isSignUp => _mode == AuthMode.signUp;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _switchMode(AuthMode mode) {
    setState(() {
      _mode = mode;
      _acceptedTerms = true;
    });
  }

  Future<void> _continueAsGuest() async {
    await context.read<ProfileProvider>().continueAsGuest();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (!_acceptedTerms) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Please accept the terms to continue')),
        );
      return;
    }

    setState(() => _busy = true);
    final ProfileProvider profile = context.read<ProfileProvider>();
    final String name = _name.text.trim();
    final String email = _email.text.trim();

    try {
      if (_isSignUp) {
        // A new account starts clean. When sign-up is part of an active
        // checkout, keep the items the guest already chose.
        context.read<FavoritesProvider>().clear();
        context.read<OrdersProvider>().clear();
        if (widget.nextLocation != Routes.checkout) {
          context.read<CartProvider>().clear();
        }
        await profile.signUp(email: email, name: name);
      } else {
        await profile.signIn(email: email, name: '');
      }
      _finishAuth();
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('Could not sign in: $error')));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  /// Called after a successful submit. On the launch gate the router
  /// redirect already takes over; a form opened from inside the app either
  /// returns to its caller or continues to the requested page.
  void _finishAuth() {
    if (!mounted) {
      return;
    }
    final String? next = widget.nextLocation;
    if (next != null && next.startsWith('/') && !next.startsWith('//')) {
      context.go(next);
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.home);
    }
  }

  void _closeForm() {
    // Opened by the launch gate: go back to the three-option welcome view.
    if (widget.initialMode == AuthMode.welcome) {
      setState(() => _mode = AuthMode.welcome);
      return;
    }
    // Opened from the app (guest trying to buy): simply dismiss the form.
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      // Inside the launch gate, Android back returns to the three options
      // instead of closing the app; on the pushed `/sign-in` route it pops.
      canPop: _mode == AuthMode.welcome,
      onPopInvokedWithResult: (bool didPop, void result) {
        if (!didPop && _mode != AuthMode.welcome) {
          setState(() => _mode = AuthMode.welcome);
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: _mode == AuthMode.welcome
                ? _WelcomeView(
                    key: const ValueKey<String>('welcome'),
                    onSignIn: () => _switchMode(AuthMode.signIn),
                    onSignUp: () => _switchMode(AuthMode.signUp),
                    onGuest: _continueAsGuest,
                  )
                : _buildForm(context),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String title = _isSignUp ? 'Create your account' : 'Welcome back';
    final String subtitle = _isSignUp
        ? 'One account for orders, wishlist and faster checkout.'
        : 'Sign in to finish your purchase and keep your data in sync.';

    return Form(
      key: _formKey,
      child: ListView(
        key: ValueKey<String>(_mode.name),
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
        children: <Widget>[
          Row(
            children: <Widget>[
              IconButton(
                onPressed: _closeForm,
                icon: const Icon(Icons.arrow_back_rounded),
                tooltip: 'Back',
              ),
              const Spacer(),
              const GzLogo(fontSize: 28),
            ],
          ),
          const SizedBox(height: 28),
          Text(title, style: AppTextStyles.h1(context)),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: AppTextStyles.body.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 26),
          if (_isSignUp) ...<Widget>[
            TextFormField(
              controller: _name,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              autofillHints: const <String>[AutofillHints.name],
              decoration: const InputDecoration(
                labelText: 'Full name',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (String? value) {
                if ((value ?? '').trim().length < 2) {
                  return 'Enter your name';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
          ],
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const <String>[AutofillHints.email],
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.alternate_email_rounded),
            ),
            validator: (String? value) {
              final String email = (value ?? '').trim();
              if (email.isEmpty) {
                return 'Enter your email';
              }
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                return 'Enter a valid email address';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _password,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            autofillHints: <String>[
              _isSignUp ? AutofillHints.newPassword : AutofillHints.password,
            ],
            onFieldSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            validator: (String? value) {
              if ((value ?? '').length < 6) {
                return 'Use at least 6 characters';
              }
              return null;
            },
          ),
          const SizedBox(height: 10),
          CheckboxListTile(
            value: _acceptedTerms,
            onChanged: (bool? value) =>
                setState(() => _acceptedTerms = value ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            activeColor: AppColors.primary,
            title: Text(
              'I agree to the user agreement and privacy policy',
              style: AppTextStyles.caption.copyWith(fontSize: 12),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _busy ? null : _submit,
            style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  )
                : Text(_isSignUp ? 'Create account' : 'Sign in'),
          ),
          const SizedBox(height: 16),
          Center(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  _isSignUp ? 'Already have an account?' : 'New to GZ?',
                  style: AppTextStyles.caption,
                ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => _switchMode(
                          _isSignUp ? AuthMode.signIn : AuthMode.signUp,
                        ),
                  child: Text(_isSignUp ? 'Sign in' : 'Create account'),
                ),
              ],
            ),
          ),
          if (!_isSignUp) ...<Widget>[
            const SizedBox(height: 4),
            Center(
              child: TextButton(
                onPressed: _busy ? null : _continueAsGuest,
                child: const Text('Continue as guest'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WelcomeView extends StatelessWidget {
  const _WelcomeView({
    super.key,
    required this.onSignIn,
    required this.onSignUp,
    required this.onGuest,
  });

  final VoidCallback onSignIn;
  final VoidCallback onSignUp;
  final VoidCallback onGuest;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 44),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Row(
                  children: <Widget>[
                    GzLogo(fontSize: 42),
                    Spacer(),
                    _BrandTag(),
                  ],
                ),
                const SizedBox(height: 26),
                Container(
                  height: 220,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset(
                    'assets/images/hero_deco.png',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Tools for\ndigital artists',
                  style: AppTextStyles.display.copyWith(
                    fontSize: 38,
                    height: 1.05,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Tablets, stylus pens, nibs and accessories — browse the '
                  'whole catalog as a guest, sign in only when you are ready '
                  'to buy.',
                  style: AppTextStyles.body.copyWith(
                    fontSize: 14,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: onSignIn,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 52),
                    backgroundColor: AppColors.primary,
                  ),
                  child: const Text('Sign In'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: onSignUp,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 52),
                  ),
                  child: const Text('Sign Up'),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: onGuest,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    foregroundColor: theme.colorScheme.onSurfaceVariant,
                  ),
                  child: const Text('Continue as Guest'),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    'Guest mode lets you browse and save favourites.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption.copyWith(fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BrandTag extends StatelessWidget {
  const _BrandTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'GZ STORE',
        style: AppTextStyles.caption.copyWith(
          color: AppColors.primaryDark,
          fontWeight: FontWeight.w800,
          fontSize: 10,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}
