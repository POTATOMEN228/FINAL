import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/offline_feedback.dart';
import '../../models/delivery_address.dart';
import '../../providers/addresses_provider.dart';
import '../../providers/profile_provider.dart';
import '../../services/connectivity_service.dart';
import '../../services/geocoding_service.dart';
import '../../widgets/gz_app_bar.dart';
import '../../widgets/offline_views.dart';
import '../../widgets/state_views.dart';

/// Screen 1: pan the map, let the center pin pick the exact spot, then save
/// the auto-filled address. Saved addresses can be switched and edited here.
class DeliveryAddressScreen extends StatefulWidget {
  const DeliveryAddressScreen({super.key, this.returnTo = Routes.profile});

  /// Screen the manual form returns to after a successful save.
  final String returnTo;

  @override
  State<DeliveryAddressScreen> createState() => _DeliveryAddressScreenState();
}

class _DeliveryAddressScreenState extends State<DeliveryAddressScreen> {
  static const LatLng _defaultCenter = LatLng(43.238949, 76.889709);

  final MapController _map = MapController();
  final GeocodingService _geocoder = GeocodingService();

  final TextEditingController _addressLine = TextEditingController();
  final TextEditingController _postal = TextEditingController();
  final TextEditingController _apartment = TextEditingController();

  Timer? _debounce;
  int _requestId = 0;
  bool _mapReady = false;
  bool _loaded = false;
  bool _loadingAddress = false;
  bool _addressLineEdited = false;
  bool _hasCoordinates = true;

  String? _editingId;
  String? _geoError;
  String _country = '';
  String _region = '';
  String _city = '';
  String _street = '';
  String _house = '';

  double _lat = _defaultCenter.latitude;
  double _lng = _defaultCenter.longitude;

