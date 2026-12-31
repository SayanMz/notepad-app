import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';
import 'package:notepad/core/database/app_data.dart';
import 'package:notepad/core/database/security_key_vault_service.dart';

abstract class StorageServiceApi {
  Future<void> initializeEncryptedStorage();
  Future<void> performMaintenance();
  Future<String> exportNotesToJSON(List<NotesSection> notes);
  Future<List<NotesSection>> importNotesFromJSON(String jsonString);
  List<NotesSection> loadAllNotes();
  NotesSection? getNoteById(String id);
  Future<void> saveNote(NotesSection note);
  Future<void> saveNotesBulk(Map<String, NotesSection> notes);
  Future<void> deleteNote(String id);
  Future<void> deleteNotesBulk(Set<String> ids);
  Future<void> clearAllNotes();
  AppSettings loadSettings();
  Future<void> saveSettings(AppSettings settings);
}

// Orchestrates persistent local data storage using encrypted Hive boxes,
// providing unified CRUD operations, maintenance, and backup utilities.
class StorageService {
  static StorageServiceApi to = _StorageServiceImpl();

  @visibleForTesting
  static StorageServiceApi createForTesting({
    Future<List<int>> Function()? keyProvider,
  }) =>
      _StorageServiceImpl(keyProvider: keyProvider);

  static Future<void> initializeEncryptedStorage() =>
      to.initializeEncryptedStorage();

  static Future<void> performMaintenance() => to.performMaintenance();

  static Future<String> exportNotesToJSON(List<NotesSection> notes) =>
      to.exportNotesToJSON(notes);

  static Future<List<NotesSection>> importNotesFromJSON(String jsonString) =>
      to.importNotesFromJSON(jsonString);

  static List<NotesSection> loadAllNotes() => to.loadAllNotes();

  static NotesSection? getNoteById(String id) => to.getNoteById(id);

  static Future<void> saveNote(NotesSection note) => to.saveNote(note);

  static Future<void> saveNotesBulk(Map<String, NotesSection> notes) =>
      to.saveNotesBulk(notes);

  static Future<void> deleteNote(String id) => to.deleteNote(id);

  static Future<void> deleteNotesBulk(Set<String> ids) =>
      to.deleteNotesBulk(ids);

  static Future<void> clearAllNotes() => to.clearAllNotes();

  static AppSettings loadSettings() => to.loadSettings();

  static Future<void> saveSettings(AppSettings settings) =>
      to.saveSettings(settings);
}

class _StorageServiceImpl implements StorageServiceApi {
  _StorageServiceImpl({
    Future<List<int>> Function()? keyProvider,
  }) : _keyProvider =
           keyProvider ?? SecureKeyVaultService.getOrCreateEncryptionKey;

  final Future<List<int>> Function() _keyProvider;

  static const int _backupSchemaVersion = 1;
  static const String _notesBoxName = 'notes_box';
  static const String _settingsBoxName = 'settings_box';
  static const String _settingsKey = 'current_settings';

  // Deduplicates concurrent initialization calls during app startup.
  Future<void>? _initFuture;

  bool get _isNotesBoxOpen => Hive.isBoxOpen(_notesBoxName);
  bool get _isSettingsBoxOpen => Hive.isBoxOpen(_settingsBoxName);

  Box<NotesSection> get _notesBox => Hive.box<NotesSection>(_notesBoxName);
  Box<AppSettings> get _settingsBox => Hive.box<AppSettings>(_settingsBoxName);

  /// Opens both boxes with the same encryption key so reads stay consistent across launches.
  @override
  Future<void> initializeEncryptedStorage() {
    if (_isNotesBoxOpen && _isSettingsBoxOpen) return Future.value();

    final inFlight = _initFuture;
    if (inFlight != null) return inFlight;

    final future = _doInitializeEncryptedStorage();
    _initFuture = future;
    return future.whenComplete(() => _initFuture = null);
  }

  Future<void> _doInitializeEncryptedStorage() async {
    try {
      if (!Hive.isAdapterRegistered(NotesSectionAdapter().typeId)) {
        Hive.registerAdapter(NotesSectionAdapter());
      }
      if (!Hive.isAdapterRegistered(AppSettingsAdapter().typeId)) {
        Hive.registerAdapter(AppSettingsAdapter());
      }

      final List<int> encryptionKey = await _keyProvider();
      final cipher = HiveAesCipher(encryptionKey);

      final failedBoxes = await _tryOpenBoxes(cipher);
      if (failedBoxes.isNotEmpty) {
        debugPrint(
          'StorageService: Recovering unreadable Hive boxes: $failedBoxes',
        );
        await _recoverAndReopenBoxes(failedBoxes, cipher);
      }

      debugPrint(
        'StorageService: All Hive boxes securely mounted with AES-256 hardware encryption.',
      );
    } catch (e) {
      await _closeOpenBoxes();
      debugPrint('StorageService Critical Initialization Error: $e');
      rethrow;
    }
  }

  Future<List<String>> _tryOpenBoxes(HiveAesCipher cipher) async {
    final failedBoxes = <String>[];

    Future<void> openOne(String name) async {
      try {
        await _openBoxByName(name, cipher);
      } on HiveError catch (e) {
        debugPrint('StorageService: Failed to open $name: $e');
        failedBoxes.add(name);
      }
    }

    await Future.wait([
      openOne(_notesBoxName),
      openOne(_settingsBoxName),
    ]);
    return failedBoxes;
  }

