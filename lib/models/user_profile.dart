/// Local customer profile. Kept small on purpose: the store is a demo,
/// the profile is edited offline and mirrored to secure storage.
class UserProfile {
  const UserProfile({
    this.name = '',
    this.email = '',
    this.accountKey = '',
    this.phone = '',
    this.address = '',
    this.avatar = defaultAvatar,
    this.avatarPath = '',
    this.ordersCount = 0,
    this.reviewsCount = 0,
  });

  /// The generic silhouette every new account starts with.
  static const String defaultAvatar = 'avatar_default';

  final String name;

  /// Full email address shown in My Info (read-only).
  final String email;

  /// Stable masked key that owns reviews and saved cards. Older profiles
  /// stored the masked address in [email] and leave this empty.
  final String accountKey;

  /// Key used to group reviews and cards. Profiles created before
  /// [accountKey] was introduced fall back to the masked address in [email].
  String get accountId => accountKey.isEmpty ? email : accountKey;

  final String phone;
  final String address;

  /// Bundled avatar asset name (without `.png`).
  final String avatar;

  /// Absolute path of a photo chosen with the file picker. Empty means the
  /// bundled [avatar] asset is shown instead.
  final String avatarPath;

  final int ordersCount;
  final int reviewsCount;

  UserProfile copyWith({
    String? name,
    String? email,
    String? accountKey,
    String? phone,
    String? address,
    String? avatar,
    String? avatarPath,
    int? ordersCount,
    int? reviewsCount,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      accountKey: accountKey ?? this.accountKey,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      avatar: avatar ?? this.avatar,
      avatarPath: avatarPath ?? this.avatarPath,
      ordersCount: ordersCount ?? this.ordersCount,
      reviewsCount: reviewsCount ?? this.reviewsCount,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'name': name,
    'email': email,
    'accountKey': accountKey,
    'phone': phone,
    'address': address,
    'avatar': avatar,
    'avatarPath': avatarPath,
    'ordersCount': ordersCount,
    'reviewsCount': reviewsCount,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    name: (json['name'] ?? '') as String,
    email: (json['email'] ?? '') as String,
    accountKey: (json['accountKey'] ?? '') as String,
    phone: (json['phone'] ?? '') as String,
    address: (json['address'] ?? '') as String,
    avatar: (json['avatar'] ?? defaultAvatar) as String,
    avatarPath: (json['avatarPath'] ?? '') as String,
    ordersCount: (json['ordersCount'] as num?)?.toInt() ?? 0,
    reviewsCount: (json['reviewsCount'] as num?)?.toInt() ?? 0,
  );
}
