import 'package:core_network/core_network.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/models.dart';
import '../../../core/api/student_api.dart';

sealed class HomeEvent {
  const HomeEvent();
}

final class HomeStarted extends HomeEvent {
  const HomeStarted();
}

final class HomePromptDismissed extends HomeEvent {
  const HomePromptDismissed(this.id);
  final String id;
}

final class HomeConsentAnswered extends HomeEvent {
  const HomeConsentAnswered({required this.id, required this.yes});
  final String id;
  final bool yes;
}

class HomeState extends Equatable {
  const HomeState({
    this.loading = true,
    this.prompts = const [],
    this.consentRequests = const [],
    this.today,
    this.failure,
  });

  final bool loading;
  final List<PlacementPrompt> prompts;
  final List<ConsentRequest> consentRequests;

  /// Today's classes and the fee-hold flag; null for a Visitor or while the
  /// route is not open.
  final Today? today;
  final Failure? failure;

  HomeState copyWith({
    bool? loading,
    List<PlacementPrompt>? prompts,
    List<ConsentRequest>? consentRequests,
    Today? today,
    bool clearToday = false,
    Failure? failure,
    bool clearFailure = false,
  }) => HomeState(
    loading: loading ?? this.loading,
    prompts: prompts ?? this.prompts,
    consentRequests: consentRequests ?? this.consentRequests,
    today: clearToday ? null : (today ?? this.today),
    failure: clearFailure ? null : (failure ?? this.failure),
  );

  @override
  List<Object?> get props => [
    loading,
    prompts,
    consentRequests,
    today,
    failure,
  ];
}

/// The two in-app cards of Stage 1A (student_app #2, item 12): "You were
/// selected: upload your proof" and a company's consent question. The server
/// keeps both lists; the app answers and shows what the server returns.
class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc(this._api) : super(const HomeState()) {
    on<HomeStarted>(_onStarted);
    on<HomePromptDismissed>(_onDismiss);
    on<HomeConsentAnswered>(_onAnswer);
  }

  final StudentApi _api;

  static bool _isOff(Failure? failure) =>
      failure?.code == 'MODULE_OFF' || failure?.code == 'NOT_READY';

  Future<void> _onStarted(HomeEvent event, Emitter<HomeState> emit) async {
    emit(state.copyWith(loading: true, clearFailure: true));
    try {
      final today = await _api.today();
      final promptsResult = await _api.placementPromptsResult();
      final requestsResult = await _api.consentRequestsResult();
      final prompts = promptsResult.$1 ?? const <PlacementPrompt>[];
      final requests = requestsResult.$1 ?? const <ConsentRequest>[];
      // A switched-off cards module is not a Home failure: show the rest of
      // Home and no cards. Other refusals still show the normal error.
      final failure = _isOff(promptsResult.$2)
          ? (_isOff(requestsResult.$2) ? null : requestsResult.$2)
          : promptsResult.$2;
      emit(
        state.copyWith(
          loading: false,
          today: today,
          clearToday: today == null,
          prompts: prompts.where((p) => p.status == 'open').toList(),
          consentRequests: requests
              .where((r) => r.status == 'pending')
              .toList(),
          failure: failure,
          clearFailure: failure == null,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          loading: false,
          failure: const UnknownFailure(),
          clearToday: true,
        ),
      );
    }
  }

  Future<void> _onDismiss(
    HomePromptDismissed event,
    Emitter<HomeState> emit,
  ) async {
    final failure = await _api.dismissPlacementPromptResult(event.id);
    emit(
      state.copyWith(
        prompts: state.prompts.where((p) => p.id != event.id).toList(),
        failure: _isOff(failure) ? null : failure,
        clearFailure: _isOff(failure),
      ),
    );
  }

  Future<void> _onAnswer(
    HomeConsentAnswered event,
    Emitter<HomeState> emit,
  ) async {
    final failure = await _api.answerConsentRequestResult(
      id: event.id,
      yes: event.yes,
    );
    emit(
      state.copyWith(
        consentRequests: state.consentRequests
            .where((r) => r.id != event.id)
            .toList(),
        failure: _isOff(failure) ? null : failure,
        clearFailure: _isOff(failure),
      ),
    );
  }
}
