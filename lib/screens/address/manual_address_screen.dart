import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/delivery_address.dart';
import '../../providers/addresses_provider.dart';
import '../../providers/profile_provider.dart';
import '../../widgets/gz_app_bar.dart';

/// Screen 2: structured address form for shoppers who prefer typing over the
/// map. Fields arrive pre-filled from the current map pin when there is one.
class ManualAddressScreen extends StatefulWidget {
  const ManualAddressScreen({super.key, required this.initial});

  /// Current draft from the map screen. Its id is empty for a new address.
  final DeliveryAddress initial;

  @override
  State<ManualAddressScreen> createState() => _ManualAddressScreenState();
}

class _ManualAddressScreenState extends State<ManualAddressScreen> {
  final TextEditingController _country = TextEditingController();
  final TextEditingController _region = TextEditingController();
  final TextEditingController _city = TextEditingController();
  final TextEditingController _street = TextEditingController();
  final TextEditingController _house = TextEditingController();
  final TextEditingController _postal = TextEditingController();
  final TextEditingController _apartment = TextEditingController();

  String? _countryError;
  String? _cityError;
  String? _streetError;

  @override
  void initState() {
    super.initState();
    final DeliveryAddress initial = widget.initial;
    _country.text = initial.country;
    _region.text = initial.region;
    _city.text = initial.city;
    _street.text = initial.street;
    _house.text = initial.house;
    _postal.text = initial.postalCode;
    _apartment.text = initial.apartment;
  }

  @override
  void dispose() {
    _country.dispose();
    _region.dispose();
    _city.dispose();
    _street.dispose();
    _house.dispose();
    _postal.dispose();
    _apartment.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final String country = _country.text.trim();
    final String city = _city.text.trim();
    final String street = _street.text.trim();

    setState(() {
      _countryError = country.isEmpty ? 'Country is required' : null;
      _cityError = city.isEmpty ? 'City is required' : null;
      _streetError = street.isEmpty ? 'Street is required' : null;
    });
    if (_countryError != null || _cityError != null || _streetError != null) {
      return;
    }

    final ProfileProvider profile = context.read<ProfileProvider>();
    final addresses = context.read<AddressesProvider>();
    final DeliveryAddress address = DeliveryAddress(
      id: widget.initial.id.isEmpty
          ? 'addr_${DateTime.now().microsecondsSinceEpoch}'
          : widget.initial.id,
      country: country,
      region: _region.text.trim(),
      city: city,
      street: street,
      house: _house.text.trim(),
      postalCode: _postal.text.trim(),
      apartment: _apartment.text.trim(),
      lat: widget.initial.lat,
      lng: widget.initial.lng,
    );
    addresses.save(profile.profile.accountId, address);
    await profile.updateProfile(
      profile.profile.copyWith(address: address.summary),
    );
    if (!mounted) {
      return;
    }
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: const GzAppBar(showCart: false, title: 'Enter address manually'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: AppColors.primarySoft.withValues(alpha: 0.32),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.22),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(
                  Icons.info_outline_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Check the spelling and building number — the courier '
                    'uses this exactly as written.',
                    style: AppTextStyles.caption.copyWith(
                      color: theme.colorScheme.onSurface,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('Delivery details', style: AppTextStyles.h2(context)),
          const SizedBox(height: 4),
          Text(
            'All fields except apartment are used to find your door.',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: 16),
          _AddressField(
            controller: _country,
            label: 'Country',
            hint: 'Kazakhstan',
            icon: Icons.public_rounded,
            textCapitalization: TextCapitalization.words,
            errorText: _countryError,
            onChanged: () => setState(() => _countryError = null),
          ),
          const SizedBox(height: 14),
          _AddressField(
            controller: _region,
            label: 'Region / State / Province',
            hint: 'Almaty Region',
            icon: Icons.map_outlined,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 14),
          _AddressField(
            controller: _city,
            label: 'City',
            hint: 'Almaty',
            icon: Icons.location_city_rounded,
            textCapitalization: TextCapitalization.words,
            errorText: _cityError,
            onChanged: () => setState(() => _cityError = null),
          ),
          const SizedBox(height: 14),
          _AddressField(
            controller: _street,
            label: 'Street',
            hint: 'Chehov koshesi',
            icon: Icons.signpost_outlined,
            textCapitalization: TextCapitalization.words,
            errorText: _streetError,
            onChanged: () => setState(() => _streetError = null),
          ),
          const SizedBox(height: 14),
          _AddressField(
            controller: _house,
            label: 'House / Building',
            hint: '20A',
            icon: Icons.home_outlined,
          ),
          const SizedBox(height: 14),
          _AddressField(
            controller: _postal,
            label: 'Postal Code / Index',
            hint: '050011',
            icon: Icons.markunread_mailbox_outlined,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 14),
          _AddressField(
            controller: _apartment,
            label: 'Apartment / Flat',
            hint: '12',
            icon: Icons.meeting_room_outlined,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _AddressField extends StatelessWidget {
  const _AddressField({
    required this.controller,
    required this.label,
    required this.icon,
    this.hint,
    this.errorText,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData icon;
  final String? errorText;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      textInputAction: TextInputAction.next,
      onChanged: onChanged == null ? null : (_) => onChanged!(),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 20),
        errorText: errorText,
      ),
    );
  }
}
