import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/config/api_config.dart';
import '../models/product.dart';
import '../models/review.dart';
import 'local_storage.dart';

/// Immutable payload returned by the catalog endpoint.
@immutable
class CatalogSnapshot {
  const CatalogSnapshot({required this.products, required this.reviews});

  final List<Product> products;
  final List<Review> reviews;
}

/// Raised for every transport/parse problem so the UI can show a single,
/// human message plus a Retry button.
class CatalogException implements Exception {
  const CatalogException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Talks to the remote catalog and keeps an offline copy on disk.
class CatalogRepository {
  CatalogRepository({Dio? dio}) : _dio = dio ?? _buildDio();

  final Dio _dio;

  static Dio _buildDio() {
    return Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: ApiConfig.connectTimeout,
        receiveTimeout: ApiConfig.receiveTimeout,
        responseType: ResponseType.plain,
        headers: const <String, String>{'Accept': 'application/json'},
      ),
    );
  }

  Future<CatalogSnapshot> fetch() async {
    try {
      final Response<dynamic> response = await _dio.get<String>(
        ApiConfig.catalogPath,
      );
      final String? body = response.data;
      if (body == null || body.isEmpty) {
        throw const CatalogException('Сервер вернул пустой ответ.');
      }
      final CatalogSnapshot snapshot = parse(body);
      await LocalStorage.write(LocalStorage.catalogCacheKey, body);
      return snapshot;
    } on DioException catch (error) {
      throw CatalogException(_friendlyMessage(error));
    } on FormatException {
      throw const CatalogException('Не удалось прочитать данные каталога.');
    }
  }

  /// Last successful response, decoded synchronously for offline launches.
  CatalogSnapshot? cached() {
    final String? raw = LocalStorage.read(LocalStorage.catalogCacheKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      return parse(raw);
    } on Object {
      return null;
    }
  }

  @visibleForTesting
  CatalogSnapshot parse(String body) {
    final Object? decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Catalog root must be an object');
    }
    final List<dynamic> rawProducts =
        (decoded['products'] as List<dynamic>?) ?? const <dynamic>[];
    final List<dynamic> rawReviews =
        (decoded['reviews'] as List<dynamic>?) ?? const <dynamic>[];

    return CatalogSnapshot(
      products: rawProducts
          .whereType<Map<dynamic, dynamic>>()
          .map((Map<dynamic, dynamic> e) => Product.fromJson(
                Map<String, dynamic>.from(e),
              ))
          .where((Product p) => p.id.isNotEmpty)
          .toList(growable: false),
      reviews: rawReviews
          .whereType<Map<dynamic, dynamic>>()
          .map((Map<dynamic, dynamic> e) => Review.fromJson(
                Map<String, dynamic>.from(e),
              ))
          .toList(growable: false),
    );
  }

  String _friendlyMessage(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Превышено время ожидания. Проверьте соединение и попробуйте снова.';
      case DioExceptionType.connectionError:
        return 'Нет подключения к интернету. Проверьте сеть и повторите попытку.';
      case DioExceptionType.badResponse:
        final int? code = error.response?.statusCode;
        return 'Сервер ответил ошибкой${code == null ? '' : ' $code'}. Попробуйте ещё раз.';
      case DioExceptionType.cancel:
        return 'Запрос был отменён.';
      case DioExceptionType.transformTimeout:
        return 'Не удалось обработать ответ сервера. Попробуйте ещё раз.';
      case DioExceptionType.badCertificate:
        return 'Не удалось проверить сертификат сервера.';
      case DioExceptionType.unknown:
        return 'Не удалось загрузить каталог. Проверьте соединение.';
    }
  }
}
