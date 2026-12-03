import 'package:alice/ui/call_details/widget/alice_response_body.dart';
import 'package:alice/ui/common/alice_theme.dart';
import 'package:alice_dio/alice_dio_adapter.dart';
import 'package:damy/core/network/api_checker.dart';
import 'package:damy/core/network/api_client.dart';
import 'package:damy/core/storage/token_store.dart';
import 'package:damy/core/widgets/api_checker_widget.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    AliceTheme.themeMode.value = ThemeMode.system;
  });

  testWidgets('captures requests once and opens the standard inspector', (
    tester,
  ) async {
    ApiChecker.init(environment: AppEnvironment.dev);
    ApiChecker.init(environment: AppEnvironment.dev);
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    final api = ApiClient(
      baseUrl: 'https://example.test',
      tokens: MemoryTokenStore(),
      dio: dio,
    );
    ApiChecker.attachToDio(dio);
    expect(dio.interceptors.whereType<AliceDioAdapter>(), hasLength(1));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response<Object?>(
              requestOptions: options,
              statusCode: 200,
              data: <String, dynamic>{'ok': true},
            ),
            true,
          );
        },
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: ApiChecker.navigatorKey(),
        builder: (context, child) => ApiCheckerWidget(
          isActive: ApiChecker.isActive,
          onPressed: ApiChecker.openInspector,
          child: child!,
        ),
        home: const Scaffold(body: Text('Application')),
      ),
    );
    final result = await tester.runAsync(() => api.get('/check'));
    expect(result?['ok'], true);
    await tester.drag(find.byIcon(Icons.bug_report), const Offset(300, 80));
    await tester.pump();
    expect(tester.getTopLeft(find.byType(IconButton)).dx, 0);
    await tester.drag(find.byIcon(Icons.bug_report), const Offset(700, 0));
    await tester.pump();
    expect(tester.getTopLeft(find.byType(IconButton)).dx, 744);
    await tester.tap(find.byIcon(Icons.bug_report));
    await tester.pumpAndSettle();
    final core = dio.interceptors.whereType<AliceDioAdapter>().single.aliceCore;
    expect(core.configuration.showInspectorOnShake, isFalse);
    final calls = core.configuration.aliceStorage.getCalls();
    expect(calls, hasLength(1));
    expect(calls.single.endpoint, '/check');
    expect(calls.single.response?.status, 200);
    expect(calls.single.response?.body, {'ok': true});
    expect(core.isInspectorOpened, isTrue);
    core.dispose();
    expect(tester.takeException(), isNull);
    dio.close(force: true);
  });

  testWidgets('AliceTheme resolves light, dark and system brightness', (
    tester,
  ) async {
    late Brightness explicitLight;
    late Brightness explicitDark;
    late Brightness systemLight;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(platformBrightness: Brightness.light),
        child: Builder(
          builder: (context) {
            explicitLight = AliceTheme.resolveBrightness(
              context,
              ThemeMode.light,
            );
            explicitDark = AliceTheme.resolveBrightness(
              context,
              ThemeMode.dark,
            );
            systemLight = AliceTheme.resolveBrightness(
              context,
              ThemeMode.system,
            );
            return const SizedBox();
          },
        ),
      ),
    );

    expect(explicitLight, Brightness.light);
    expect(explicitDark, Brightness.dark);
    expect(systemLight, Brightness.light);
    expect(
      AliceTheme.getTheme(brightness: Brightness.light).brightness,
      Brightness.light,
    );
    expect(
      AliceTheme.getTheme(brightness: Brightness.dark).brightness,
      Brightness.dark,
    );
  });

  testWidgets('AliceTheme toggleThemeMode switches based on brightness', (
    tester,
  ) async {
    late BuildContext capturedContext;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(platformBrightness: Brightness.light),
        child: Builder(
          builder: (context) {
            capturedContext = context;
            return const SizedBox();
          },
        ),
      ),
    );

    AliceTheme.themeMode.value = ThemeMode.system;
    AliceTheme.toggleThemeMode(capturedContext);
    expect(AliceTheme.themeMode.value, ThemeMode.dark);

    AliceTheme.toggleThemeMode(capturedContext);
    expect(AliceTheme.themeMode.value, ThemeMode.light);
  });

  testWidgets('AliceResponseBody uses dark surface and readable text', (
    tester,
  ) async {
    final darkTheme = AliceTheme.getTheme(brightness: Brightness.dark);

    await tester.pumpWidget(
      MaterialApp(
        theme: darkTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: AliceResponseBody(
              body: <String, dynamic>{'ok': true},
              formattedBody: '{"ok": true}',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final card = tester.widget<Card>(find.byType(Card));
    expect(card.color, darkTheme.colorScheme.surfaceContainerLow);
    expect(card.color, isNot(Colors.white));

    final selectable = tester.widget<SelectableText>(
      find.byType(SelectableText).first,
    );
    expect(selectable.textSpan?.style?.color, darkTheme.colorScheme.onSurface);
  });
}
