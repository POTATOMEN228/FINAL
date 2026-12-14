/// A review written by a shopper on this device.
///
/// Reviews are authored in the app, saved with the product they belong to and
/// shown both on the product page and in Profile → Reviews.
class Review {
  const Review({
    required this.id,
    required this.author,
    required this.rating,
    required this.date,
    required this.text,
    this.productId = '',
    this.productTitle = '',
    this.productImage = '',
    this.userKey = '',
    this.avatar = 'avatar_default',
    this.avatarPath = '',
    this.photos = const <String>[],
    this.photoPaths = const <String>[],
    this.isVerified = true,
  });

  final String id;
  final String author;
  final int rating;
  final String date;
  final String text;

  /// Product the review was written for, so Profile → Reviews can open it.
  final String productId;
  final String productTitle;
  final String productImage;

  /// Masked account address of the author; used to build the review history.
  final String userKey;

  final String avatar;
  final String avatarPath;

  /// Bundled photo names (without the extension) used by the sample reviews.
  final List<String> photos;

  /// Photos the shopper attached, stored as files in the app documents folder.
  final List<String> photoPaths;

  final bool isVerified;

  factory Review.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawPhotos =
        (json['photos'] as List<dynamic>?) ?? const <dynamic>[];
    final List<dynamic> rawPhotoPaths =
        (json['photoPaths'] as List<dynamic>?) ?? const <dynamic>[];
    return Review(
      id: '${json['id'] ?? ''}',
      author: (json['author'] ?? 'Customer') as String,
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      date: (json['date'] ?? '') as String,
      text: (json['text'] ?? '') as String,
      productId: '${json['productId'] ?? ''}',
      productTitle: '${json['productTitle'] ?? ''}',
      productImage: '${json['productImage'] ?? ''}',
      userKey: '${json['userKey'] ?? ''}',
      avatar: (json['avatar'] ?? 'avatar_default') as String,
      avatarPath: '${json['avatarPath'] ?? ''}',
      photos: rawPhotos.map((dynamic e) => '$e').toList(growable: false),
      photoPaths: rawPhotoPaths
          .map((dynamic e) => '$e')
          .toList(growable: false),
      isVerified: json['isVerified'] != false,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'author': author,
    'rating': rating,
    'date': date,
    'text': text,
    'productId': productId,
    'productTitle': productTitle,
    'productImage': productImage,
    'userKey': userKey,
    'avatar': avatar,
    'avatarPath': avatarPath,
    'photos': photos,
    'photoPaths': photoPaths,
    'isVerified': isVerified,
  };
}