  Future<void> _recoverAndReopenBoxes(
    List<String> failedBoxes,
    HiveAesCipher cipher,
  ) async {
    // Close any open handle for boxes we are about to wipe from disk.
    for (final name in failedBoxes) {
      await _closeBoxByName(name);
      await Hive.deleteBoxFromDisk(name);
    }

    // Reopen cleanly once; if this still fails, outer catch closes open boxes and rethrows.
    await Future.wait([
      for (final name in failedBoxes) _openBoxByName(name, cipher),
    ]);
  }

  Future<void> _openBoxByName(String name, HiveAesCipher cipher) {
    if (name == _notesBoxName) {
      return Hive.openBox<NotesSection>(name, encryptionCipher: cipher);
    }
    return Hive.openBox<AppSettings>(name, encryptionCipher: cipher);
  }

  Future<void> _closeBoxByName(String name) async {
    if (name == _notesBoxName && _isNotesBoxOpen) {
      await _notesBox.close();
    } else if (name == _settingsBoxName && _isSettingsBoxOpen) {
      await _settingsBox.close();
    }
  }

  Future<void> _closeOpenBoxes() async {
    await _closeBoxByName(_notesBoxName);
    await _closeBoxByName(_settingsBoxName);
  }

  @override
  Future<void> performMaintenance() async {
    if (!_isNotesBoxOpen) return;
    try {
      await _notesBox.compact();
      debugPrint('StorageService: Notes box compaction complete.');
    } catch (e) {
      debugPrint('StorageService Error (Maintenance): $e');
    }
  }

  static String _serializeNotesTask(List<NotesSection> notes) {
    try {
      return jsonEncode({
        'schemaVersion': _backupSchemaVersion,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'notes': notes.map((n) => n.toJson()).toList(),
      });
    } catch (e) {
      throw FormatException('Failed to serialize notes: $e');
    }
  }

  static List<NotesSection> _parseNotesTask(String jsonString) {
    try {
      final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
      final List<dynamic> jsonList = decoded['notes'] as List<dynamic>;

      return jsonList.map((json) => NotesSection.fromJson(json)).toList();
    } catch (e) {
      throw FormatException('Failed to parse backup JSON: $e');
    }
  }

  @override
  Future<String> exportNotesToJSON(List<NotesSection> notes) async {
    try {
      if (notes.length < 200) {
        return _serializeNotesTask(notes);
      } else {
        return await compute(_serializeNotesTask, notes);
      }
    } catch (e) {
      debugPrint('StorageService Isolate Error (Export): $e');
      rethrow;
    }
  }

  @override
  Future<List<NotesSection>> importNotesFromJSON(String jsonString) async {
    try {
      return await compute(_parseNotesTask, jsonString);
    } catch (e) {
      debugPrint('StorageService Isolate Error (Import): $e');
      rethrow;
    }
  }

  @override
  List<NotesSection> loadAllNotes() {
    if (!_isNotesBoxOpen) return [];
    try {
      return _notesBox.values.toList();
    } catch (e) {
      return [];
    }
  }

  @override
  NotesSection? getNoteById(String id) {
    if (!_isNotesBoxOpen) return null;
    try {
      return _notesBox.get(id);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<void> saveNote(NotesSection note) async {
    if (!_isNotesBoxOpen) return;
    try {
      await _notesBox.put(note.id, note);
    } catch (e) {
      debugPrint('StorageService Error (saveNote): ${note.id}. $e');
      rethrow;
    }
  }

  @override
  Future<void> saveNotesBulk(Map<String, NotesSection> notes) async {
    if (notes.isEmpty || !_isNotesBoxOpen) return;
    try {
      await _notesBox.putAll(notes);
    } catch (e) {
      debugPrint('StorageService Error (saveNotesBulk): $e');
      rethrow;
    }
  }

  @override
  Future<void> deleteNote(String id) async {
    if (!_isNotesBoxOpen) return;
    try {
      await _notesBox.delete(id);
    } catch (e) {
      debugPrint('StorageService Error (deleteNote): $id. $e');
      rethrow;
    }
  }

  @override
  Future<void> deleteNotesBulk(Set<String> ids) async {
    if (ids.isEmpty || !_isNotesBoxOpen) return;
    try {
      await _notesBox.deleteAll(ids);
    } catch (e) {
      debugPrint('StorageService Error (deleteNotesBulk): $e');
      rethrow;
    }
  }

  @override
  Future<void> clearAllNotes() async {
    if (!_isNotesBoxOpen) return;
    try {
      await _notesBox.clear();
      await _notesBox.compact();
    } catch (e) {
      debugPrint('StorageService Error (clearAllNotes): $e');
      rethrow;
    }
  }

  @override
  AppSettings loadSettings() {
    if (!_isSettingsBoxOpen) return const AppSettings();
    try {
      return _settingsBox.get(_settingsKey) ?? const AppSettings();
    } catch (e) {
      debugPrint('StorageService Error (loadSettings): $e');
      return const AppSettings();
    }
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {
    if (!_isSettingsBoxOpen) return;
    try {
      await _settingsBox.put(_settingsKey, settings);
    } catch (e) {
      debugPrint('StorageService Error (saveSettings): $e');
      rethrow;
    }
  }
}
