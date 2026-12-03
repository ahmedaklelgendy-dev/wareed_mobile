import '../../../../core/network/api_client.dart';
import '../../domain/entities/donation_case.dart';

abstract final class DonationCaseModel {
  static DonationCase fromJson(Json j) => DonationCase(
    id: j['id'] as int,
    title: j['title'] as String? ?? '',
    description: j['description'] as String? ?? '',
    hospitalName: j['hospitalName'] as String? ?? '',
    governorateName: j['governorateName'] as String?,
    imageUrl: _clean(j['imageUrl']),
    reportImageUrl: _clean(j['reportImageUrl']),
    goalAmount: (j['goalAmount'] as num?)?.toInt() ?? 0,
    collectedAmount: (j['collectedAmount'] as num?)?.toInt() ?? 0,
    donorsCount: (j['donorsCount'] as num?)?.toInt() ?? 0,
    transferLabel: _clean(j['transferLabel']),
    transferNumber: _clean(j['transferNumber']),
    transferType: _clean(j['transferType']),
    myReceiptUrl: _clean((j['myReceipt'] as Map?)?['imageUrl']),
    status: j['status'] == 'completed'
        ? DonationStatus.completed
        : DonationStatus.active,
    updates: [
      for (final u in (j['updates'] as List<dynamic>? ?? const []))
        DonationUpdate(
          id: (u as Json)['id'] as int,
          text: u['text'] as String? ?? '',
          createdAt: DateTime.parse(u['createdAt'] as String),
        ),
    ],
  );

  static String? _clean(Object? v) {
    final s = (v as String?)?.trim();
    return s == null || s.isEmpty ? null : s;
  }
}
