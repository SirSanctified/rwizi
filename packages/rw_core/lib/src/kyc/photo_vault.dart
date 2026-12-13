import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';

import '../security/secret_store.dart';
import 'kyc_models.dart';

/// Keeps identity photos encrypted on the phone, and deletes them.
abstract interface class PhotoVault {
  /// Encrypts the photo at [plainPath] (from the camera or file picker),
  /// deletes that unencrypted original, and returns a reference.
  Future<PhotoRef> storeFile(String plainPath);

  /// Decrypts a stored photo, for the Review thumbnails.
  Future<List<int>> read(PhotoRef ref);

  Future<void> delete(PhotoRef ref);

  /// Deletes every stored photo: the start-up sweep for leftovers from an
  /// app that was killed mid-flow.
  Future<void> deleteAll();
}

/// AES-256-GCM, with the key in secure storage.
///
/// GCM both hides the photo and detects tampering: a changed file fails to
/// decrypt instead of producing a corrupt image. Each photo gets a fresh
/// random nonce, stored at the front of its file.
///
/// path_provider isn't on the allowed package list, so encrypted files go
/// beside the camera's own file (the app's private cache), and that folder is
/// remembered for the start-up sweep.
class AesGcmPhotoVault implements PhotoVault {
  AesGcmPhotoVault(this._store);

  final SecretStore _store;
  final AesGcm _aes = AesGcm.with256bits();

  static const String _keyName = 'kyc.photo_key';
  static const String _folderName = 'kyc.photo_folder';
  static const String _prefix = 'rwizi_';
  static const String _extension = '.rwenc';

  Future<SecretKey>? _key;

  /// Cached, so two photos saved at once can't create two different keys.
  Future<SecretKey> _secretKey() => _key ??= _loadOrCreateKey();

  Future<SecretKey> _loadOrCreateKey() async {
    final saved = await _store.read(_keyName);
    if (saved != null) return SecretKeyData(base64Decode(saved));
    final key = await _aes.newSecretKey();
    await _store.write(_keyName, base64Encode(await key.extractBytes()));
    return key;
  }

  @override
  Future<PhotoRef> storeFile(String plainPath) async {
    final plain = File(plainPath);
    try {
      final box = await _aes.encrypt(
        await plain.readAsBytes(),
        secretKey: await _secretKey(), // no nonce given: a random one is made
      );
      final folder = plain.parent.path;
      await _store.write(_folderName, folder);
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final path = '$folder/$_prefix$stamp$_extension';
      await File(path).writeAsBytes(box.concatenation(), flush: true);
      return PhotoRef(path);
    } finally {
      // Whatever happened, never leave the unencrypted original behind.
      if (await plain.exists()) await plain.delete();
    }
  }

  @override
  Future<List<int>> read(PhotoRef ref) async {
    final data = await File(ref.path).readAsBytes();
    final box = SecretBox.fromConcatenation(
      data,
      nonceLength: _aes.nonceLength,
      macLength: _aes.macAlgorithm.macLength,
    );
    // Throws SecretBoxAuthenticationError if the file was changed.
    return _aes.decrypt(box, secretKey: await _secretKey());
  }

  @override
  Future<void> delete(PhotoRef ref) async {
    final file = File(ref.path);
    if (await file.exists()) await file.delete();
  }

  @override
  Future<void> deleteAll() async {
    final folder = await _store.read(_folderName);
    if (folder == null) return;
    final directory = Directory(folder);
    if (!await directory.exists()) return;
    await for (final entity in directory.list()) {
      final name = entity.uri.pathSegments.last;
      if (entity is File &&
          name.startsWith(_prefix) &&
          name.endsWith(_extension)) {
        await entity.delete();
      }
    }
  }
}
