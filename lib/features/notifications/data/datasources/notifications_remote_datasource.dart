import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/pagination_info.dart';
import '../../domain/entities/app_notification.dart';

class NotificationsRemoteDataSource {
  NotificationsRemoteDataSource(this.api);
  final ApiClient api;

  Future<NotificationsPage> list({int? before, int? page}) async {
    final j = await api.get(
      ApiConstants.notifications,
      query: page != null ? {'page': page} : {'before': before},
    );
    final pagination = PaginationInfo.fromJson(j['pagination']);
    return NotificationsPage(
      [
        for (final n in j['items'] as List<dynamic>)
          AppNotification(
            id: (n as Json)['id'] as int,
            type: n['type'] as String,
            postId: n['postId'] as int?,
            title: n['title'] as String? ?? '',
            body: n['body'] as String? ?? '',
            read: n['read'] as bool? ?? false,
            createdAt: DateTime.parse(n['createdAt'] as String),
          ),
      ],
      j['unreadCount'] as int? ?? 0,
      pagination != null ? null : j['nextBefore'] as int?,
      pagination: pagination,
    );
  }

  Future<void> markRead({List<int>? ids}) async {
    await api.post(
      ApiConstants.notificationsRead,
      body: ids == null ? {'all': true} : {'ids': ids},
    );
  }
}
