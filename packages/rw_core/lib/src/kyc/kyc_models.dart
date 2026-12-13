/// The plain values the identity check is made of. No Flutter, no storage:
/// just the vocabulary shared by the repository, the vault and the app.
library;

/// The documents Rwizi accepts.
enum DocumentType {
  passport(needsBack: false),
  nationalId(needsBack: true),
  drivingLicence(needsBack: true);

  const DocumentType({required this.needsBack});

  /// A passport is one photo page; cards have two sides.
  final bool needsBack;
}

enum PhotoSide { front, back }

/// Where the person's identity check stands. Shown on Home and Profile.
enum IdentityStatus { notStarted, inReview, verified, rejected }

enum LivenessResult { notStarted, passed, failed }

/// What submitting can lead to. Values, not exceptions: each is a normal
/// outcome the screens must handle.
enum SubmitResult { submitted, rejected, offline }

/// A pointer to one encrypted photo kept by a PhotoVault.
///
/// An extension type: a plain String at runtime, but the compiler won't let
/// any other string be passed where a photo reference is expected.
extension type const PhotoRef(String path) {}

/// Everything sent for review.
class KycSubmission {
  const KycSubmission({
    required this.documentType,
    required this.front,
    required this.livenessPassed,
    this.back,
  });

  final DocumentType documentType;
  final PhotoRef front;
  final PhotoRef? back;
  final bool livenessPassed;
}
