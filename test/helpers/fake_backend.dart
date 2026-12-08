import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:damy/core/network/api_client.dart';
import 'package:damy/core/storage/token_store.dart';
import 'package:dio/dio.dart';

class FakeReply {
  FakeReply(this.body, [this.status = 200]);
  final Object? body;
  final int status;
}

class RecordedCall {
  RecordedCall(this.method, this.path, this.body, this.headers, this.query);
  final String method, path;
  final Object? body;
  final Map<String, dynamic> headers, query;
}

/// In-process stand-in for the backend: the real ApiClient, repositories and
/// cubits run, only the network is replaced.
class FakeBackend implements HttpClientAdapter {
  FakeBackend() {
    List<Map<String, dynamic>> locations(String file) =>
        (jsonDecode(
          File('assets/data/egypt/$file.json').readAsStringSync(),
        ) as List<dynamic>).map((row) {
          final json = row as Map<String, dynamic>;
          final name = json['name'] as Map<String, dynamic>;
          final parent = json['parent'] as Map<String, dynamic>?;
          return <String, dynamic>{
            'id': json['id'],
            'ar': name['local'],
            'en': name['en'],
            if (parent != null) 'governorateId': parent['id'],
          };
        }).toList();
    on(
      'GET /locations/governorates',
      (_) => FakeReply(locations('governorates')),
    );
    final districts = locations('districts');
    for (final governorate in locations('governorates')) {
      final id = governorate['id'];
      on(
        'GET /locations/governorates/$id/districts',
        (_) => FakeReply(
          districts.where((d) => d['governorateId'] == id).toList(),
        ),
      );
    }
  }

  final Map<String, FakeReply Function(RequestOptions)> routes = {};
  final List<RecordedCall> calls = [];

  void on(String route, FakeReply Function(RequestOptions) handler) =>
      routes[route] = handler;

  List<RecordedCall> callsTo(String route) =>
      calls.where((c) => '${c.method} ${c.path}' == route).toList();

  ApiClient client(TokenStore tokens) => ApiClient(
    baseUrl: 'http://fake.test',
    tokens: tokens,
    dio: Dio(BaseOptions(baseUrl: 'http://fake.test'))
      ..httpClientAdapter = this,
  );

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add(
      RecordedCall(
        options.method,
        options.path,
        options.data,
        Map.of(options.headers),
        Map.of(options.queryParameters),
      ),
    );
    final handler = routes['${options.method} ${options.path}'];
    final reply =
        handler?.call(options) ?? FakeReply({'error': 'not found'}, 404);
    return ResponseBody.fromString(
      jsonEncode(reply.body),
      reply.status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> requestJson({
  int id = 9,
  String bloodType = 'B-',
  String hospital = 'مستشفى الاختبار',
  String urgency = 'critical',
  int needed = 3,
  int collected = 1,
  bool isMine = false,
  String? contactPhone,
  String? myPledgeStatus,
  String status = 'open',
  int selfReported = 0,
}) => {
  'id': id,
  'authorId': 2,
  'authorName': 'سارة',
  'isMine': isMine,
  'bloodType': bloodType,
  'bagsNeeded': needed,
  'bagsCollected': collected,
  'onTheWayCount': 2,
  'hospitalName': hospital,
  'governorateId': 'EG01',
  'districtId': 'EG0101',
  'governorate': {'id': 'EG01', 'ar': 'الدقهلية', 'en': 'Dakahlia'},
  'district': {'id': 'EG0101', 'ar': 'المنصورة', 'en': 'Mansoura'},
  'urgency': urgency,
  'deadline': null,
  'notes': null,
  'status': status,
  'isVerified': false,
  'contactVisible': contactPhone != null,
  'contactPhone': contactPhone,
  'myPledgeStatus': myPledgeStatus,
  'selfReportedDonatedCount': selfReported,
  'createdAt': '2026-11-20T10:00:00.000Z',
};

Map<String, dynamic> meJson({bool isAvailable = true}) => {
  'id': 1,
  'name': 'أحمد',
  'phone': '01012345678',
  'bloodType': 'O-',
  'governorateId': 'EG01',
  'districtId': 'EG0101',
  'governorate': {'id': 'EG01', 'ar': 'الدقهلية', 'en': 'Dakahlia'},
  'district': {'id': 'EG0101', 'ar': 'المنصورة', 'en': 'Mansoura'},
  'isAvailable': isAvailable,
  'notificationsEnabled': true,
  'lastDonationAt': null,
  'donationsCount': 0,
  'createdAt': '2026-01-05T10:00:00.000Z',
};

/// Routes that make a signed-in home screen load.
Map<String, dynamic> postJson({
  int id = 1,
  String text = 'بوست تجريبي',
  bool isMine = false,
  int likes = 0,
  int dislikes = 0,
  String? myReaction,
}) => {
  'id': id,
  'authorName': 'منى',
  'text': text,
  'isMine': isMine,
  'likes': likes,
  'dislikes': dislikes,
  'myReaction': myReaction,
  'createdAt': '2026-11-21T10:00:00.000Z',
};

void stubHome(
  FakeBackend b, {
  List<Map<String, dynamic>>? requests,
  List<Map<String, dynamic>> posts = const [],
  int unread = 0,
}) {
  final list = requests ?? [requestJson(id: 8, hospital: 'مستشفى المنصورة')];
  b.on(
    'GET /profile',
    (_) => FakeReply({...meJson(), 'unreadNotifications': unread}),
  );
  b.on('GET /profile/donations', (_) => FakeReply(<Object?>[]));
  b.on(
    'GET /home',
    (_) => FakeReply({
      'readiness': {
        'isAvailable': true,
        'lastDonationAt': null,
        'donationsCount': 0,
        'selfReported': true,
      },
      'closestUrgentRequest': null,
      'requests': list,
      'posts': posts,
      'unreadNotifications': unread,
    }),
  );
  b.on(
    'GET /requests',
    (_) => FakeReply({'items': list, 'nextBefore': null, 'nextCursor': null}),
  );
  b.on(
    'GET /posts',
    (_) => FakeReply({'items': posts, 'nextBefore': null, 'nextCursor': null}),
  );
}
