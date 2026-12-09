import 'package:damy/core/storage/token_store.dart';
import 'package:damy/features/blood_request/domain/entities/blood_request.dart';
import 'package:damy/features/donations/data/datasources/donations_remote_datasource.dart';
import 'package:damy/features/home_feed/data/datasources/feed_remote_datasource.dart';
import 'package:damy/features/home_feed/domain/entities/home_data.dart';
import 'package:damy/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_backend.dart';

void main() {
  test('getAll follows nextCursor, keeps order, sends language', () async {
    final b = FakeBackend();
    b.on('GET /hospitals', (o) {
      final c = o.queryParameters['cursor'];
      return c == null
          ? FakeReply({
              'items': [1, 2],
              'nextCursor': 'o:2',
              'hasMore': true,
            })
          : FakeReply({
              'items': [3],
              'nextCursor': null,
              'hasMore': false,
            });
    });
    final api = b.client(MemoryTokenStore());
    expect(await api.getAll('/hospitals'), [1, 2, 3]);
    expect(b.calls.length, 2);
    expect(b.calls.first.query['limit'], 50);
    expect(b.calls.first.headers['accept-language'], 'ar');
  });

  test('getAll follows pagination metadata with ?page=', () async {
    final b = FakeBackend();
    b.on('GET /hospitals', (o) {
      final page = o.queryParameters['page'] ?? 1;
      return page == 1
          ? FakeReply({
              'items': [1, 2],
              'pagination': {'page': 1, 'limit': 2, 'total': 3, 'pages': 2},
            })
          : FakeReply({
              'items': [3],
              'pagination': {'page': 2, 'limit': 2, 'total': 3, 'pages': 2},
            });
    });
    final api = b.client(MemoryTokenStore());
    expect(await api.getAll('/hospitals', pageSize: 2), [1, 2, 3]);
    expect(b.calls.length, 2);
    expect(b.calls[1].query['page'], 2);
  });

  test('datasources parse pagination { page, limit, total, pages } and request ?page=2', () async {
    final b = FakeBackend();
    b.on('GET /donations', (o) {
      final page = o.queryParameters['page'] ?? 1;
      return FakeReply({
        'items': [
          {
            'id': page,
            'title': 'Case $page',
            'description': 'd',
            'hospitalName': 'h',
            'goalAmount': 1000,
            'collectedAmount': 200,
            'donorsCount': 1,
            'status': 'active',
          },
        ],
        'nextBefore': page == 1 ? 1 : null,
        'pagination': {'page': page, 'limit': 1, 'total': 2, 'pages': 2},
      });
    });
    b.on('GET /requests', (o) {
      final page = o.queryParameters['page'] ?? 1;
      return FakeReply({
        'items': [requestJson(id: page as int)],
        'nextCursor': null,
        'nextBefore': null,
        'pagination': {'page': page, 'limit': 1, 'total': 2, 'pages': 2},
      });
    });
    b.on('GET /notifications', (o) {
      final page = o.queryParameters['page'] ?? 1;
      return FakeReply({
        'items': [
          {
            'id': page,
            'type': 'pledge',
            'postId': 1,
            'title': 't',
            'body': 'b',
            'read': false,
            'createdAt': '2026-12-08T10:00:00.000Z',
          },
        ],
        'unreadCount': 2,
        'nextBefore': null,
        'pagination': {'page': page, 'limit': 1, 'total': 2, 'pages': 2},
      });
    });

    final api = b.client(MemoryTokenStore());

    // Donations
    final donations = DonationsRemoteDataSource(api);
    final d1 = await donations.list('ar');
    expect(d1.pagination, const PaginationInfo(page: 1, limit: 1, total: 2, pages: 2));
    expect(d1.next, 'page:2');
    final d2 = await donations.list('ar', before: d1.next);
    expect(d2.next, isNull);
    expect(b.calls[1].query['page'], 2);

    // Requests feed
    final feed = FeedRemoteDataSource(api);
    final f1 = await feed.feed(const FeedQuery());
    expect(f1.pagination, const PaginationInfo(page: 1, limit: 1, total: 2, pages: 2));
    expect(f1.next, 'page:2');
    final f2 = await feed.feed(const FeedQuery(), cursor: f1.next);
    expect(f2.next, isNull);
    expect(b.calls[3].query['page'], 2);

    // Notifications
    final notif = NotificationsRemoteDataSource(api);
    final n1 = await notif.list();
    expect(n1.pagination, const PaginationInfo(page: 1, limit: 1, total: 2, pages: 2));
    expect(n1.nextPage, 2);
    final n2 = await notif.list(page: n1.nextPage);
    expect(n2.nextPage, isNull);
    expect(b.calls[5].query['page'], 2);
  });

  test('getAll accepts the legacy bare array', () async {
    final b = FakeBackend();
    b.on('GET /x', (_) => FakeReply([1, 2]));
    expect(await b.client(MemoryTokenStore()).getAll('/x'), [1, 2]);
    expect(b.calls.length, 1);
  });

  test('FeedRemoteDataSource forwards search, bloodType, and urgency to GET /requests', () async {
    final b = FakeBackend();
    b.on('GET /requests', (_) => FakeReply({
      'items': [requestJson(id: 10)],
      'pagination': {'page': 1, 'limit': 20, 'total': 1, 'pages': 1},
    }));
    final feed = FeedRemoteDataSource(b.client(MemoryTokenStore()));
    await feed.feed(
      const FeedQuery(
        filter: RequestFilter.all,
        bloodType: 'O+',
        urgency: Urgency.critical,
        search: 'المنصورة',
      ),
    );
    expect(b.calls.single.query['bloodType'], 'O+');
    expect(b.calls.single.query['urgency'], 'critical');
    expect(b.calls.single.query['search'], 'المنصورة');
  });
}
