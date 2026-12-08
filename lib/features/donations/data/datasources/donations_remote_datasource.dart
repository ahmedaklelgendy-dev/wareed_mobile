import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../home_feed/domain/entities/home_data.dart';
import '../../domain/entities/donation_case.dart';
import '../models/donation_case_model.dart';

class DonationsRemoteDataSource {
  DonationsRemoteDataSource(this.api);
  final ApiClient api;

  Future<PagedList<DonationCase>> list(String lang, {String? before}) async {
    final j = await api.get(
      ApiConstants.donationCases,
      query: {
        'lang': lang,
        'limit': 20,
        ...PaginationInfo.queryForToken(before, 'before'),
      },
    );
    return PagedList(
      [
        for (final item in j['items'] as List<dynamic>)
          DonationCaseModel.fromJson(item as Json),
      ],
      PaginationInfo.resolveNext(j, j['nextBefore']?.toString()),
      pagination: PaginationInfo.fromJson(j['pagination']),
    );
  }

  Future<DonationCase> details(int id, String lang) async => DonationCaseModel
      .fromJson(await api.get(
        ApiConstants.donationCase(id),
        query: {'lang': lang},
      ));
}
