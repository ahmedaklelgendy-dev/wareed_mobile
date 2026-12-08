import 'package:equatable/equatable.dart';

import '../../../../core/network/pagination_info.dart';
import '../../../blood_request/domain/entities/blood_request.dart';

export '../../../../core/network/pagination_info.dart';
export '../../../community/domain/entities/community_post.dart';

class FeedQuery extends Equatable {
  const FeedQuery({
    this.filter = RequestFilter.all,
    this.governorateId,
    this.districtId,
  });
  final RequestFilter filter;
  final String? governorateId, districtId;
  @override
  List<Object?> get props => [filter, governorateId, districtId];
}

/// One page of a list plus the cursor/page token for the next page (null = no more).
class PagedList<T> extends Equatable {
  const PagedList(this.items, this.next, {this.pagination});
  final List<T> items;
  final String? next;
  final PaginationInfo? pagination;
  @override
  List<Object?> get props => [items, next, pagination];
}

class FeedPageParams extends Equatable {
  const FeedPageParams(this.query, {this.cursor});
  final FeedQuery query;
  final String? cursor;
  @override
  List<Object?> get props => [query, cursor];
}
