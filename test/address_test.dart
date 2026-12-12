import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gz_store/models/delivery_address.dart';
import 'package:gz_store/providers/addresses_provider.dart';
import 'package:gz_store/services/geocoding_service.dart';
import 'package:gz_store/services/local_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LocalStorage.init();
  });

  group('DeliveryAddress', () {
    test('builds a readable summary and reports completeness', () {
      const DeliveryAddress address = DeliveryAddress(
        id: 'a1',
        country: 'Kazakhstan',
        region: 'Almaty',
        city: 'Almaty',
        street: 'Chehov koshesi',
        house: '20A',
        postalCode: '050011',
        apartment: '12',
      );

      expect(address.streetLine, 'Chehov koshesi 20A');
      expect(address.title, 'Chehov koshesi 20A');
      expect(
        address.summary,
        'Chehov koshesi 20A, Almaty, Kazakhstan, 050011, Apt 12',
      );
      expect(address.isComplete, isTrue);

      const DeliveryAddress incomplete = DeliveryAddress(
        id: 'a2',
        country: 'Kazakhstan',
        street: 'Abylai Khan',
      );
      expect(incomplete.isComplete, isFalse);
      expect(incomplete.title, 'Abylai Khan');
    });

    test('round-trips through JSON with and without coordinates', () {
      const DeliveryAddress address = DeliveryAddress(
        id: 'a1',
        country: 'Kazakhstan',
        city: 'Almaty',
        street: 'Chehov koshesi',
        house: '20A',
        lat: 43.238949,
        lng: 76.889709,
      );
      final DeliveryAddress restored = DeliveryAddress.fromJson(
        address.toJson(),
      );

      expect(restored.id, 'a1');
      expect(restored.city, 'Almaty');
      expect(restored.hasCoordinates, isTrue);
      expect(restored.lat, closeTo(43.238949, 0.000001));
      expect(restored.summary, address.summary);

      final DeliveryAddress manual = DeliveryAddress.fromJson(
        const DeliveryAddress(id: 'a2', city: 'Astana').toJson(),
      );
      expect(manual.hasCoordinates, isFalse);
      expect(manual.lat, isNull);
    });
  });

  group('GeocodingService', () {
    test('maps a Nominatim address into structured fields', () {
      final DeliveryAddress? address = GeocodingService.fromNominatim(
        <String, dynamic>{
          'address': <String, dynamic>{
            'country': 'Kazakhstan',
            'state': 'Almaty',
            'city': 'Almaty',
            'road': 'Chehov koshesi',
            'house_number': '20A',
            'postcode': '050011',
          },
        },
        id: 'pin',
        lat: 43.24,
        lng: 76.89,
      );

      expect(address, isNotNull);
      expect(address!.country, 'Kazakhstan');
      expect(address.region, 'Almaty');
      expect(address.city, 'Almaty');
      expect(address.street, 'Chehov koshesi');
      expect(address.house, '20A');
      expect(address.postalCode, '050011');
      expect(address.lat, 43.24);
      expect(address.title, 'Chehov koshesi 20A');
    });

    test('returns null when the response has no address object', () {
      expect(
        GeocodingService.fromNominatim(
          <String, dynamic>{'error': 'Unable to geocode'},
          id: 'pin',
          lat: 0,
          lng: 0,
        ),
        isNull,
      );
    });
  });

  group('AddressesProvider', () {
    test('saves multiple addresses per account and restores them', () async {
      final AddressesProvider addresses = AddressesProvider();
      expect(addresses.forAccount('aigerim@example.com'), isEmpty);

      const DeliveryAddress home = DeliveryAddress(
        id: 'home',
        country: 'Kazakhstan',
        city: 'Almaty',
        street: 'Chehov koshesi',
        house: '20A',
        postalCode: '050011',
      );
      const DeliveryAddress work = DeliveryAddress(
        id: 'work',
        country: 'Kazakhstan',
        city: 'Almaty',
        street: 'Abylai Khan',
        house: '77',
      );

      addresses.save('aigerim@example.com', home);
      addresses.save('aigerim@example.com', work);
      addresses.save(
        'other@example.com',
        const DeliveryAddress(
          id: 'other',
          country: 'Kazakhstan',
          city: 'Astana',
          street: 'Kabanbay batyr',
        ),
      );

      expect(addresses.forAccount('aigerim@example.com'), hasLength(2));
      expect(addresses.forAccount('other@example.com'), hasLength(1));
      expect(addresses.selectedFor('aigerim@example.com')?.id, 'work');

      addresses.select('aigerim@example.com', 'home');
      expect(addresses.selectedFor('aigerim@example.com')?.id, 'home');

      await Future<void>.delayed(const Duration(milliseconds: 20));

      final AddressesProvider restored = AddressesProvider();
      expect(restored.forAccount('aigerim@example.com'), hasLength(2));
      expect(restored.selectedFor('aigerim@example.com')?.id, 'home');
      expect(restored.selectedFor('other@example.com')?.id, 'other');
      expect(
        restored
            .forAccount('aigerim@example.com')
            .firstWhere((DeliveryAddress a) => a.id == 'home')
            .summary,
        'Chehov koshesi 20A, Almaty, Kazakhstan, 050011',
      );
    });

    test('editing keeps one entry and deleting selects another', () async {
      final AddressesProvider addresses = AddressesProvider();
      const DeliveryAddress first = DeliveryAddress(
        id: 'one',
        country: 'Kazakhstan',
        city: 'Almaty',
        street: 'First street',
      );
      const DeliveryAddress second = DeliveryAddress(
        id: 'two',
        country: 'Kazakhstan',
        city: 'Almaty',
        street: 'Second street',
      );

      addresses.save('jane@example.com', first);
      addresses.save('jane@example.com', second);
      addresses.save('jane@example.com', first.copyWith(apartment: '4'));

      expect(addresses.forAccount('jane@example.com'), hasLength(2));
      expect(
        addresses
            .forAccount('jane@example.com')
            .firstWhere((DeliveryAddress a) => a.id == 'one')
            .apartment,
        '4',
      );

      addresses.select('jane@example.com', 'one');
      addresses.remove('jane@example.com', 'one');

      expect(addresses.forAccount('jane@example.com'), hasLength(1));
      expect(addresses.selectedFor('jane@example.com')?.id, 'two');

      addresses.remove('jane@example.com', 'two');
      expect(addresses.forAccount('jane@example.com'), isEmpty);
      expect(addresses.selectedFor('jane@example.com'), isNull);
    });
  });
}
