import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../data/models/recent_donor_ticker_item.dart';

class DonorTickerState {
  const DonorTickerState({
    this.items = const [],
    this.dismissed = false,
  });

  final List<RecentDonorTickerItem> items;
  final bool dismissed;

  bool get isVisible => !dismissed && items.isNotEmpty;

  DonorTickerState copyWith({
    List<RecentDonorTickerItem>? items,
    bool? dismissed,
  }) => DonorTickerState(
    items: items ?? this.items,
    dismissed: dismissed ?? this.dismissed,
  );
}

/// Fetches and caches recent privacy-safe donor ticker items for the bottom bar.
class DonorTickerCubit extends Cubit<DonorTickerState> {
  DonorTickerCubit(this._api) : super(const DonorTickerState());

  final ApiClient _api;
  bool _loading = false;

  Future<void> load() async {
    if (_loading || state.dismissed || isClosed) return;
    _loading = true;
    try {
      final json = await _api.get(ApiConstants.recentDonationsTicker);
      if (isClosed) return;
      if (json['enabled'] == false) {
        emit(state.copyWith(items: const []));
        return;
      }
      final rawItems = json['items'];
      if (rawItems is List) {
        final parsed = rawItems
            .whereType<Map>()
            .map(
              (entry) => RecentDonorTickerItem.fromJson(
                Map<String, dynamic>.from(entry),
              ),
            )
            .toList(growable: false);
        emit(state.copyWith(items: parsed));
      }
    } catch (_) {
      // Silently ignore ticker fetch failures so the bar never disrupts UX.
    } finally {
      _loading = false;
    }
  }

  void dismiss() {
    if (isClosed) return;
    emit(state.copyWith(dismissed: true));
  }

  void reset() {
    if (isClosed) return;
    emit(const DonorTickerState());
  }
}
