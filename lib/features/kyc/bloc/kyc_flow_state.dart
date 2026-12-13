import 'package:flutter/foundation.dart';
import 'package:rw_core/rw_core.dart';

/// Where the flow was opened from. Onboarding shows "Step 4 of 4" and the
/// progress bars; from Home, those would make no sense.
enum KycEntry { onboarding, home }

enum SubmitStatus { idle, submitting, submitted, rejected, offline, failed }

/// Everything the KYC steps share. Photo *references* only: the images stay
/// encrypted in the vault, out of memory and out of logs.
@immutable
class KycFlowState {
  const KycFlowState({
    required this.entry,
    this.documentType = DocumentType.passport,
    this.front,
    this.back,
    this.liveness = LivenessResult.notStarted,
    this.submit = SubmitStatus.idle,
    this.isSavingPhoto = false,
    this.photoSaveFailed = false,
  });

  final KycEntry entry;
  final DocumentType documentType;
  final KycPhoto? front;
  final KycPhoto? back;
  final LivenessResult liveness;
  final SubmitStatus submit;
  final bool isSavingPhoto;
  final bool photoSaveFailed;

  /// The side the screen asks for next; null once every photo is in.
  /// After a Retake, it's the side that was cleared.
  PhotoSide? get nextSide {
    if (front == null) return PhotoSide.front;
    if (documentType.needsBack && back == null) return PhotoSide.back;
    return null;
  }

  bool get photosComplete => nextSide == null;

  bool get canSubmit =>
      photosComplete &&
      liveness == LivenessResult.passed &&
      submit != SubmitStatus.submitting &&
      submit != SubmitStatus.submitted;

  /// The stored photos, for deleting.
  List<KycPhoto> get photos => [?front, ?back];

  /// Nullable fields take a function, so copyWith can tell "leave it" (no
  /// argument) from "clear it" (`front: () => null`).
  KycFlowState copyWith({
    DocumentType? documentType,
    KycPhoto? Function()? front,
    KycPhoto? Function()? back,
    LivenessResult? liveness,
    SubmitStatus? submit,
    bool? isSavingPhoto,
    bool? photoSaveFailed,
  }) {
    return KycFlowState(
      entry: entry,
      documentType: documentType ?? this.documentType,
      front: front != null ? front() : this.front,
      back: back != null ? back() : this.back,
      liveness: liveness ?? this.liveness,
      submit: submit ?? this.submit,
      isSavingPhoto: isSavingPhoto ?? this.isSavingPhoto,
      photoSaveFailed: photoSaveFailed ?? this.photoSaveFailed,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is KycFlowState &&
      other.entry == entry &&
      other.documentType == documentType &&
      other.front == front &&
      other.back == back &&
      other.liveness == liveness &&
      other.submit == submit &&
      other.isSavingPhoto == isSavingPhoto &&
      other.photoSaveFailed == photoSaveFailed;

  @override
  int get hashCode => Object.hash(
    entry,
    documentType,
    front,
    back,
    liveness,
    submit,
    isSavingPhoto,
    photoSaveFailed,
  );

  @override
  String toString() =>
      'KycFlowState($entry, $documentType, front: ${front != null}, '
      'back: ${back != null}, $liveness, $submit)';
}