  @override
  void dispose() {
    _debounce?.cancel();
    _addressLine.dispose();
    _postal.dispose();
    _apartment.dispose();
    _map.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ProfileProvider profile = context.watch<ProfileProvider>();
    final ConnectivityService connectivity = context.watch<ConnectivityService>();
    final bool offline = connectivity.isOffline;

    if (!profile.isSignedIn) {
      return Scaffold(
        appBar: const GzAppBar(showCart: false, title: 'Delivery Address'),
        body: EmptyView(
          icon: Icons.location_on_outlined,
          title: 'Sign in to save an address',
          message:
              'Your delivery addresses are stored with your account and '
              'ready at checkout.',
          actionLabel: 'Sign in',
          onAction: () =>
              context.push(Routes.signInWith(next: Routes.deliveryAddress)),
        ),
      );
    }

    final String accountKey = profile.profile.accountId;
    final AddressesProvider provider = context.watch<AddressesProvider>();
    final List<DeliveryAddress> saved = provider.forAccount(accountKey);

    if (!_loaded) {
      _loaded = true;
      final DeliveryAddress? selected = provider.selectedFor(accountKey);
      if (selected != null) {
        _applyAddress(selected, moveMap: false);
      }
    }

    final ThemeData theme = Theme.of(context);
    final double mapHeight = (MediaQuery.sizeOf(context).height * 0.44).clamp(
      260.0,
      420.0,
    );

    return Scaffold(
      appBar: const GzAppBar(showCart: false, title: 'Delivery Address'),
      body: Column(
        children: <Widget>[
          SizedBox(
            height: mapHeight,
            child: offline
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Center(
                      child: SingleChildScrollView(
                        child: OfflinePlaceholderCard(
                          message:
                              'No internet connection. Map preview unavailable — enter the address manually below.',
                          retryLabel: 'Reload',
                          onRetry: () => recheckConnectivity(context),
                        ),
                      ),
                    ),
                  )
                : _MapPanel(
                    map: _map,
                    initialCenter: LatLng(_lat, _lng),
                    initialZoom: _editingId == null && _addressLine.text.isEmpty
                        ? 13
                        : 17,
                    loading: _loadingAddress,
                    onReady: _onMapReady,
                    onPositionChanged: _onPositionChanged,
                    onZoomIn: () => _zoomBy(1),
                    onZoomOut: () => _zoomBy(-1),
                  ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              children: <Widget>[
                if (saved.isNotEmpty) ...<Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'Saved addresses',
                          style: AppTextStyles.h2(context),
                        ),
                      ),
                      if (_editingId != null)
                        IconButton(
                          tooltip: 'Delete this address',
                          onPressed: () => _deleteCurrent(saved),
                          icon: const Icon(Icons.delete_outline_rounded),
                          color: AppColors.accentRed,
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Tap a saved address to load and edit it.',
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        for (final DeliveryAddress address in saved)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(address.title),
                              selected: address.id == _editingId,
                              onSelected: (_) => _loadSaved(address),
                            ),
                          ),
                        ActionChip(
                          avatar: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('New address'),
                          onPressed: _startNew,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                TextField(
                  controller: _addressLine,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) {
                    if (!_addressLineEdited) {
                      setState(() => _addressLineEdited = true);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Address',
                    hintText: 'City, street, building number',
                    prefixIcon: const Icon(
                      Icons.location_on_outlined,
                      size: 20,
                    ),
                    helperText: _city.isEmpty
                        ? 'Auto-filled from the map pin'
                        : '$_city${_country.isEmpty ? '' : ', $_country'} · '
                              'auto-filled from the pin',
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _postal,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Postal Code / Zip',
                          hintText: '050011',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _apartment,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'Apartment / Office',
                          hintText: '12',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _loadingAddress
                      ? 'Looking up the address at the pin…'
                      : _geoError ??
                            'Pin ${_lat.toStringAsFixed(5)}, '
                                '${_lng.toStringAsFixed(5)}',
                  style: AppTextStyles.caption.copyWith(
                    color: _geoError == null
                        ? theme.colorScheme.onSurfaceVariant
                        : AppColors.accentRed,
                  ),
                ),
                if (_geoError != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => _reverseGeocode(_lat, _lng),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Retry lookup'),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 30),
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _openManual,
                    icon: const Icon(
                      Icons.edit_location_alt_outlined,
                      size: 19,
                    ),
                    label: const Text('Enter address manually'),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 34),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _save,
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                  child: const Text('Save'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _onMapReady() {
    _mapReady = true;
    if (_addressLine.text.trim().isEmpty) {
      _reverseGeocode(_lat, _lng);
    }
  }

  void _onPositionChanged(MapCamera camera, bool hasGesture) {
    _lat = camera.center.latitude;
    _lng = camera.center.longitude;
    if (!hasGesture) {
      return;
    }
    _hasCoordinates = true;
    _debounce?.cancel();
    if (!_loadingAddress) {
      setState(() {
        _loadingAddress = true;
        _geoError = null;
      });
    }
    _debounce = Timer(
      const Duration(milliseconds: 900),
      () => _reverseGeocode(_lat, _lng),
    );
  }

  Future<void> _reverseGeocode(double lat, double lng) async {
    final int request = ++_requestId;
    if (context.read<ConnectivityService>().isOffline) {
      if (mounted) {
        setState(() {
          _loadingAddress = false;
          _geoError =
              'No internet connection. Try again when you are online or enter the address manually.';
        });
      }
      return;
    }
    if (mounted) {
      setState(() {
        _loadingAddress = true;
        _geoError = null;
      });
    }
    final DeliveryAddress? result = await _geocoder.reverse(lat: lat, lng: lng);
    if (!mounted || request != _requestId) {
      return;
    }
    final bool offline = context.read<ConnectivityService>().isOffline;
    setState(() {
      _loadingAddress = false;
      if (result == null) {
        _geoError = offline
            ? 'No internet connection. Try again when you are online or enter the address manually.'
            : 'Could not find this address. Move the pin or enter it manually.';
        return;
      }
      _hasCoordinates = true;
      _country = result.country;
      _region = result.region;
      _city = result.city;
      _street = result.street;
      _house = result.house;
      _addressLineEdited = false;
      _addressLine.text = result.streetLine;
      if (result.postalCode.isNotEmpty) {
        _postal.text = result.postalCode;
      }
      _geoError = null;
    });
  }

  void _zoomBy(double delta) {
    if (!_mapReady) {
      return;
    }
    final MapCamera camera = _map.camera;
    _map.move(camera.center, (camera.zoom + delta).clamp(3, 19).toDouble());
  }

  void _applyAddress(DeliveryAddress address, {bool moveMap = true}) {
    _editingId = address.id;
    _country = address.country;
    _region = address.region;
    _city = address.city;
    _street = address.street;
    _house = address.house;
    _addressLine.text = address.streetLine;
    _addressLineEdited = false;
    _postal.text = address.postalCode;
    _apartment.text = address.apartment;
    _geoError = null;
    _loadingAddress = false;
    if (address.hasCoordinates) {
      _hasCoordinates = true;
      _lat = address.lat!;
      _lng = address.lng!;
      if (moveMap &&
          _mapReady &&
          !context.read<ConnectivityService>().isOffline) {
        _map.move(LatLng(_lat, _lng), 17);
      }
    } else {
      _hasCoordinates = false;
    }
  }

  void _loadSaved(DeliveryAddress address) {
    setState(() => _applyAddress(address));
    final ProfileProvider profile = context.read<ProfileProvider>();
    context.read<AddressesProvider>().select(
      profile.profile.accountId,
      address.id,
    );
    unawaited(
      profile.updateProfile(profile.profile.copyWith(address: address.summary)),
    );
  }

  void _startNew() {
    _debounce?.cancel();
    setState(() {
      _editingId = null;
      _country = '';
      _region = '';
      _city = '';
      _street = '';
      _house = '';
      _addressLine.clear();
      _addressLineEdited = false;
      _postal.clear();
      _apartment.clear();
      _geoError = null;
      _loadingAddress = true;
      _hasCoordinates = true;
    });
    _reverseGeocode(_lat, _lng);
  }

  Future<void> _deleteCurrent(List<DeliveryAddress> saved) async {
    final String? id = _editingId;
    if (id == null) {
      return;
    }
    DeliveryAddress? address;
    for (final DeliveryAddress item in saved) {
      if (item.id == id) {
        address = item;
        break;
      }
    }
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Delete address?'),
        content: Text(
          '${address?.summary ?? 'This address'} will be removed from your '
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
    final String accountKey = context.read<ProfileProvider>().profile.accountId;
    final ProfileProvider profile = context.read<ProfileProvider>();
    final AddressesProvider provider = context.read<AddressesProvider>();
    provider.remove(accountKey, id);
    final DeliveryAddress? next = provider.selectedFor(accountKey);
    await profile.updateProfile(
      profile.profile.copyWith(address: next?.summary ?? ''),
    );
    if (!mounted) {
      return;
    }
    setState(() {
      if (next == null) {
        _editingId = null;
        _country = '';
        _region = '';
        _city = '';
        _street = '';
        _house = '';
        _addressLine.clear();
        _postal.clear();
        _apartment.clear();
        _loadingAddress = true;
      } else {
        _applyAddress(next);
      }
    });
    if (next == null) {
      _reverseGeocode(_lat, _lng);
    }
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Address deleted')));
  }

  DeliveryAddress _draft() {
    final String line = _addressLine.text.trim();
    final String street = _addressLineEdited || _street.isEmpty
        ? line
        : _street;
    final String house = _addressLineEdited ? '' : _house;
    return DeliveryAddress(
      id: _editingId ?? '',
      country: _country,
      region: _region,
      city: _city,
      street: street,
      house: house,
      postalCode: _postal.text.trim(),
      apartment: _apartment.text.trim(),
      lat: _hasCoordinates ? _lat : null,
      lng: _hasCoordinates ? _lng : null,
    );
  }

  Future<void> _openManual() async {
    final bool? saved = await context.push<bool>(
      Routes.manualAddress,
      extra: _draft(),
    );
    if (saved != true || !mounted) {
      return;
    }
    // The form already saved the address; leave the picker as well.
    context.go(widget.returnTo);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final String line = _addressLine.text.trim();
    if (line.isEmpty || _country.isEmpty || _city.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'The pin did not return a complete address. Move the map or '
              'use "Enter address manually".',
            ),
          ),
        );
      return;
    }

    final ProfileProvider profile = context.read<ProfileProvider>();
    final DeliveryAddress address = _draft().copyWith(
      id: _editingId ?? 'addr_${DateTime.now().microsecondsSinceEpoch}',
    );
    context.read<AddressesProvider>().save(profile.profile.accountId, address);
    await profile.updateProfile(
      profile.profile.copyWith(address: address.summary),
    );
    if (!mounted) {
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.profile);
    }
  }
}

class _MapPanel extends StatelessWidget {
  const _MapPanel({
    required this.map,
    required this.initialCenter,
    required this.initialZoom,
    required this.loading,
    required this.onReady,
    required this.onPositionChanged,
    required this.onZoomIn,
    required this.onZoomOut,
  });

  final MapController map;
  final LatLng initialCenter;
  final double initialZoom;
  final bool loading;
  final VoidCallback onReady;
  final void Function(MapCamera camera, bool hasGesture) onPositionChanged;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Stack(
      children: <Widget>[
        FlutterMap(
          mapController: map,
          options: MapOptions(
            initialCenter: initialCenter,
            initialZoom: initialZoom,
            minZoom: 3,
            maxZoom: 19,
            onMapReady: onReady,
            onPositionChanged: onPositionChanged,
          ),
          children: <Widget>[
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.gz.store',
              maxNativeZoom: 19,
            ),
          ],
        ),
        // The pin tip marks the map centre.
        IgnorePointer(
          child: Align(
            alignment: Alignment.center,
            child: Transform.translate(
              offset: const Offset(0, -23),
              child: Icon(
                Icons.location_on_rounded,
                size: 46,
                color: AppColors.primary,
                shadows: const <Shadow>[
                  Shadow(color: Colors.black38, blurRadius: 8),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          right: 12,
          bottom: 16,
          child: Column(
            children: <Widget>[
              _ZoomButton(icon: Icons.add_rounded, onTap: onZoomIn),
              const SizedBox(height: 8),
              _ZoomButton(icon: Icons.remove_rounded, onTap: onZoomOut),
            ],
          ),
        ),
        Positioned(
          left: 10,
          bottom: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withValues(alpha: 0.82),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '© OpenStreetMap contributors',
              style: AppTextStyles.caption.copyWith(fontSize: 9),
            ),
          ),
        ),
        if (loading)
          Positioned(
            left: 10,
            top: 10,
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: theme.colorScheme.outline),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Finding address…',
                    style: AppTextStyles.caption.copyWith(fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ZoomButton extends StatelessWidget {
  const _ZoomButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      elevation: 2,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(width: 38, height: 38, child: Icon(icon, size: 22)),
      ),
    );
  }
}
