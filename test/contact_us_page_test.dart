import 'package:damy/core/network/api_client.dart';
import 'package:damy/core/storage/token_store.dart';
import 'package:damy/features/contact/presentation/cubit/contact_cubit.dart';
import 'package:damy/features/contact/presentation/pages/contact_us_page.dart';
import 'package:damy/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeContactApi extends ApiClient {
  _FakeContactApi()
    : super(baseUrl: 'http://localhost', tokens: MemoryTokenStore('token'));

  final List<Map<String, dynamic>> stored = [
    {
      'id': 1,
      'name': 'أحمد علي',
      'email': 'ahmed@example.com',
      'phone': '01011112222',
      'message': 'استفسار قديم عن التبرع',
      'imageUrl': null,
      'status': 'replied',
      'adminReply': 'أهلاً بك، يمكنك التبرع في أي وقت.',
      'repliedAt': DateTime.now().toIso8601String(),
      'createdAt': DateTime.now().toIso8601String(),
    },
  ];

  @override
  Future<Json> get(String path, {Map<String, Object?>? query}) async {
    return {'items': stored};
  }

  @override
  Future<Json> post(String path, {Object? body}) async {
    final map = Map<String, dynamic>.from(body as Map);
    final created = {
      'id': stored.length + 1,
      'name': map['name'],
      'email': map['email'],
      'phone': map['phone'],
      'message': map['message'],
      'imageUrl': null,
      'status': 'open',
      'adminReply': null,
      'repliedAt': null,
      'createdAt': DateTime.now().toIso8601String(),
    };
    stored.insert(0, created);
    return created;
  }
}

void main() {
  testWidgets('ContactUsPage submits a message and displays admin replies', (
    tester,
  ) async {
    final cubit = ContactCubit(_FakeContactApi());

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: BlocProvider<ContactCubit>.value(
          value: cubit,
          child: const ContactUsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'سارة محمود');
    await tester.enterText(fields.at(1), 'sara@example.com');
    await tester.enterText(fields.at(2), '01122223333');
    await tester.enterText(fields.at(3), 'أحتاج مساعدة في تحديث بياناتي');

    final submitBtn = find.widgetWithText(ElevatedButton, 'إرسال الرسالة');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(find.text('أحتاج مساعدة في تحديث بياناتي'), findsOneWidget);
    expect(find.text('رد الإدارة'), findsOneWidget);
    expect(find.text('أهلاً بك، يمكنك التبرع في أي وقت.'), findsOneWidget);

    await cubit.close();
  });
}
