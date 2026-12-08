import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/usecases/notifications_usecases.dart';

class NotificationsState extends Equatable {
  const NotificationsState({
    this.loading = true,
    this.items = const [],
    this.unreadCount = 0,
    this.nextBefore,
    this.nextPage,
    this.failure,
    this.loadingMore = false,
    this.moreFailure,
  });
  final bool loading;
  final List<AppNotification> items;
  final int unreadCount;
  final int? nextBefore;
  final int? nextPage;
  final Failure? failure;
  final bool loadingMore;
  final Failure? moreFailure;
  bool get hasMore => nextPage != null || nextBefore != null;
  @override
  List<Object?> get props => [
    loading,
    items,
    unreadCount,
    nextBefore,
    nextPage,
    failure,
    loadingMore,
    moreFailure,
  ];
}

class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit(this._get, this._mark) : super(const NotificationsState());
  final GetNotifications _get;
  final MarkNotificationsRead _mark;
  int _generation = 0;

  Future<void> load() async {
    final generation = ++_generation;
    emit(const NotificationsState());
    final r = await _get(null);
    if (isClosed || generation != _generation) return;
    r.fold(
      (f) => emit(NotificationsState(loading: false, failure: f)),
      (p) => emit(
        NotificationsState(
          loading: false,
          items: p.items,
          unreadCount: p.unreadCount,
          nextBefore: p.nextBefore,
          nextPage: p.nextPage,
        ),
      ),
    );
  }

  Future<void> loadMore() async {
    final before = state.nextBefore;
    final page = state.nextPage;
    if (state.loading || state.loadingMore || !state.hasMore) return;
    final generation = _generation;
    emit(
      NotificationsState(
        loading: false,
        items: state.items,
        unreadCount: state.unreadCount,
        nextBefore: before,
        nextPage: page,
        loadingMore: true,
      ),
    );
    final result = await _get(before, page: page);
    if (isClosed || generation != _generation) return;
    result.fold(
      (failure) => emit(
        NotificationsState(
          loading: false,
          items: state.items,
          unreadCount: state.unreadCount,
          nextBefore: before,
          nextPage: page,
          moreFailure: failure,
        ),
      ),
      (next) {
        final existing = state.items.map((item) => item.id).toSet();
        emit(
          NotificationsState(
            loading: false,
            items: [
              ...state.items,
              ...next.items.where((item) => !existing.contains(item.id)),
            ],
            unreadCount: state.unreadCount,
            nextBefore: next.nextBefore,
            nextPage: next.nextPage,
          ),
        );
      },
    );
  }

  Future<void> markRead(AppNotification n) async {
    if (n.read) return;
    emit(
      NotificationsState(
        loading: false,
        items: [for (final i in state.items) i.id == n.id ? i.asRead() : i],
        unreadCount: (state.unreadCount - 1).clamp(0, 1 << 30),
        nextBefore: state.nextBefore,
        nextPage: state.nextPage,
        loadingMore: state.loadingMore,
        moreFailure: state.moreFailure,
      ),
    );
    await _mark([n.id]);
  }

  Future<void> markAllRead() async {
    final r = await _mark(null);
    if (isClosed || r.isLeft()) return;
    emit(
      NotificationsState(
        loading: false,
        items: [for (final i in state.items) i.asRead()],
        nextBefore: state.nextBefore,
        nextPage: state.nextPage,
        loadingMore: state.loadingMore,
        moreFailure: state.moreFailure,
      ),
    );
  }
}
