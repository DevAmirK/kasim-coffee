import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PhotoDiaryEntry {
  const PhotoDiaryEntry({
    required this.photo,
    required this.caption,
    required this.timestamp,
    required this.latitude,
    required this.longitude,
    required this.altitude,
    required this.accuracy,
  });

  factory PhotoDiaryEntry.fromJson(Map<String, dynamic> json) =>
      PhotoDiaryEntry(
        photo: json['photo'] as String,
        caption: json['caption'] as String,
        timestamp: DateTime.parse(json['timestamp'] as String),
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        altitude: (json['altitude'] as num).toDouble(),
        accuracy: (json['accuracy'] as num).toDouble(),
      );

  final String photo;
  final String caption;
  final DateTime timestamp;
  final double latitude;
  final double longitude;
  final double altitude;
  final double accuracy;

  Map<String, dynamic> toJson() => {
    'photo': photo,
    'caption': caption,
    'timestamp': timestamp.toUtc().toIso8601String(),
    'latitude': latitude,
    'longitude': longitude,
    'altitude': altitude,
    'accuracy': accuracy,
  };
}

class PhotoDiaryStore {
  PhotoDiaryStore._(this._directory, this._preferences, this._key);

  static const _pendingPickerKey = 'photo_diary_pending_picker';

  static Future<PhotoDiaryStore> open(String email) async {
    final documents = await getApplicationDocumentsDirectory();
    final directory = Directory.fromUri(documents.uri.resolve('photo_diary/'));
    await directory.create(recursive: true);
    return PhotoDiaryStore._(
      directory,
      await SharedPreferences.getInstance(),
      'photo_diary:${email.trim().toLowerCase()}',
    );
  }

  final Directory _directory;
  final SharedPreferences _preferences;
  final String _key;

  File photoFile(String name) => File.fromUri(_directory.uri.resolve(name));

  Future<bool> hasPendingPicker() async {
    await _preferences.reload();
    return _preferences.getString(_pendingPickerKey) == _key;
  }

  Future<void> setPickerPending(bool pending) async {
    final saved = pending
        ? await _preferences.setString(_pendingPickerKey, _key)
        : await _preferences.remove(_pendingPickerKey);
    if (!saved) throw FileSystemException('Could not update picker state');
  }

  List<PhotoDiaryEntry> load() => (_preferences.getStringList(_key) ?? [])
      .map(
        (entry) =>
            PhotoDiaryEntry.fromJson(jsonDecode(entry) as Map<String, dynamic>),
      )
      .toList();

  Future<List<PhotoDiaryEntry>> save(
    String source,
    PhotoDiaryEntry entry,
  ) async {
    await _preferences.reload();
    final entries = [entry, ...load()];
    final destination = photoFile(entry.photo);
    try {
      await File(source).copy(destination.path);
      final saved = await _preferences.setStringList(
        _key,
        entries.map((entry) => jsonEncode(entry.toJson())).toList(),
      );
      if (!saved) throw FileSystemException('Could not save diary metadata');
      return entries;
    } catch (_) {
      await _preferences.reload();
      if (await destination.exists()) await destination.delete();
      rethrow;
    }
  }

  static String photoName() =>
      '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';
}
