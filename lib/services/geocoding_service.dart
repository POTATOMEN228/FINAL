import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/delivery_address.dart';

/// Reverse geocoding through OpenStreetMap's Nominatim service.
///
/// The map screen only asks for an address after the pin has rested for a
/// moment, which keeps the public service inside its one-request-per-second
/// usage policy. A failure is never fatal: the shopper can still type the
/// address by hand.
class GeocodingService {
  GeocodingService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 8),
              headers: const <String, dynamic>{
                'User-Agent': 'GZ-Store/1.0 (com.gz.store student demo)',
                'Accept': 'application/json',
              },
            ),
          );

  final Dio _dio;

  Future<DeliveryAddress?> reverse({
    required double lat,
    required double lng,
    String id = '',
  }) async {
    try {
      final Response<dynamic> response = await _dio.get<dynamic>(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: <String, dynamic>{
          'format': 'jsonv2',
          'lat': lat.toStringAsFixed(6),
          'lon': lng.toStringAsFixed(6),
          'addressdetails': 1,
          'zoom': 18,
          'accept-language': 'en',
        },
      );
      if (response.statusCode != 200 ||
          response.data is! Map<dynamic, dynamic>) {
        return null;
      }
      return fromNominatim(
        Map<String, dynamic>.from(response.data as Map<dynamic, dynamic>),
        id: id,
        lat: lat,
        lng: lng,
      );
    } on Object catch (error) {
      debugPrint('Reverse geocoding failed: $error');
      return null;
    }
  }

  /// Maps the structured `address` object of a Nominatim response.
  @visibleForTesting
  static DeliveryAddress? fromNominatim(
    Map<String, dynamic> json, {
    required String id,
    required double lat,
    required double lng,
  }) {
    final Object? rawAddress = json['address'];
    if (rawAddress is! Map<dynamic, dynamic>) {
      return null;
    }
    final Map<String, dynamic> address = Map<String, dynamic>.from(rawAddress);

    String pick(List<String> keys) {
      for (final String key in keys) {
        final String value = '${address[key] ?? ''}'.trim();
        if (value.isNotEmpty) {
          return value;
        }
      }
      return '';
    }

    return DeliveryAddress(
      id: id,
      country: pick(<String>['country']),
      region: pick(<String>[
        'state',
        'region',
        'state_district',
        'county',
        'province',
      ]),
      city: pick(<String>[
        'city',
        'town',
        'village',
        'municipality',
        'city_district',
        'suburb',
        'county',
      ]),
      street: pick(<String>[
        'road',
        'pedestrian',
        'residential',
        'footway',
        'path',
        'neighbourhood',
        'suburb',
        'hamlet',
      ]),
      house: pick(<String>['house_number', 'building']),
      postalCode: pick(<String>['postcode']),
      lat: lat,
      lng: lng,
    );
  }
}
