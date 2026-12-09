/// Local customer profile. Kept small on purpose: the store is a demo,
/// the profile is edited offline and mirrored to secure storage.
class UserProfile {
  const UserProfile({
    this.name = 'Яна Павла',
    this.email = 'kaptop*************.gmail.com',
    this.phone = '+7 707 ••• •• ••',
    this.address = 'Almaty, Chekhov koshesi 20A',
    this.avatar = 'avatar_maria',
    this.ordersCount = 0,
    this.reviewsCount = 0,
  });

  final String name;
  final String email;
  final String phone;
  final String address;
  final String avatar;
  final int ordersCount;
  final int reviewsCount;

  UserProfile copyWith({
    String? name,
    String? email,
    String? phone,
    String? address,
    String? avatar,
    int? ordersCount,
    int? reviewsCount,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      avatar: avatar ?? this.avatar,
      ordersCount: ordersCount ?? this.ordersCount,
      reviewsCount: reviewsCount ?? this.reviewsCount,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'name': name,
    'email': email,
    'phone': phone,
    'address': address,
    'avatar': avatar,
    'ordersCount': ordersCount,
    'reviewsCount': reviewsCount,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    name: (json['name'] ?? 'Яна Павла') as String,
    email: (json['email'] ?? '') as String,
    phone: (json['phone'] ?? '') as String,
    address: (json['address'] ?? '') as String,
    avatar: (json['avatar'] ?? 'avatar_maria') as String,
    ordersCount: (json['ordersCount'] as num?)?.toInt() ?? 0,
    reviewsCount: (json['reviewsCount'] as num?)?.toInt() ?? 0,
  );
}
