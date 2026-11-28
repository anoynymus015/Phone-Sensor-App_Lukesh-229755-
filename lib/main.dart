import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SensorCacheApp());
}

class SensorCacheApp extends StatelessWidget {
  const SensorCacheApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SSW3401 Lab 1',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const CaptureGeoScreen(),
    );
  }
}

class CaptureGeoScreen extends StatefulWidget {
  const CaptureGeoScreen({super.key});

  @override
  State<CaptureGeoScreen> createState() => _CaptureGeoScreenState();
}

class _CaptureGeoScreenState extends State<CaptureGeoScreen> {
  static const String _keyImagePath = 'cached_image_path';
  static const String _keyLat = 'cached_latitude';
  static const String _keyLng = 'cached_longitude';
  static const String _keyTimestamp = 'cached_timestamp';

  final ImagePicker _picker = ImagePicker();

  String? _imagePath;
  double? _latitude;
  double? _longitude;
  String? _timestamp;
  String _statusMessage = 'Tap "Capture & Tag GPS" to take a picture.';
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    // Read saved notebook items as soon as the app opens
    _loadCachedData();
  }

  Future<void> _loadCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final savedPath = prefs.getString(_keyImagePath);
    final savedLat = prefs.getDouble(_keyLat);
    final savedLng = prefs.getDouble(_keyLng);
    final savedTime = prefs.getString(_keyTimestamp);

    if (!mounted) return;
    setState(() {
      if (savedPath != null && File(savedPath).existsSync()) {
        _imagePath = savedPath;
      }
      _latitude = savedLat;
      _longitude = savedLng;
      _timestamp = savedTime;
      if (_imagePath != null || (_latitude != null && _longitude != null)) {
        _statusMessage = 'Loaded saved photo and spot from phone memory!';
      }
    });
  }

  Future<void> _saveCachedData({
    required String imagePath,
    double? lat,
    double? lng,
    required String timestamp,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyImagePath, imagePath);
    if (lat != null && lng != null) {
      await prefs.setDouble(_keyLat, lat);
      await prefs.setDouble(_keyLng, lng);
    } else {
      await prefs.remove(_keyLat);
      await prefs.remove(_keyLng);
    }
    await prefs.setString(_keyTimestamp, timestamp);
  }

  Future<bool> _ensureCameraPermission() async {
    var status = await Permission.camera.status;
    if (status.isDenied) {
      status = await Permission.camera.request();
    }
    if (status.isPermanentlyDenied) {
      if (mounted) {
        setState(() {
          _statusMessage =
              'Camera permission is turned off in Settings. Please allow it there.';
        });
      }
      return false;
    }
    return status.isGranted;
  }

  // If the user says "No" to location, we do NOT crash! We just skip GPS.
  Future<Position?> _tryGetLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() {
            _statusMessage =
                'GPS is off. Photo saved without location coordinates.';
          });
        }
        return null;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() {
            _statusMessage =
                'Location permission was denied. Photo saved without GPS (no crash!).';
          });
        }
        return null;
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = 'Could not get GPS right now. Photo still saved!';
        });
      }
      return null;
    }
  }

  Future<void> _captureAndTagPhoto() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);

    try {
      final hasCamera = await _ensureCameraPermission();
      if (!hasCamera) return;

      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (photo == null) {
        if (mounted) {
          setState(() => _statusMessage = 'Photo capture was cancelled.');
        }
        return;
      }

      final position = await _tryGetLocation();
      final nowIso = DateTime.now().toIso8601String();

      await _saveCachedData(
        imagePath: photo.path,
        lat: position?.latitude,
        lng: position?.longitude,
        timestamp: nowIso,
      );

      if (!mounted) return;
      setState(() {
        _imagePath = photo.path;
        _latitude = position?.latitude;
        _longitude = position?.longitude;
        _timestamp = nowIso;
        if (position != null) {
          _statusMessage = 'Saved photo and GPS spot locally!';
        }
      });
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyImagePath);
    await prefs.remove(_keyLat);
    await prefs.remove(_keyLng);
    await prefs.remove(_keyTimestamp);

    if (!mounted) return;
    setState(() {
      _imagePath = null;
      _latitude = null;
      _longitude = null;
      _timestamp = null;
      _statusMessage = 'Cleared saved data.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = _imagePath != null && File(_imagePath!).existsSync();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lab 1: Camera + GPS + Cache'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 240,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade400),
                ),
                clipBehavior: Clip.antiAlias,
                child: hasImage
                    ? Image.file(
                        File(_imagePath!),
                        fit: BoxFit.cover,
                        width: double.infinity,
                      )
                    : const Center(child: Text('No photo saved yet')),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isBusy ? null : _captureAndTagPhoto,
                      icon: const Icon(Icons.camera_alt),
                      label: Text(_isBusy ? 'Please wait...' : 'Capture & Tag GPS'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: _isBusy ? null : _clearCache,
                    child: const Text('Clear'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Saved Info (SharedPreferences)',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.location_on, size: 18),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            (_latitude != null && _longitude != null)
                                ? 'Lat: ${_latitude!.toStringAsFixed(6)}, Lng: ${_longitude!.toStringAsFixed(6)}'
                                : 'GPS: Not saved / Permission denied',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('Time: ${_timestamp ?? 'None'}'),
                    const SizedBox(height: 6),
                    Text(
                      'Photo file: ${_imagePath ?? 'None'}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.teal.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(_statusMessage),
              ),
            ],
          ),
        ),
      ),
    );
  }
}