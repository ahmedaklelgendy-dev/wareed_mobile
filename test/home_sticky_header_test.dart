import 'package:damy/app.dart';
import 'package:damy/core/di/injection.dart';
import 'package:damy/core/storage/token_store.dart';
import 'package:damy/features/home_feed/presentation/widgets/home_redesign_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_backend.dart';

void main() {
  Future<void> boot(
    WidgetTester tester, {
    required List<Map<String, dynamic>> requests,
    List<Map<String, dynamic>> posts = const [],
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(getIt.reset);
    final backend = FakeBackend();
    stubHome(backend, requests: requests, posts: posts);
    final tokens = MemoryTokenStore('saved');
    configureDependencies(tokens: tokens, api: backend.client(tokens));
    await tester.pumpWidget(const DamyApp());
    await tester.pumpAndSettle();
  }

  testWidgets('header slides away on scroll down and returns on scroll up', (
    tester,
  ) async {
    await boot(
      tester,
      requests: [
        for (var i = 1; i <= 6; i++) requestJson(id: i, hospital: 'مستشفى $i'),
      ],
      posts: [
        for (var i = 1; i <= 10; i++)
          postJson(id: i, text: 'منشور طويل رقم $i ' * 3),
      ],
    );
    final searchWidget = find.byType(HomeSearchBar);
    expect(searchWidget, findsOneWidget);
    final initialBottom = tester.getRect(searchWidget).bottom;
    final list = find.byType(ListView).first;

    await tester.drag(list, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final hiddenBottom = tester.getRect(searchWidget).bottom;
    expect(hiddenBottom, lessThan(initialBottom));

    await tester.drag(list, const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final returnedBottom = tester.getRect(searchWidget).bottom;
    expect(returnedBottom, greaterThan(hiddenBottom));
  });

  testWidgets('short feed never hides the header', (tester) async {
    await boot(tester, requests: [requestJson(id: 1, hospital: 'مستشفى')]);
    final list = find.byType(ListView).first;
    await tester.drag(list, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.byType(HomeSearchBar)).bottom, greaterThan(0));
  });
}
