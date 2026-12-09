/// A customer review shown on the "Отзывы" screen and on the product page.
class Review {
  const Review({
    required this.id,
    required this.author,
    required this.rating,
    required this.date,
    required this.text,
    this.avatar = 'avatar_maria',
    this.photos = const <String>[],
    this.isVerified = true,
  });

  final String id;
  final String author;
  final int rating;
  final String date;
  final String text;
  final String avatar;
  final List<String> photos;
  final bool isVerified;

  factory Review.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawPhotos =
        (json['photos'] as List<dynamic>?) ?? const <dynamic>[];
    return Review(
      id: '${json['id'] ?? ''}',
      author: (json['author'] ?? 'Покупатель') as String,
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      date: (json['date'] ?? '') as String,
      text: (json['text'] ?? '') as String,
      avatar: (json['avatar'] ?? 'avatar_maria') as String,
      photos: rawPhotos.map((dynamic e) => '$e').toList(growable: false),
      isVerified: json['isVerified'] != false,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'author': author,
    'rating': rating,
    'date': date,
    'text': text,
    'avatar': avatar,
    'photos': photos,
    'isVerified': isVerified,
  };
}
