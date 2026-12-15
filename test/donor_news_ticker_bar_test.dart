import 'package:damy/core/network/api_client.dart';
import 'package:damy/core/storage/token_store.dart';
import 'package:damy/core/widgets/donor_news_ticker_bar.dart';
import 'package:damy/features/donations/presentation/cubit/donor_ticker_cubit.dart';
import 'package:damy/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeTickerApi extends ApiClient {
  _FakeTickerApi(this.payload)
    : super(baseUrl: 'http://localhost', tokens: MemoryTokenStore('token'));

  final Json payload;

  @override
  Future<Json> get(String path, {Map<String, Object?>? query}) async => payload;
}

void main() {
  testWidgets(
    'DonorNewsTickerBar renders distinct cards with reason badges and no close button',
    (tester) async {
      final cubit = DonorTickerCubit(
        _FakeTickerApi({
          'enabled': true,
          'items': [
            {
              'id': 1,
              'kind': 'blood_donation',
              'donorName': 'أحمد م.',
              'bloodType': 'O+',
              'city': 'القاهرة',
              'snippet': 'مستشفى القصر العيني',
              'donatedAt': DateTime.now().toIso8601String(),
            },
            {
              'id': 2,
              'kind': 'money_donation',
              'donorName': 'عمر إ.',
              'bloodType': null,
              'city': 'الجيزة',
              'snippet': 'دعم قسم طوارئ الأطفال',
              'donatedAt': DateTime.now().toIso8601String(),
            },
            {
              'id': 3,
              'kind': 'post',
              'donorName': 'سارة ح.',
              'bloodType': null,
              'city': 'الإسكندرية',
              'snippet': 'الحمد لله اتبرعت النهاردة',
              'donatedAt': DateTime.now().toIso8601String(),
            },
          ],
        }),
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: BlocProvider<DonorTickerCubit>.value(
            value: cubit,
            child: const Scaffold(
              bottomNavigationBar: DonorNewsTickerBar(),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('تبرّع بالدم'), findsWidgets);
      expect(find.text('شكرًا لـ أحمد م. على التبرع'), findsWidgets);
      expect(find.text('O+'), findsWidgets);
      expect(find.byIcon(Icons.close_rounded), findsNothing);
      await cubit.close();
    },
  );

  testWidgets('DonorNewsTickerBar hides silently when items list is empty', (
    tester,
  ) async {
    final cubit = DonorTickerCubit(_FakeTickerApi({'items': <Object>[]}));

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: BlocProvider<DonorTickerCubit>.value(
          value: cubit,
          child: const Scaffold(
            bottomNavigationBar: DonorNewsTickerBar(),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byIcon(Icons.water_drop_rounded), findsNothing);
    await cubit.close();
  });

  testWidgets('DonorNewsTickerBar hides when dashboard disables ticker', (
    tester,
  ) async {
    final cubit = DonorTickerCubit(
      _FakeTickerApi({
        'enabled': false,
        'items': [
          {
            'id': 2,
            'kind': 'blood_donation',
            'donorName': 'عمر ح.',
            'bloodType': 'A+',
          },
        ],
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: BlocProvider<DonorTickerCubit>.value(
          value: cubit,
          child: const Scaffold(
            bottomNavigationBar: DonorNewsTickerBar(),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byIcon(Icons.water_drop_rounded), findsNothing);
    await cubit.close();
  });
}
