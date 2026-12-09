import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../blood_request/data/datasources/blood_request_remote_datasource.dart';
import '../../../blood_request/domain/entities/blood_request.dart';
import '../../../community/data/models/community_post_model.dart';
import '../../domain/entities/home_data.dart';

class FeedRemoteDataSource {
  FeedRemoteDataSource(this.api);
  final ApiClient api;

  Future<PagedList<BloodRequest>> feed(FeedQuery q, {String? cursor}) async {
    final trimmedSearch = q.search?.trim();
    final body = await api.get(
      ApiConstants.requests,
      query: {
        'filter': q.filter.api,
        'bloodType': q.bloodType,
        'urgency': q.urgency?.api,
        'search': (trimmedSearch != null && trimmedSearch.isNotEmpty)
            ? trimmedSearch
            : null,
        'governorateId': q.governorateId,
        'districtId': q.districtId,
        ...PaginationInfo.queryForToken(cursor, 'cursor'),
      },
    );
    return PagedList(
      BloodRequestRemoteDataSource.parseList(body),
      PaginationInfo.resolveNext(body, body['nextCursor'] as String?),
      pagination: PaginationInfo.fromJson(body['pagination']),
    );
  }

  Future<PagedList<CommunityPost>> posts({String? before}) async {
    final body = await api.get(
      ApiConstants.posts,
      query: PaginationInfo.queryForToken(before, 'before'),
    );
    final next = body['nextBefore'];
    return PagedList(
      [
        for (final p in body['items'] as List<dynamic>)
          communityPostFromJson(p as Json),
      ],
      PaginationInfo.resolveNext(body, next?.toString()),
      pagination: PaginationInfo.fromJson(body['pagination']),
    );
  }
}
