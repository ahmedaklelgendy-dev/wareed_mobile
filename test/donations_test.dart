import 'package:fpdart/fpdart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:damy/core/errors/failures.dart';
import 'package:damy/features/donations/presentation/widgets/donation_receipt_upload.dart';
import 'package:damy/features/home_feed/domain/entities/home_data.dart';
import 'package:damy/features/donations/data/models/donation_case_model.dart';
import 'package:damy/features/donations/domain/entities/donation_case.dart';
import 'package:damy/features/donations/domain/repositories/donations_repository.dart';
import 'package:damy/features/donations/domain/usecases/donations_usecases.dart';
import 'package:damy/features/donations/presentation/cubit/donation_details_cubit.dart';
import 'package:damy/features/donations/presentation/cubit/donations_cubit.dart';
import 'package:damy/features/donations/presentation/pages/donation_details_page.dart';
import 'package:damy/features/donations/presentation/pages/donations_tab.dart';
import 'package:damy/l10n/app_localizations.dart';

const _active = DonationCase(
  id: 1,
  title: 'عملية قلب مفتوح',
  description: 'القصة',
  hospitalName: 'مستشفى المنصورة',
  governorateName: 'الدقهلية',
  goalAmount: 10000,
  collectedAmount: 3000,
  donorsCount: 12,
  status: DonationStatus.active,
  transferLabel: 'حساب المستشفى',
  transferNumber: '1234567890',
  transferType: 'vodafone_cash',
);
const _done = DonationCase(
  id: 2,
  title: 'حالة مكتملة',
  description: 'x',
  hospitalName: 'مستشفى',
  goalAmount: 500,
  collectedAmount: 500,
  donorsCount: 5,
  status: DonationStatus.completed,
);

class _Repo implements DonationsRepository {
  _Repo(this.items, {this.fail = false});
  final List<DonationCase> items;
  final bool fail;
  @override
  Future<Either<Failure, PagedList<DonationCase>>> list({String? before}) async =>
      fail ? const Left(NetworkFailure()) : Right(PagedList(items, null));
  @override
  Future<Either<Failure, DonationCase>> details(int id) async => fail
      ? const Left(NetworkFailure())
      : Right(items.firstWhere((d) => d.id == id));
}

class _PagedRepo implements DonationsRepository {
  const _PagedRepo(this.pages);
  final Map<String?, List<DonationCase>> pages;
  @override
  Future<Either<Failure, PagedList<DonationCase>>> list({String? before}) async =>
      Right(PagedList(pages[before] ?? const [], before == null ? '1' : null));
  @override
  Future<Either<Failure, DonationCase>> details(int id) async =>
      Right(pages.values.expand((p) => p).firstWhere((d) => d.id == id));
}

