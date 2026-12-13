import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rw_core/rw_core.dart';

import 'kyc_flow_state.dart';

/// The identity check's shared state, from choosing a document to
/// submitting. Created by KycFlow, so it lives exactly as long as the flow,
/// and closing it deletes any photos not yet submitted.
///
/// A Cubit: the steps make plain method calls. "Ignore if busy" (droppable)
/// is done with status guards, since cubits have no transformers.
class KycFlowCubit extends Cubit<KycFlowState> {
  KycFlowCubit({
    required KycEntry entry,
    required KycRepository kyc,
    required PhotoVault vault,
  }) : _kyc = kyc,
       _vault = vault,
       super(KycFlowState(entry: entry));

  final KycRepository _kyc;
  final PhotoVault _vault;

  void chooseDocument(DocumentType type) {
    if (type == state.documentType) return;
    // Photos of the previous document no longer fit.
    unawaited(_deletePhotos(state.photos));
    emit(
      state.copyWith(
        documentType: () => type,
        front: () => null,
        back: () => null,
      ),
    );
  }

  /// [plainPath] is the camera's (or file picker's) unencrypted file. The
  /// vault encrypts it and deletes the original.
  Future<void> photoCaptured(PhotoSide side, String plainPath) async {
    if (state.isSavingPhoto) return; // droppable: a double tap saves once
    emit(state.copyWith(isSavingPhoto: true, photoSaveFailed: false));

    final PhotoRef ref;
    try {
      ref = await _vault.storeFile(plainPath);
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
      if (!isClosed) {
        emit(state.copyWith(isSavingPhoto: false, photoSaveFailed: true));
      }
      return;
    }

    // The flow closed while saving: close() didn't know about this photo,
    // so delete it here or it would be left behind.
    if (isClosed) {
      await _vault.delete(ref);
      return;
    }

    final replaced = side == PhotoSide.front ? state.front : state.back;
    if (replaced != null) unawaited(_vault.delete(replaced));
    emit(
      side == PhotoSide.front
          ? state.copyWith(front: () => ref, isSavingPhoto: false)
          : state.copyWith(back: () => ref, isSavingPhoto: false),
    );
  }

  void retake(PhotoSide side) {
    final ref = side == PhotoSide.front ? state.front : state.back;
    if (ref == null) return;
    unawaited(_vault.delete(ref));
    emit(
      side == PhotoSide.front
          ? state.copyWith(front: () => null)
          : state.copyWith(back: () => null),
    );
  }

  void livenessFinished(LivenessResult result) {
    emit(state.copyWith(liveness: result));
  }

  Future<void> submit() async {
    if (!state.canSubmit) return; // also stops a double tap
    emit(state.copyWith(submit: SubmitStatus.submitting));

    final photos = state.photos;
    final SubmitResult result;
    try {
      result = await _kyc.submit(
        KycSubmission(
          documentType: state.documentType!,
          front: state.front!,
          back: state.back,
          livenessPassed: state.liveness == LivenessResult.passed,
        ),
      );
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
      if (!isClosed) emit(state.copyWith(submit: SubmitStatus.failed));
      return;
    }

    // Privacy rule: photos are deleted once submitted, even if the person
    // has already left the screen.
    if (result == SubmitResult.submitted) await _deletePhotos(photos);
    if (isClosed) return;

    emit(switch (result) {
      SubmitResult.submitted => state.copyWith(
        submit: SubmitStatus.submitted,
        front: () => null,
        back: () => null,
      ),
      SubmitResult.rejected => state.copyWith(submit: SubmitStatus.rejected),
      SubmitResult.offline => state.copyWith(submit: SubmitStatus.offline),
    });
  }

  /// The person chose to leave: delete the photos now, before the flow pops.
  Future<void> cancel() async {
    await _deletePhotos(state.photos);
    if (!isClosed) {
      emit(state.copyWith(front: () => null, back: () => null));
    }
  }

  Future<void> _deletePhotos(List<PhotoRef> refs) async {
    try {
      await Future.wait(refs.map(_vault.delete));
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
    }
  }

  @override
  Future<void> close() {
    // BlocProvider doesn't await close(), so this starts the deletion and it
    // finishes shortly after. The start-up sweep in main covers an app that
    // is killed before then.
    unawaited(_deletePhotos(state.photos));
    return super.close();
  }
}
