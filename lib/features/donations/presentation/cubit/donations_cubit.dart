import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/donation_case.dart';
import '../../domain/usecases/donations_usecases.dart';

enum DonationsStatus { loading, ready, failure }

class DonationsState extends Equatable {
  const DonationsState({
    this.status = DonationsStatus.loading,
    this.items = const [],
    this.nextBefore,
    this.loadingMore = false,
    this.loadMoreFailure,
    this.failure,
  });
  final DonationsStatus status;
  final List<DonationCase> items;
  final String? nextBefore;
  final bool loadingMore;
  final Failure? loadMoreFailure;
  final Failure? failure;
  @override
  List<Object?> get props => [
    status,
    items,
    nextBefore,
    loadingMore,
    loadMoreFailure,
    failure,
  ];
}

class DonationsCubit extends Cubit<DonationsState> {
  DonationsCubit(this._get) : super(const DonationsState());
  final GetDonations _get;
  int _generation = 0;

  Future<void> load() async {
    final generation = ++_generation;
    emit(const DonationsState());
    final result = await _get(null);
    if (isClosed || generation != _generation) return;
    result.fold(
      (f) => emit(DonationsState(status: DonationsStatus.failure, failure: f)),
      (page) => emit(
        DonationsState(
          status: DonationsStatus.ready,
          items: page.items,
          nextBefore: page.next,
        ),
      ),
    );
  }

  Future<void> loadMore() async {
    final before = state.nextBefore;
    if (state.status != DonationsStatus.ready ||
        state.loadingMore ||
        before == null) {
      return;
    }
    final generation = _generation;
    emit(
      DonationsState(
        status: DonationsStatus.ready,
        items: state.items,
        nextBefore: before,
        loadingMore: true,
        loadMoreFailure: state.loadMoreFailure,
      ),
    );
    final result = await _get(before);
    if (isClosed || generation != _generation) return;
    result.fold(
      (f) => emit(
        DonationsState(
          status: DonationsStatus.ready,
          items: state.items,
          nextBefore: before,
          loadMoreFailure: f,
        ),
      ),
      (page) {
        final seen = state.items.map((d) => d.id).toSet();
        emit(
          DonationsState(
            status: DonationsStatus.ready,
            items: [
              ...state.items,
              ...page.items.where((d) => !seen.contains(d.id)),
            ],
            nextBefore: page.next,
          ),
        );
      },
    );
  }
}