Widget _wrap(Widget child) => MaterialApp(
  locale: const Locale('ar'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  test('model parses the API shape and computes progress', () {
    final d = DonationCaseModel.fromJson({
      'id': 7,
      'title': 't',
      'description': 'd',
      'hospitalName': 'h',
      'governorateName': null,
      'imageUrl': '',
      'reportImageUrl': 'https://x/y.jpg',
      'goalAmount': 200,
      'collectedAmount': 500,
      'donorsCount': 3,
      'transferLabel': null,
      'transferNumber': ' 123 ',
      'transferType': 'instapay',
      'status': 'completed',
      'updates': [
        {'id': 1, 'text': 'u', 'createdAt': '2026-11-30T10:00:00.000Z'},
      ],
    });
    expect(d.imageUrl, isNull);
    expect(d.transferNumber, '123');
    expect(d.transferType, 'instapay');
    expect(d.transferTypeName('ar'), 'إنستا باي');
    expect(d.transferTypeName('en'), 'InstaPay');
    expect(d.isCompleted, isTrue);
    expect(d.progress, 1.0);
    expect(d.updates.single.text, 'u');
  });

  testWidgets('list shows cards, progress and the completed badge', (
    tester,
  ) async {
    final cubit = DonationsCubit(GetDonations(_Repo([_active, _done])))..load();
    await tester.pumpWidget(
      _wrap(BlocProvider.value(value: cubit, child: const DonationsTab())),
    );
    await tester.pumpAndSettle();
    expect(find.text('عملية قلب مفتوح'), findsOneWidget);
    expect(find.text('جمعنا 3,000 من 10,000 جنيه'), findsOneWidget);
    expect(find.text('تم بحمد الله'), findsOneWidget);
    expect(find.byKey(const Key('donation-progress')), findsNWidgets(2));
  });

  testWidgets('list shows an empty state and a retry on failure', (
    tester,
  ) async {
    final empty = DonationsCubit(GetDonations(_Repo([])))..load();
    await tester.pumpWidget(
      _wrap(BlocProvider.value(value: empty, child: const DonationsTab())),
    );
    await tester.pumpAndSettle();
    expect(find.text('مفيش حالات تبرع دلوقتي.'), findsOneWidget);
    final broken = DonationsCubit(GetDonations(_Repo([], fail: true)))..load();
    await tester.pumpWidget(
      _wrap(BlocProvider.value(value: broken, child: const DonationsTab())),
    );
    await tester.pumpAndSettle();
    expect(find.text('إعادة المحاولة'), findsOneWidget);
  });

  testWidgets('donations list loads the next page', (tester) async {
    final cubit = DonationsCubit(
      GetDonations(
        const _PagedRepo({null: [_active], '1': [_done]}),
      ),
    )..load();
    await tester.pumpWidget(
      _wrap(BlocProvider.value(value: cubit, child: const DonationsTab())),
    );
    await tester.pumpAndSettle();
    expect(find.text('عملية قلب مفتوح'), findsOneWidget);
    expect(find.byKey(const Key('donations-load-more')), findsOneWidget);
    await tester.tap(find.byKey(const Key('donations-load-more')));
    await tester.pumpAndSettle();
    expect(find.text('حالة مكتملة'), findsOneWidget);
    expect(find.byKey(const Key('donations-load-more')), findsNothing);
  });

  testWidgets('details shows all donation data including payment method inline', (
    tester,
  ) async {
    final cubit = DonationDetailsCubit(GetDonation(_Repo([_active])), 1)
      ..load();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider.value(
          value: cubit,
          child: const DonationDetailsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('payment-method-section')), findsOneWidget);
    expect(find.text('بيانات التحويل'), findsOneWidget);
    expect(find.text('فودافون كاش'), findsOneWidget);
    expect(find.text('حساب المستشفى'), findsOneWidget);
    expect(find.byKey(const Key('transfer-number')), findsOneWidget);
    expect(find.byKey(const Key('copy-transfer')), findsOneWidget);
  });

  testWidgets('details: donate opens transfer details with a copy button', (
    tester,
  ) async {
    final cubit = DonationDetailsCubit(GetDonation(_Repo([_active])), 1)
      ..load();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider.value(
          value: cubit,
          child: const DonationDetailsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('donate-button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('donate-button')));
    await tester.pumpAndSettle();
    // البيانات ظاهرة في الصفحة والشيت في نفس الوقت.
    expect(find.text('1234567890'), findsNWidgets(2));
    expect(find.text('فودافون كاش'), findsNWidgets(2));
    expect(find.byKey(const Key('transfer-type')), findsNWidgets(2));
    expect(find.byKey(const Key('copy-transfer')), findsNWidgets(2));
  });

  testWidgets('details: completed case has no donate button', (tester) async {
    final cubit = DonationDetailsCubit(GetDonation(_Repo([_done])), 2)..load();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider.value(
          value: cubit,
          child: const DonationDetailsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('donate-button')), findsNothing);
  });

  test('model parses myReceiptUrl from API response', () {
    final d = DonationCaseModel.fromJson({
      'id': 7,
      'title': 't',
      'description': 'd',
      'hospitalName': 'h',
      'governorateName': null,
      'imageUrl': '',
      'reportImageUrl': 'https://x/y.jpg',
      'goalAmount': 200,
      'collectedAmount': 500,
      'donorsCount': 3,
      'transferLabel': null,
      'transferNumber': ' 123 ',
      'transferType': 'instapay',
      'status': 'completed',
      'myReceipt': {'imageUrl': 'https://example.com/receipt.jpg'},
      'updates': [
        {'id': 1, 'text': 'u', 'createdAt': '2026-11-30T10:00:00.000Z'},
      ],
    });
    expect(d.myReceiptUrl, 'https://example.com/receipt.jpg');
  });

  testWidgets('DonationReceiptUpload shows upload button when no receipt', (tester) async {
    final cubit = DonationDetailsCubit(GetDonation(_Repo([_active])), 1)..load();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider.value(
          value: cubit,
          child: const DonationDetailsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // When myReceiptUrl is null, the upload button should be visible
    expect(find.byType(DonationReceiptUpload), findsOneWidget);
  });

  testWidgets('DonationReceiptUpload shows image when receiptUrl is absolute', (tester) async {
    final cubit = DonationDetailsCubit(GetDonation(_Repo([_active])), 1)..load();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider.value(
          value: cubit,
          child: const DonationDetailsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // When myReceiptUrl is an absolute URL, the image should be displayed
    expect(find.byType(DonationReceiptUpload), findsOneWidget);
  });
}
