import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/diary_entry.dart';
import '../services/storage_service.dart';
import 'camera_capture_screen.dart';

class PhotoDiaryScreen extends StatefulWidget {
  final StorageService storageService;
  final List<DiaryEntry> initialEntries;

  const PhotoDiaryScreen({
    super.key,
    required this.storageService,
    this.initialEntries = const [],
  });

  @override
  State<PhotoDiaryScreen> createState() => _PhotoDiaryScreenState();
}

class _PhotoDiaryScreenState extends State<PhotoDiaryScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _captionController = TextEditingController();

  String? _selectedImagePath;
  double? _latitude;
  double? _longitude;
  double? _accuracy;
  String? _timestamp;

  bool _isFetchingLocation = false;
  late List<DiaryEntry> _entries;

  @override
  void initState() {
    super.initState();
    _entries = List<DiaryEntry>.from(widget.initialEntries);
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  // Task 1 & 2: Pick image from Camera or Gallery with compression settings
  Future<void> _pickImage(ImageSource source) async {
    try {
      // On the web, image_picker cannot open a webcam on desktop browsers
      // (the HTML "capture" attribute is ignored), so use an in-app camera
      // preview backed by getUserMedia instead.
      if (kIsWeb && source == ImageSource.camera) {
        await _capturePhotoFromWebcam();
        return;
      }

      if (!kIsWeb && source == ImageSource.camera) {
        PermissionStatus cameraStatus = await Permission.camera.status;
        if (!cameraStatus.isGranted) {
          cameraStatus = await Permission.camera.request();
        }

        if (cameraStatus.isPermanentlyDenied) {
          _showSettingsDialog(
            'Camera Permission Required',
            'Camera permission is permanently denied. Please tap "Open Settings" to enable Camera permission.',
          );
          return;
        }

        if (cameraStatus.isDenied) {
          _showPermissionRequestDialog();
          return;
        }
      }

      final XFile? photo = await _picker.pickImage(
        source: source,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 80,
        maxWidth: 1080,
      );

      if (photo != null) {
        await _applySelectedPhoto(photo);
      }
    } catch (e) {
      if (e.toString().contains('camera_access_denied') ||
          e.toString().contains('permission')) {
        _showSettingsDialog(
          'Camera Permission Required',
          'Camera permission is required to take photos. Please grant permission in App Settings.',
        );
      } else {
        _showSnackBar('Could not launch camera: $e');
      }
    }
  }

  // Web-only: capture a photo with the device webcam (laptop/USB camera).
  Future<void> _capturePhotoFromWebcam() async {
    final result = await Navigator.of(context).push<CameraCaptureResult>(
      MaterialPageRoute(builder: (_) => const CameraCaptureScreen()),
    );
    if (!mounted || result == null) return;

    if (result.useGallery) {
      await _pickImage(ImageSource.gallery);
      return;
    }

    final photo = result.file;
    if (photo != null) {
      // A webcam capture is a blob URL; convert it to a data URL so the
      // preview keeps working and the entry survives a page reload.
      await _applySelectedPhoto(photo, asDataUrl: true);
    }
  }

  Future<void> _applySelectedPhoto(
    XFile photo, {
    bool asDataUrl = false,
  }) async {
    final String path;
    if (kIsWeb && asDataUrl) {
      final bytes = await photo.readAsBytes();
      final mimeType = photo.mimeType ?? 'image/jpeg';
      path = 'data:$mimeType;base64,${base64Encode(bytes)}';
    } else {
      path = photo.path;
    }

    if (!mounted) return;
    setState(() {
      _selectedImagePath = path;
    });
    // Automatically fetch GPS location after capturing/picking photo as allowed by Task 3
    _fetchLocation();
  }

  void _showPermissionRequestDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.camera_alt, color: Colors.deepPurple),
            SizedBox(width: 8),
            Text('Camera Access Required'),
          ],
        ),
        content: const Text(
          'Narxoz Photo Journal requires camera permission to capture photo diary entries. Tap "Grant Permission" to allow camera access.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final status = await Permission.camera.request();
              if (status.isGranted) {
                _pickImage(ImageSource.camera);
              } else if (status.isPermanentlyDenied) {
                openAppSettings();
              }
            },
            child: const Text('Grant Permission'),
          ),
        ],
      ),
    );
  }

  // Show Bottom Sheet to choose source (Camera vs Gallery)
  void _showMediaSourceBottomSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.deepPurple),
              title: const Text('Take Photo (Camera)'),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.deepPurple),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  // Task 1 & 3: Real-Time Geolocation with Runtime Guard
  Future<void> _fetchLocation() async {
    setState(() {
      _isFetchingLocation = true;
    });

    try {
      // 1. Check if location services are enabled on device
      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _isFetchingLocation = false;
        });
        _showGpsDisabledDialog();
        return;
      }

      // 2. Check and request location permission dynamically
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _isFetchingLocation = false;
          });
          _showSnackBar('Location permission denied.');
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _isFetchingLocation = false;
        });
        _showSettingsDialog(
          'Location Permission Permanently Denied',
          'Location permissions are permanently denied. Please enable location permissions in App Settings.',
        );
        return;
      }

      // 3. Fetch position with High Accuracy
      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      ).catchError((err) async {
        // Fallback to last known position if current position times out
        final lastPos = await Geolocator.getLastKnownPosition();
        if (lastPos != null) return lastPos;
        throw err;
      });

      final String formattedTime =
          DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());

      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
        _accuracy = position.accuracy;
        _timestamp = formattedTime;
        _isFetchingLocation = false;
      });
    } catch (e) {
      setState(() {
        _isFetchingLocation = false;
      });
      _showSnackBar('Failed to fetch location: $e');
    }
  }

  // Task 1: Safety check - GPS disabled dialog
  void _showGpsDisabledDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.location_off, color: Colors.orange),
            SizedBox(width: 8),
            Text('Device GPS Disabled'),
          ],
        ),
        content: const Text(
          'Location services are currently turned off. Please enable device GPS to retrieve your current coordinates.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Geolocator.openLocationSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  void _showSettingsDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              if (!kIsWeb) {
                openAppSettings();
              }
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  // Cross-platform Image widget renderer (handles Web Blob/Data URLs and Native File paths safely)
  Widget _buildImageWidget(String path, {double? width, double? height, BoxFit fit = BoxFit.cover}) {
    // Webcam captures on web are stored as data URLs so they survive reloads.
    if (path.startsWith('data:')) {
      try {
        final bytes = base64Decode(path.substring(path.indexOf(',') + 1));
        return Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (ctx, err, stack) => const Icon(Icons.broken_image, color: Colors.grey),
        );
      } catch (_) {
        return const Icon(Icons.broken_image, color: Colors.grey);
      }
    }
    if (kIsWeb) {
      return Image.network(
        path,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (ctx, err, stack) => const Icon(Icons.broken_image, color: Colors.grey),
      );
    }
    try {
      final file = File(path);
      if (file.existsSync()) {
        return Image.file(
          file,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (ctx, err, stack) => const Icon(Icons.broken_image, color: Colors.grey),
        );
      }
    } catch (_) {}
    return const Icon(Icons.broken_image, color: Colors.grey);
  }

  // Task 4: Save entry to local storage and update list
  Future<void> _saveEntry() async {
    if (_selectedImagePath == null) {
      _showSnackBar('Please select or capture a photo first.');
      return;
    }
    if (_latitude == null || _longitude == null) {
      _showSnackBar('Please fetch GPS location before saving.');
      return;
    }

    final caption = _captionController.text.trim();
    final finalCaption = caption.isEmpty ? 'Narxoz Moment' : caption;
    final now = DateTime.now();

    final newEntry = DiaryEntry(
      id: now.millisecondsSinceEpoch.toString(),
      imagePath: _selectedImagePath!,
      caption: finalCaption,
      latitude: _latitude!,
      longitude: _longitude!,
      accuracy: _accuracy ?? 0.0,
      timestamp: _timestamp ?? DateFormat('yyyy-MM-dd HH:mm:ss').format(now),
    );

    setState(() {
      _entries.insert(0, newEntry);
      _selectedImagePath = null;
      _latitude = null;
      _longitude = null;
      _accuracy = null;
      _timestamp = null;
      _captionController.clear();
    });

    await widget.storageService.saveDiaryEntries(_entries);
    _showSnackBar('Entry saved to Photo Diary!');
  }

  Future<void> _deleteEntry(String id) async {
    setState(() {
      _entries.removeWhere((e) => e.id == id);
    });
    await widget.storageService.saveDiaryEntries(_entries);
    _showSnackBar('Entry deleted.');
  }

  void _showInClassDefenseDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.shield, color: Colors.deepPurple),
            SizedBox(width: 8),
            Text('In-Class Defense Notes'),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '1. Why NSCameraUsageDescription is mandatory on iOS:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 4),
              Text(
                'Apple enforces privacy key declarations in Info.plist. When an app accesses the camera without NSCameraUsageDescription, iOS immediately terminates the app at runtime for user privacy safety.',
              ),
              SizedBox(height: 12),
              Text(
                '2. What happens when a user selects "Don\'t ask again" on Android:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 4),
              Text(
                'Android records a permanent denial (PermissionStatus.permanentlyDenied). Subsequent calls to requestPermission() immediately return denied without prompting the user. The app must direct the user to system App Settings to manually enable permission.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.camera_alt, color: Colors.deepPurple),
            SizedBox(width: 8),
            Text('Narxoz Photo Journal'),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('defense_info_button'),
            icon: const Icon(Icons.help_outline),
            tooltip: 'In-Class Defense Info',
            onPressed: _showInClassDefenseDialog,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Media Preview & Location Card
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    // Task 2: Live Preview with ClipRRect & BorderRadius
                    GestureDetector(
                      onTap: _showMediaSourceBottomSheet,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 200,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            border: Border.all(color: Colors.deepPurple.shade100, width: 2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: _selectedImagePath != null
                              ? _buildImageWidget(_selectedImagePath!, fit: BoxFit.cover)
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.add_a_photo,
                                      size: 54,
                                      color: Colors.deepPurple.shade300,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '[ Captured Photo / Preview Box ]',
                                      style: TextStyle(
                                        color: Colors.grey.shade700,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Tap to select image source',
                                      style: TextStyle(fontSize: 12, color: Colors.grey),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Task 3: Geolocation Info Container
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.deepPurple.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.deepPurple.shade100),
                      ),
                      child: _isFetchingLocation
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16.0),
                              child: Column(
                                children: [
                                  CircularProgressIndicator(),
                                  SizedBox(height: 8),
                                  Text('Retrieving high-accuracy GPS coordinates...'),
                                ],
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Text('📍 ', style: TextStyle(fontSize: 16)),
                                    const Text('Latitude: ',
                                        style: TextStyle(fontWeight: FontWeight.bold)),
                                    Text(
                                      _latitude != null
                                          ? _latitude!.toStringAsFixed(6)
                                          : 'Not fetched',
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Text('📍 ', style: TextStyle(fontSize: 16)),
                                    const Text('Longitude: ',
                                        style: TextStyle(fontWeight: FontWeight.bold)),
                                    Text(
                                      _longitude != null
                                          ? _longitude!.toStringAsFixed(6)
                                          : 'Not fetched',
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Text('🎯 ', style: TextStyle(fontSize: 16)),
                                    const Text('Accuracy: ',
                                        style: TextStyle(fontWeight: FontWeight.bold)),
                                    Text(
                                      _accuracy != null
                                          ? '± ${_accuracy!.toStringAsFixed(1)} m'
                                          : 'N/A',
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Text('⏰ ', style: TextStyle(fontSize: 16)),
                                    const Text('Timestamp: ',
                                        style: TextStyle(fontWeight: FontWeight.bold)),
                                    Text(_timestamp ?? 'N/A'),
                                  ],
                                ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 16),

                    // Dual Buttons for Camera & Gallery (Task 2)
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            key: const Key('take_photo_button'),
                            onPressed: () => _pickImage(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('Take Photo'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurple,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('pick_gallery_button'),
                            onPressed: () => _pickImage(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library),
                            label: const Text('Pick Gallery'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Fetch GPS Location Button (Task 3)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        key: const Key('fetch_gps_button'),
                        onPressed: _fetchLocation,
                        icon: const Icon(Icons.my_location),
                        label: const Text('Fetch Current GPS Location'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple.shade700,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Task 4: Save Entry Form Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      key: const Key('caption_text_field'),
                      controller: _captionController,
                      decoration: const InputDecoration(
                        labelText: 'Caption',
                        hintText: 'e.g. Campus Quad at Narxoz',
                        prefixIcon: Icon(Icons.edit_note),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        key: const Key('save_entry_button'),
                        onPressed: _saveEntry,
                        icon: const Icon(Icons.save),
                        label: const Text('SAVE ENTRY TO DIARY'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: Colors.green.shade700,
                          foregroundColor: Colors.white,
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Task 4: Scrollable Diary Feed Section
            Row(
              children: [
                const Icon(Icons.collections, color: Colors.deepPurple),
                const SizedBox(width: 8),
                Text(
                  'Diary Entries (${_entries.length})',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (_entries.isEmpty)
              Container(
                padding: const EdgeInsets.all(32),
                alignment: Alignment.center,
                child: Column(
                  children: [
                    Icon(Icons.photo_album_outlined,
                        size: 64, color: Colors.grey.shade400),
                    const SizedBox(height: 12),
                    Text(
                      'No Diary Entries Yet',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Take a photo and fetch GPS coordinates to add your first entry!',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade500),
                    ),
                  ],
                ),
              )
            else
              ListView.builder(
                key: const Key('diary_feed_list_view'),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _entries.length,
                itemBuilder: (ctx, index) {
                  final entry = _entries[index];

                  return Card(
                    key: Key('diary_entry_card_${entry.id}'),
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(10.0),
                      child: Row(
                        children: [
                          // Thumbnail Image
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              width: 70,
                              height: 70,
                              color: Colors.grey.shade300,
                              child: _buildImageWidget(
                                entry.imagePath,
                                width: 70,
                                height: 70,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Text Details
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.caption,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.location_on,
                                        size: 14, color: Colors.deepPurple),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        entry.formattedCoordinates,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Colors.deepPurple,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '± ${entry.accuracy.toStringAsFixed(1)} m • ${entry.timestamp}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Delete Action
                          IconButton(
                            key: Key('delete_entry_button_${entry.id}'),
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.redAccent),
                            onPressed: () => _deleteEntry(entry.id),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
