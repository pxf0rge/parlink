import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';

abstract class SharafAiState {}

class SharafAiInitial extends SharafAiState {}

class SharafAiGenerating extends SharafAiState {}

class SharafAiSuccess extends SharafAiState {
  final Map<String, dynamic> response;
  final Map<String, dynamic> result;
  final int draftId;

  SharafAiSuccess({
    required this.response,
    required this.result,
    required this.draftId,
  });
}

class SharafAiError extends SharafAiState {
  final String message;
  SharafAiError(this.message);
}

class SharafAiCubit extends Cubit<SharafAiState> {
  final SharafRepository _repository;

  SharafAiCubit(this._repository) : super(SharafAiInitial());

  Future<void> generateDraft({
    required String issueId,
    required int mode,
    required String topic,
    required String text,
  }) async {
    emit(SharafAiGenerating());
    try {
      final res = await _repository.generateAiPolicyDraft(
        issueId: issueId,
        mode: mode,
        topic: topic,
        text: text,
      );

      final resultData = (res['result'] is Map<String, dynamic>)
          ? (res['result'] as Map<String, dynamic>)
          : res;

      final draftId = res['draft_id'] is int ? (res['draft_id'] as int) : 0;

      emit(SharafAiSuccess(
        response: res,
        result: resultData,
        draftId: draftId,
      ));
    } catch (e) {
      emit(SharafAiError(e.toString()));
    }
  }

  void reset() {
    emit(SharafAiInitial());
  }
}
