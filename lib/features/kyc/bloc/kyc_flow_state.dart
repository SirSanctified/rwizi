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
    this.documentType,
    this.front,
    this.back,
    this.liveness = LivenessResult.notStarted,
    this.submit = SubmitStatus.idle,
    this.isSavingPhoto = false,
    this.photoSaveFailed = false,
  });

  final KycEntry entry;
  final DocumentType? documentType;
  final PhotoRef? front;
  final PhotoRef? back;
  final LivenessResult liveness;
  final SubmitStatus submit;
  final bool isSavingPhoto;
  final bool photoSaveFailed;

  /// Every photo the chosen document needs has been taken.
  bool get photosComplete {
    final type = documentType;
    if (type == null || front == null) return false;
    return !type.needsBack || back != null;
  }

  bool get canSubmit =>
      photosComplete &&
      liveness == LivenessResult.passed &&
      submit != SubmitStatus.submitting &&
      submit != SubmitStatus.submitted;

  /// The stored photos, for deleting.
  List<PhotoRef> get photos => [
    if (front case final f?) f,
    if (back case final b?) b,
  ];

  /// Nullable fields take a function, so copyWith can tell "leave it" (no
  /// argument) from "clear it" (`front: () => null`).
  KycFlowState copyWith({
    DocumentType? Function()? documentType,
    PhotoRef? Function()? front,
    PhotoRef? Function()? back,
    LivenessResult? liveness,
    SubmitStatus? submit,
    bool? isSavingPhoto,
    bool? photoSaveFailed,
  }) {
    return KycFlowState(
      entry: entry,
      documentType: documentType != null ? documentType() : this.documentType,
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
