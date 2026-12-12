/// A delivery address saved by a shopper.
///
/// The map picker fills the structured fields from reverse geocoding, while
/// the manual screen lets the shopper type them. Coordinates are optional so
/// an address entered by hand still works.
class DeliveryAddress {
  const DeliveryAddress({
    required this.id,
    this.country = '',
    this.region = '',
    this.city = '',
    this.street = '',
    this.house = '',
    this.postalCode = '',
    this.apartment = '',
    this.lat,
    this.lng,
  });

  final String id;
  final String country;
  final String region;
  final String city;
  final String street;
  final String house;
  final String postalCode;
  final String apartment;

  /// Pin position. Null for an address typed by hand without a map pin.
  final double? lat;
  final double? lng;

  bool get hasCoordinates => lat != null && lng != null;

  /// Street and building number on one line, e.g. `Chehov koshesi 20A`.
  String get streetLine => <String>[
    street.trim(),
    house.trim(),
  ].where((String part) => part.isNotEmpty).join(' ');

  /// Short label used on saved-address chips.
  String get title {
    if (streetLine.isNotEmpty) {
      return streetLine;
    }
    if (city.isNotEmpty) {
      return city;
    }
    if (region.isNotEmpty) {
      return region;
    }
    return 'Saved address';
  }

  /// One-line summary for Profile and checkout rows.
  String get summary {
    final List<String> parts = <String>[
      if (streetLine.isNotEmpty) streetLine,
      if (city.isNotEmpty) city,
      if (region.isNotEmpty && city.isEmpty) region,
      if (country.isNotEmpty) country,
      if (postalCode.isNotEmpty) postalCode,
      if (apartment.isNotEmpty) 'Apt $apartment',
    ];
    return parts.join(', ');
  }

  /// The address is ready to use when the courier can find it.
  bool get isComplete =>
      country.trim().isNotEmpty &&
      city.trim().isNotEmpty &&
      street.trim().isNotEmpty;

  DeliveryAddress copyWith({
    String? id,
    String? country,
    String? region,
    String? city,
    String? street,
    String? house,
    String? postalCode,
    String? apartment,
    double? lat,
    double? lng,
  }) {
    return DeliveryAddress(
      id: id ?? this.id,
      country: country ?? this.country,
      region: region ?? this.region,
      city: city ?? this.city,
      street: street ?? this.street,
      house: house ?? this.house,
      postalCode: postalCode ?? this.postalCode,
      apartment: apartment ?? this.apartment,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'country': country,
    'region': region,
    'city': city,
    'street': street,
    'house': house,
    'postalCode': postalCode,
    'apartment': apartment,
    'lat': lat,
    'lng': lng,
  };

  factory DeliveryAddress.fromJson(Map<String, dynamic> json) =>
      DeliveryAddress(
        id: '${json['id'] ?? ''}',
        country: '${json['country'] ?? ''}',
        region: '${json['region'] ?? ''}',
        city: '${json['city'] ?? ''}',
        street: '${json['street'] ?? ''}',
        house: '${json['house'] ?? ''}',
        postalCode: '${json['postalCode'] ?? ''}',
        apartment: '${json['apartment'] ?? ''}',
        lat: (json['lat'] as num?)?.toDouble(),
        lng: (json['lng'] as num?)?.toDouble(),
      );
}
