// Orchestrates the generation and hardware-backed storage of the master encryption
// key required for secure database persistence.
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_ce/hive.dart';

/// Stores the encryption key outside the app sandbox so Hive can reopen securely.
class SecureKeyVaultService {
  SecureKeyVaultService({
    FlutterSecureStorage? secureStorage,
  }) : _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(resetOnError: true),
            );

  final FlutterSecureStorage _secureStorage;

  static const String _encryptionKeyToken = 'secure_persistence_encryption_key';
  static const int _expectedKeyLength = 32;

  static final SecureKeyVaultService _instance = SecureKeyVaultService();

  // Deduplicates concurrent key reads/generations during startup.
  Future<List<int>>? _inFlightKeyFuture;

  /// Legacy static access delegating to the default instance.
  static Future<List<int>> getOrCreateEncryptionKey() =>
      _instance.getOrCreateKey();

  /// Logic for retrieving or generating a hardware-backed encryption key.
  Future<List<int>> getOrCreateKey() {
    final inFlight = _inFlightKeyFuture;
    if (inFlight != null) return inFlight;

    final future = _resolveOrCreateKey();
    _inFlightKeyFuture = future;
    return future.whenComplete(() => _inFlightKeyFuture = null);
  }

  Future<List<int>> _resolveOrCreateKey() async {
    final existingKey = await _tryReadValidKey();
    if (existingKey != null) return existingKey;

    return _generateAndStoreKeyWithRetry();
  }

  Future<List<int>?> _tryReadValidKey() async {
    try {
      final containsKey = await _secureStorage.containsKey(
        key: _encryptionKeyToken,
      );
      if (!containsKey) return null;

      final stringKey = await _secureStorage.read(key: _encryptionKeyToken);
      if (stringKey == null || stringKey.isEmpty) {
        debugPrint(
          'SecureKeyVault: Stored key is empty; regenerating fresh key.',
        );
        return null;
      }

      final decoded = base64Url.decode(stringKey);
      if (decoded.length != _expectedKeyLength) {
        debugPrint(
          'SecureKeyVault: Invalid key length (${decoded.length}); regenerating fresh key.',
        );
        return null;
      }

      return decoded;
    } on FormatException catch (e) {
      debugPrint(
        'SecureKeyVault: Malformed stored key ($e); regenerating fresh key.',
      );
      await _safeDeleteKey();
      return null;
    } catch (e) {
      debugPrint(
        'SecureKeyVault: Failed to read stored key ($e); resetting key entry.',
      );
      await _safeDeleteKey();
      return null;
    }
  }

  Future<List<int>> _generateAndStoreKeyWithRetry() async {
    final secureKey = Hive.generateSecureKey();
    final base64Key = base64Url.encode(secureKey);

    try {
      await _secureStorage.write(key: _encryptionKeyToken, value: base64Key);
    } catch (firstError) {
      debugPrint(
        'SecureKeyVault: Key write failed ($firstError); deleting and retrying once.',
      );
      await _safeDeleteKey();
      try {
        await _secureStorage.write(key: _encryptionKeyToken, value: base64Key);
      } catch (retryError) {
        debugPrint(
          'SecureKeyVault CRITICAL Error: Hardware key derivation failed! $retryError',
        );
        rethrow;
      }
    }

    debugPrint(
      'SecureKeyVault: New hardware-backed key generated and stored.',
    );
    return secureKey;
  }

  Future<void> _safeDeleteKey() async {
    try {
      await _secureStorage.delete(key: _encryptionKeyToken);
    } catch (e) {
      debugPrint('SecureKeyVault: Failed to delete broken key entry: $e');
    }
  }
}
