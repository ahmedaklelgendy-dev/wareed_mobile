import 'package:equatable/equatable.dart';

import '../../../blood_request/domain/entities/blood_request.dart';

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

/// One page of a list plus the cursor for the next page (null = no more).
class PagedList<T> extends Equatable {
  const PagedList(this.items, this.next);
  final List<T> items;
  final String? next;
  @override
  List<Object?> get props => [items, next];
}

class FeedPageParams extends Equatable {
  const FeedPageParams(this.query, {this.cursor});
  final FeedQuery query;
  final String? cursor;
  @override
  List<Object?> get props => [query, cursor];
}
