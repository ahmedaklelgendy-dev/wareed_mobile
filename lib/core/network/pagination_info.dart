import 'package:equatable/equatable.dart';

/// Standard backend pagination metadata:
/// `{ "page": 1, "limit": 20, "total": 31, "pages": 2 }`.
class PaginationInfo extends Equatable {
  const PaginationInfo({
    required this.page,
    required this.limit,
    required this.total,
    required this.pages,
  });

  final int page;
  final int limit;
  final int total;
  final int pages;

  bool get hasMore => page < pages;
  int? get nextPage => hasMore ? page + 1 : null;

  static PaginationInfo? fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final page = raw['page'];
    final limit = raw['limit'];
    final total = raw['total'];
    final pages = raw['pages'];
    if (page is! int || limit is! int || total is! int || pages is! int) {
      return null;
    }
    return PaginationInfo(
      page: page,
      limit: limit,
      total: total,
      pages: pages,
    );
  }

  /// Resolves the opaque next-page token: prefers `pagination` (`page:<n>`)
  /// when present, otherwise falls back to [legacyNext] (`nextCursor`/`nextBefore`).
  static String? resolveNext(Map<String, dynamic> body, String? legacyNext) {
    final info = fromJson(body['pagination']);
    if (info != null) {
      final next = info.nextPage;
      return next == null ? null : 'page:$next';
    }
    return legacyNext;
  }

  /// Converts a token produced by [resolveNext] into query parameters.
  static Map<String, Object?> queryForToken(String? token, String legacyKey) {
    if (token == null) return const {};
    if (token.startsWith('page:')) {
      final parsed = int.tryParse(token.substring(5));
      if (parsed != null && parsed >= 1) return {'page': parsed};
    }
    return {legacyKey: token};
  }

  @override
  List<Object?> get props => [page, limit, total, pages];
}
