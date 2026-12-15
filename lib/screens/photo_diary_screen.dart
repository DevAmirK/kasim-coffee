import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/photo_diary_store.dart';

class PhotoDiaryScreen extends StatefulWidget {
  const PhotoDiaryScreen({super.key, required this.email});

  final String email;

  @override
  State<PhotoDiaryScreen> createState() => _PhotoDiaryScreenState();
}

class _PhotoDiaryScreenState extends State<PhotoDiaryScreen> {
  final _picker = ImagePicker();
  final _caption = TextEditingController();
  PhotoDiaryStore? _store;
  List<PhotoDiaryEntry> _entries = [];
  XFile? _photo;
  DateTime? _timestamp;
  Position? _position;
  bool _loadingDiary = true;
  bool _picking = false;
  bool _locating = false;
  bool _saving = false;

  bool get _busy => _picking || _locating || _saving;

  @override
  void initState() {
    super.initState();
    _loadDiary();
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _loadDiary() async {
    try {
      final store = await PhotoDiaryStore.open(widget.email);
      final entries = store.load();
      if (!mounted) return;
      setState(() {
        _store = store;
        _entries = entries;
      });
      if (Platform.isAndroid && await store.hasPendingPicker()) {
        try {
          final response = await _picker.retrieveLostData();
          final files = response.files;
          if (!mounted) return;
          if (files != null && files.isNotEmpty) {
            _setPhoto(files.first);
          } else if (response.exception != null) {
            _message('Could not recover the selected photo.');
          }
        } finally {
          await store.setPickerPending(false);
        }
      }
    } on Exception {
      _message('Could not load the photo diary.');
    } finally {
      if (mounted) setState(() => _loadingDiary = false);
    }
  }

  void _message(String message, {SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message), action: action));
  }

  void _permissionSettings(String message) {
    _message(
      message,
      action: SnackBarAction(label: 'Settings', onPressed: openAppSettings),
    );
  }

  void _setPhoto(XFile photo) {
    setState(() {
      _photo = photo;
      _timestamp = DateTime.now();
      _position = null;
    });
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final store = _store;
    if (_busy || store == null) return;
    setState(() => _picking = true);
    try {
      if (source == ImageSource.camera) {
        final permission = await Permission.camera.request();
        if (!permission.isGranted) {
          if (permission.isPermanentlyDenied) {
            _permissionSettings('Allow camera access in app settings.');
          } else if (permission.isRestricted) {
            _message('This device restricts access to the camera.');
          } else {
            _message('Camera permission is required to take a photo.');
          }
          return;
        }
      }
      if (!mounted) return;
      if (Platform.isAndroid) await store.setPickerPending(true);
      try {
        if (!mounted) return;
        final photo = await _picker.pickImage(
          source: source,
          imageQuality: 80,
          maxWidth: 1080,
          requestFullMetadata: false,
        );
        if (mounted && photo != null) _setPhoto(photo);
      } finally {
        if (Platform.isAndroid) await store.setPickerPending(false);
      }
    } on PlatformException catch (error) {
      switch (error.code) {
        case 'camera_access_denied':
        case 'photo_access_denied':
          _permissionSettings('Allow photo or camera access in app settings.');
        case 'camera_access_restricted':
        case 'photo_access_restricted':
          _message('This device restricts access to the camera or photos.');
        default:
          _message('Could not open the camera or photo library.');
      }
    } on Exception {
      _message('Could not select a photo.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _locationSettings() {
    _message(
      'Turn on location services to get your GPS coordinates.',
      action: SnackBarAction(
        label: 'Settings',
        onPressed: Geolocator.openLocationSettings,
      ),
    );
  }

  Future<void> _fetchLocation() async {
    if (_busy) return;
    setState(() {
      _locating = true;
      _position = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _locationSettings();
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (!mounted) return;
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!mounted) return;
      if (permission == LocationPermission.deniedForever) {
        _permissionSettings('Allow location access in app settings.');
        return;
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        _message('Location permission is required to geotag a photo.');
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 30),
        ),
      );
      if (mounted) setState(() => _position = position);
    } on LocationServiceDisabledException {
      _locationSettings();
    } on TimeoutException {
      _message('GPS timed out. Try again where the sky is visible.');
    } on Exception {
      _message('Could not get your current location. Try again.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _saveEntry() async {
    final photo = _photo;
    final position = _position;
    final store = _store;
    final timestamp = _timestamp;
    final caption = _caption.text.trim();
    if (_busy ||
        photo == null ||
        position == null ||
        store == null ||
        timestamp == null) {
      return;
    }
    if (caption.isEmpty) {
      _message('Enter a caption for this entry.');
      return;
    }
    setState(() => _saving = true);
    FocusScope.of(context).unfocus();
    try {
      final entries = await store.save(
        photo.path,
        PhotoDiaryEntry(
          photo: PhotoDiaryStore.photoName(),
          caption: caption,
          timestamp: timestamp,
          latitude: position.latitude,
          longitude: position.longitude,
          altitude: position.altitude,
          accuracy: position.accuracy,
        ),
      );
      if (!mounted) return;
      _caption.clear();
      setState(() {
        _entries = entries;
        _photo = null;
        _position = null;
        _timestamp = null;
      });
      _message('Entry saved.');
    } on Exception {
      _message('Could not save this entry. Try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _formatTime(DateTime time) {
    final local = time.toLocal();
    final date = MaterialLocalizations.of(context).formatCompactDate(local);
    final clock = local.toIso8601String().substring(11, 19);
    return '$date $clock';
  }

  Widget _image(File? file, {int? cacheWidth}) => file == null
      ? const Center(child: Icon(Icons.photo_camera_outlined, size: 36))
      : Image.file(
          file,
          fit: BoxFit.cover,
          cacheWidth: cacheWidth,
          errorBuilder: (_, _, _) =>
              const Center(child: Icon(Icons.broken_image_outlined)),
        );

  @override
  Widget build(BuildContext context) {
    final store = _store;
    final position = _position;
    final timestamp = _timestamp;
    final photo = _photo;
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: const Text('Photo Diary')),
        body: SafeArea(
          child: _loadingDiary
              ? const Center(child: CircularProgressIndicator())
              : store == null
              ? Center(
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() => _loadingDiary = true);
                      _loadDiary();
                    },
                    child: const Text('Retry loading diary'),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: 1 + _entries.length,
                  itemBuilder: (context, index) {
                    if (index != 0) {
                      final entry = _entries[index - 1];
                      return Card(
                        child: ListTile(
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: SizedBox.square(
                              dimension: 48,
                              child: _image(
                                store.photoFile(entry.photo),
                                cacheWidth: 144,
                              ),
                            ),
                          ),
                          title: Text(entry.caption),
                          subtitle: Text(
                            '${entry.latitude.toStringAsFixed(6)}, '
                            '${entry.longitude.toStringAsFixed(6)}\n'
                            '${_formatTime(entry.timestamp)}',
                          ),
                          isThreeLine: true,
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: ColoredBox(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                            child: SizedBox(
                              height: 220,
                              child: _image(
                                photo == null ? null : File(photo.path),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => _pickPhoto(ImageSource.camera),
                              icon: const Icon(Icons.photo_camera_outlined),
                              label: const Text('Take Photo'),
                            ),
                            OutlinedButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => _pickPhoto(ImageSource.gallery),
                              icon: const Icon(Icons.photo_library_outlined),
                              label: const Text('Pick Gallery'),
                            ),
                          ],
                        ),
                        FilledButton.tonalIcon(
                          onPressed: _busy ? null : _fetchLocation,
                          icon: _locating
                              ? const SizedBox.square(
                                  dimension: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.my_location),
                          label: Text(
                            _locating ? 'Getting GPS location…' : 'Fetch GPS',
                          ),
                        ),
                        if (position != null)
                          Text(
                            'Latitude: ${position.latitude.toStringAsFixed(6)}°\n'
                            'Longitude: ${position.longitude.toStringAsFixed(6)}°\n'
                            'Altitude: ${position.altitude.toStringAsFixed(1)} m\n'
                            'Accuracy: ± ${position.accuracy.toStringAsFixed(1)} m',
                          ),
                        if (timestamp != null)
                          Text('Timestamp: ${_formatTime(timestamp)}'),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _caption,
                          enabled: !_saving,
                          maxLength: 160,
                          decoration: const InputDecoration(
                            labelText: 'Caption',
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: _busy || photo == null || position == null
                              ? null
                              : _saveEntry,
                          icon: const Icon(Icons.save_outlined),
                          label: Text(_saving ? 'Saving…' : 'Save to Diary'),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Diary Entries',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        if (_entries.isEmpty) const Text('No entries yet.'),
                      ],
                    );
                  },
                ),
        ),
      ),
    );
  }
}
