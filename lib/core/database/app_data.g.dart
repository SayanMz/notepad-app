// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_data.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class NotesSectionAdapter extends TypeAdapter<NotesSection> {
  @override
  final typeId = 0;

  @override
  NotesSection read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    dynamic field0,
        field1,
        field2,
        field3,
        field4,
        field5,
        field6,
        field7,
        field8,
        field9;
    for (var i = 0; i < numOfFields; i++) {
      switch (reader.readByte()) {
        case 0:
          field0 = reader.read();
        case 1:
          field1 = reader.read();
        case 2:
          field2 = reader.read();
        case 3:
          field3 = reader.read();
        case 4:
          field4 = reader.read();
        case 5:
          field5 = reader.read();
        case 6:
          field6 = reader.read();
        case 7:
          field7 = reader.read();
        case 8:
          field8 = reader.read();
        case 9:
          field9 = reader.read();
        default:
          reader.read();
      }
    }
    return NotesSection(
      id: field0 as String?,
      title: field1 as String,
      positionIndex: field8 == null ? 0 : (field8 as num).toInt(),
      updatedAt: field4 as DateTime?,
      content: field2 == null ? '' : field2 as String,
      richContent: field3 == null ? '' : field3 as String,
      isDeleted: field5 == null ? false : field5 as bool,
      isPinned: field6 == null ? false : field6 as bool,
      cardColorValue: field7 == null ? 0xFFFFFFFF : (field7 as num).toInt(),
    )..scrollOffset = (field9 as num).toDouble();
  }

  @override
  void write(BinaryWriter writer, NotesSection obj) {
    writer
      ..writeByte(10)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.content)
      ..writeByte(3)
      ..write(obj.richContent)
      ..writeByte(4)
      ..write(obj.updatedAt)
      ..writeByte(5)
      ..write(obj.isDeleted)
      ..writeByte(6)
      ..write(obj.isPinned)
      ..writeByte(7)
      ..write(obj.cardColorValue)
      ..writeByte(8)
      ..write(obj.positionIndex)
      ..writeByte(9)
      ..write(obj.scrollOffset);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NotesSectionAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class AppSettingsAdapter extends TypeAdapter<AppSettings> {
  @override
  final typeId = 1;

  @override
  AppSettings read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    dynamic field0, field1, field2, field3, field4, field5, field6;
    for (var i = 0; i < numOfFields; i++) {
      switch (reader.readByte()) {
        case 0:
          field0 = reader.read();
        case 1:
          field1 = reader.read();
        case 2:
          field2 = reader.read();
        case 3:
          field3 = reader.read();
        case 4:
          field4 = reader.read();
        case 5:
          field5 = reader.read();
        case 6:
          field6 = reader.read();
        default:
          reader.read();
      }
    }
    return AppSettings(
      isDarkMode: field0 == null ? false : field0 as bool,
      userName: field1 as String?,
      userEmail: field2 as String?,
      seedVersion: field4 == null ? 0 : (field4 as num).toInt(),
      lastMaintenanceDate: field5 as DateTime?,
      userAvatarBytes: field6 as Uint8List?,
      recentColorValues: field3 == null
          ? const [
              0xFFFFF59D,
              0xFFFFCC80,
              0xFFEF9A9A,
              0xFFCE93D8,
              0xFF90CAF9,
              0xFFA5D6A7,
              0xFFE0E0E0,
            ]
          : (field3 as List).cast<int>(),
    );
  }

  @override
  void write(BinaryWriter writer, AppSettings obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.isDarkMode)
      ..writeByte(1)
      ..write(obj.userName)
      ..writeByte(2)
      ..write(obj.userEmail)
      ..writeByte(3)
      ..write(obj.recentColorValues)
      ..writeByte(4)
      ..write(obj.seedVersion)
      ..writeByte(5)
      ..write(obj.lastMaintenanceDate)
      ..writeByte(6)
      ..write(obj.userAvatarBytes);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppSettingsAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
