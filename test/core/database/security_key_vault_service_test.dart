import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notepad/core/database/security_key_vault_service.dart';

class FakeSecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> _data = {};
  int writeCount = 0;
  int deleteCount = 0;
  bool throwOnRead = false;
  int remainingWriteFailures = 0;
  Completer<void>? readDelay;

  @override
  Future<bool> containsKey({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (readDelay != null) {
      await readDelay!.future;
    }
    return _data.containsKey(key);
  }

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (throwOnRead) {
      throw PlatformException(
        code: 'BadPaddingException',
        message: 'Simulated Keystore mismatch after backup restore',
      );
    }
    return _data[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    writeCount++;
    if (remainingWriteFailures > 0) {
      remainingWriteFailures--;
      throw PlatformException(
        code: 'KeyStoreException',
        message: 'Simulated Keystore write failure',
      );
    }
    if (value != null) {
      _data[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    deleteCount++;
    _data.remove(key);
  }
}

void main() {
  late DebugPrintCallback originalDebugPrint;

  setUp(() {
    originalDebugPrint = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {};
  });

  tearDown(() {
    debugPrint = originalDebugPrint;
  });

  group('SecureKeyVaultService', () {
    const token = 'secure_persistence_encryption_key';

    test('getOrCreateKey generates a new key if none exists', () async {
      final storage = FakeSecureStorage();
      final service = SecureKeyVaultService(secureStorage: storage);

      final key = await service.getOrCreateKey();

      // Hive AES-256 keys are 32 bytes (256 bits)
      expect(key, hasLength(32));
      expect(await storage.containsKey(key: token), isTrue);
    });

    test('getOrCreateKey reuses existing key if present', () async {
      final storage = FakeSecureStorage();
      final originalKey = List<int>.generate(32, (i) => i);
      final base64Key = base64Url.encode(originalKey);
      await storage.write(key: token, value: base64Key);

      final service = SecureKeyVaultService(secureStorage: storage);
      final retrievedKey = await service.getOrCreateKey();

      expect(retrievedKey, originalKey);
    });

    test('recovers from PlatformException on read by resetting key', () async {
      final storage = FakeSecureStorage();
      await storage.write(key: token, value: 'stale-encrypted-entry');
      storage.throwOnRead = true;

      final service = SecureKeyVaultService(secureStorage: storage);
      final key = await service.getOrCreateKey();

      expect(key, hasLength(32));
      expect(storage.deleteCount, 1);
      expect(storage.writeCount, 2);
    });

    test('regenerates key when stored value is empty', () async {
      final storage = FakeSecureStorage();
      await storage.write(key: token, value: '');

      final service = SecureKeyVaultService(secureStorage: storage);
      final key = await service.getOrCreateKey();

      expect(key, hasLength(32));
      expect(storage.writeCount, 2);
    });

    test('regenerates key when stored value is malformed base64', () async {
      final storage = FakeSecureStorage();
      await storage.write(key: token, value: '!!!not-valid-base64!!!');

      final service = SecureKeyVaultService(secureStorage: storage);
      final key = await service.getOrCreateKey();

      expect(key, hasLength(32));
      expect(storage.deleteCount, 1);
      expect(storage.writeCount, 2);
    });

    test('regenerates key when decoded key is not 32 bytes', () async {
      final storage = FakeSecureStorage();
      await storage.write(
        key: token,
        value: base64Url.encode(List<int>.generate(16, (i) => i)),
      );

      final service = SecureKeyVaultService(secureStorage: storage);
      final key = await service.getOrCreateKey();

      expect(key, hasLength(32));
      expect(storage.writeCount, 2);
    });

    test('retries write once after deleting entry on transient write error',
        () async {
      final storage = FakeSecureStorage()..remainingWriteFailures = 1;
      final service = SecureKeyVaultService(secureStorage: storage);

      final key = await service.getOrCreateKey();

      expect(key, hasLength(32));
      expect(storage.deleteCount, 1);
      expect(storage.writeCount, 2);
    });

    test('rethrows when key write fails even after retry', () async {
      final storage = FakeSecureStorage()..remainingWriteFailures = 2;
      final service = SecureKeyVaultService(secureStorage: storage);

      await expectLater(
        () => service.getOrCreateKey(),
        throwsA(isA<PlatformException>()),
      );
      expect(storage.deleteCount, 1);
      expect(storage.writeCount, 2);
    });

    test('deduplicates concurrent getOrCreateKey calls on first boot',
        () async {
      final storage = FakeSecureStorage()..readDelay = Completer<void>();
      final service = SecureKeyVaultService(secureStorage: storage);

      final futureA = service.getOrCreateKey();
      final futureB = service.getOrCreateKey();

      storage.readDelay!.complete();
      final results = await Future.wait([futureA, futureB]);

      expect(results[0], equals(results[1]));
      expect(results[0], hasLength(32));
      expect(storage.writeCount, 1);
    });
  });
}
