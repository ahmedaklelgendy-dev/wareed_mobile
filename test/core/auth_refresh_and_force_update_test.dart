import 'package:damy/core/storage/token_store.dart';
import 'package:damy/core/widgets/force_update_gate.dart';
import 'package:damy/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_backend.dart';

void main() {
  test('ApiClient refreshes expired token on 401 and retries request once', () async {
    final b = FakeBackend();
    var profileHits = 0;
    b.on('GET /profile', (o) {
      profileHits++;
      if (o.headers['authorization'] == 'Bearer old-access') {
        return FakeReply({'error': 'session expired', 'code': 'session_expired'}, 401);
      }
      return FakeReply({'id': 1, 'name': 'Ahmed'});
    });
    b.on('POST /auth/refresh', (o) {
      final body = o.data as Map<String, dynamic>;
      expect(body['refreshToken'], 'old-refresh');
      return FakeReply({
        'token': 'new-access',
        'refreshToken': 'new-refresh',
        'user': {'id': 1, 'name': 'Ahmed'},
      });
    });

    final store = MemoryTokenStore('old-access', 'old-refresh');
    final api = b.client(store);
    final res = await api.get('/profile');
    expect(res['name'], 'Ahmed');
    expect(profileHits, 2);
    expect(await store.read(), 'new-access');
    expect(await store.readRefresh(), 'new-refresh');
  });

  test('ApiClient clears tokens and emits onUnauthorized when refresh fails', () async {
    final b = FakeBackend();
    b.on('GET /profile', (_) => FakeReply({'error': 'session expired'}, 401));
    b.on('POST /auth/refresh', (_) => FakeReply({'error': 'invalid refresh token'}, 401));

    final store = MemoryTokenStore('old-access', 'bad-refresh');
    final api = b.client(store);
    var unauthorized = false;
    api.onUnauthorized.listen((_) => unauthorized = true);

    await expectLater(() => api.get('/profile'), throwsA(anything));
    await Future<void>.delayed(Duration.zero);
    expect(unauthorized, isTrue);
    expect(await store.read(), isNull);
    expect(await store.readRefresh(), isNull);
  });

  testWidgets('ForceUpdateGate blocks app when updateRequired is true', (tester) async {
    final b = FakeBackend();
    b.on('GET /force-update', (_) => FakeReply({
      'minVersion': '2.0.0',
      'latestVersion': '2.0.0',
      'forceUpdate': true,
      'updateRequired': true,
      'storeUrl': 'https://play.google.com/store/apps/details?id=com.damy',
      'localizedMessage': 'يرجى التحديث إلى الإصدار الجديد.',
    }));
    final api = b.client(MemoryTokenStore());

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ForceUpdateGate(
          api: api,
          child: const Scaffold(body: Text('HOME')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('force-update-screen')), findsOneWidget);
    expect(find.text('يرجى التحديث إلى الإصدار الجديد.'), findsOneWidget);
    expect(find.text('HOME'), findsNothing);
  });

  testWidgets('ForceUpdateGate shows child when updateRequired is false', (tester) async {
    final b = FakeBackend();
    b.on('GET /force-update', (_) => FakeReply({
      'minVersion': '1.0.0',
      'latestVersion': '1.0.0',
      'forceUpdate': false,
      'updateRequired': false,
      'storeUrl': '',
      'localizedMessage': '',
    }));
    final api = b.client(MemoryTokenStore());

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ForceUpdateGate(
          api: api,
          child: const Scaffold(body: Text('HOME')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('HOME'), findsOneWidget);
    expect(find.byKey(const Key('force-update-screen')), findsNothing);
  });

  testWidgets('ForceUpdateGate shows Skip button for optional update and dismisses to child', (tester) async {
    final b = FakeBackend();
    b.on('GET /force-update', (_) => FakeReply({
      'minVersion': '1.0.0',
      'latestVersion': '1.5.0',
      'forceUpdate': false,
      'updateAvailable': true,
      'updateRequired': false,
      'storeUrl': 'https://play.google.com/store/apps/details?id=com.damy',
      'localizedMessage': 'تحديث جديد متاح!',
    }));
    final api = b.client(MemoryTokenStore());

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ForceUpdateGate(
          api: api,
          child: const Scaffold(body: Text('HOME')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('force-update-screen')), findsOneWidget);
    expect(find.byKey(const Key('force-update-skip')), findsOneWidget);
    expect(find.text('تخطي'), findsOneWidget);

    await tester.tap(find.byKey(const Key('force-update-skip')));
    await tester.pumpAndSettle();

    expect(find.text('HOME'), findsOneWidget);
    expect(find.byKey(const Key('force-update-screen')), findsNothing);
  });
}
