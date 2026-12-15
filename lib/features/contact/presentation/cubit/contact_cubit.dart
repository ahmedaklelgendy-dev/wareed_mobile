import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../data/models/contact_message_item.dart';

class ContactState {
  const ContactState({
    this.items = const [],
    this.loading = false,
    this.submitting = false,
    this.error,
  });

  final List<ContactMessageItem> items;
  final bool loading;
  final bool submitting;
  final String? error;

  ContactState copyWith({
    List<ContactMessageItem>? items,
    bool? loading,
    bool? submitting,
    String? error,
    bool clearError = false,
  }) => ContactState(
    items: items ?? this.items,
    loading: loading ?? this.loading,
    submitting: submitting ?? this.submitting,
    error: clearError ? null : (error ?? this.error),
  );
}

class ContactCubit extends Cubit<ContactState> {
  ContactCubit(this._api) : super(const ContactState());

  final ApiClient _api;

  Future<void> loadMine() async {
    if (isClosed) return;
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final json = await _api.get(ApiConstants.myContactMessages);
      if (isClosed) return;
      final raw = json['items'];
      final parsed = raw is List
          ? raw
                .whereType<Map>()
                .map(
                  (e) =>
                      ContactMessageItem.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList(growable: false)
          : const <ContactMessageItem>[];
      emit(state.copyWith(items: parsed, loading: false));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  Future<bool> submit({
    required String name,
    String? email,
    String? phone,
    required String message,
    String? imageDataUrl,
  }) async {
    if (state.submitting || isClosed) return false;
    emit(state.copyWith(submitting: true, clearError: true));
    try {
      final payload = <String, dynamic>{
        'name': name.trim(),
        'message': message.trim(),
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        if (imageDataUrl != null && imageDataUrl.isNotEmpty)
          'imageDataUrl': imageDataUrl,
      };
      final json = await _api.post(ApiConstants.contact, body: payload);
      if (isClosed) return false;
      final created = ContactMessageItem.fromJson(json);
      emit(
        state.copyWith(
          submitting: false,
          items: [created, ...state.items],
        ),
      );
      return true;
    } catch (e) {
      if (isClosed) return false;
      emit(state.copyWith(submitting: false, error: e.toString()));
      return false;
    }
  }
}
