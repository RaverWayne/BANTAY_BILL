// ignore_for_file: deprecated_member_use

import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/ocr_service.dart';

class CameraMeterScreen extends StatefulWidget {
  final String meterType;

  const CameraMeterScreen({
    super.key,
    required this.meterType,
  });

  @override
  State<CameraMeterScreen> createState() => _CameraMeterScreenState();
}

class _CameraMeterScreenState extends State<CameraMeterScreen>
    with SingleTickerProviderStateMixin {
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];

  bool _isCameraReady = false;
  bool _isCapturing = false;
  bool _isFlashOn = false;

  String? _capturedImagePath;

  // Zoom
  double _currentZoom = 1.0;
  double _minZoom = 1.0;
  double _maxZoom = 1.0;

  // Scan line animation
  late AnimationController _scanAnimController;
  late Animation<double> _scanAnimation;

  final OcrService _ocrService = OcrService();
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();

    // Scan line: 2-second loop, ping-pong
    _scanAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _scanAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _scanAnimController, curve: Curves.easeInOut),
    );

    _initializeCamera();
  }

  @override
  void dispose() {
    _scanAnimController.dispose();
    _cameraController?.setFlashMode(FlashMode.off);
    _cameraController?.dispose();
    _ocrService.dispose();
    super.dispose();
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();

      if (_cameras.isEmpty) {
        if (!mounted) return;
        _showSnackBar('No camera found on this device.');
        return;
      }

      final backCamera = _cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => _cameras.first,
      );

      _cameraController = CameraController(
        backCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();
      await _cameraController!.setFlashMode(FlashMode.off);

      // Fetch zoom limits
      final minZoom = await _cameraController!.getMinZoomLevel();
      final maxZoom = await _cameraController!.getMaxZoomLevel();

      if (!mounted) return;

      setState(() {
        _isCameraReady = true;
        _minZoom = minZoom;
        _maxZoom = maxZoom;
        _currentZoom = minZoom;
      });
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Camera error: $e');
    }
  }

  Future<void> _toggleFlash() async {
    if (_cameraController == null ||
        !_cameraController!.value.isInitialized) {
      return;
    }

    try {
      final newFlashState = !_isFlashOn;

      await _cameraController!.setFlashMode(
        newFlashState ? FlashMode.torch : FlashMode.off,
      );

      if (!mounted) return;

      setState(() {
        _isFlashOn = newFlashState;
      });
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Flash is not available on this device.');
    }
  }

  Future<void> _captureImage() async {
    if (_cameraController == null ||
        !_cameraController!.value.isInitialized) {
      return;
    }

    if (_isCapturing) return;

    setState(() {
      _isCapturing = true;
    });

    try {
      final XFile image = await _cameraController!.takePicture();

      if (!mounted) return;

      setState(() {
        _capturedImagePath = image.path;
      });
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Failed to capture image: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isCapturing = false;
        });
      }
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );

      if (picked == null) return;

      if (!mounted) return;

      setState(() {
        _capturedImagePath = picked.path;
      });
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Could not open gallery: $e');
    }
  }

  Future<void> _setZoom(double value) async {
    if (_cameraController == null ||
        !_cameraController!.value.isInitialized) {
      return;
    }

    final clamped = value.clamp(_minZoom, _maxZoom);

    try {
      await _cameraController!.setZoomLevel(clamped);
      if (!mounted) return;
      setState(() {
        _currentZoom = clamped;
      });
    } catch (_) {
      // Zoom not supported — ignore silently
    }
  }

  void _retakePhoto() {
    setState(() {
      _capturedImagePath = null;
    });
  }

  Future<void> _usePhoto() async {
    if (_capturedImagePath == null) return;

    try {
      final extractedText =
          await _ocrService.extractTextFromImage(_capturedImagePath!);

      final candidates =
          _ocrService.extractMeterNumberCandidates(extractedText);

      final bestNumber = candidates.isNotEmpty ? candidates.first : null;

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              'Detected Reading',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (bestNumber != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.green.withOpacity(0.35),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            bestNumber,
                            style: const TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Best match',
                            style: TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Confirm if this matches your meter reading.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
                  ] else ...[
                    const Icon(
                      Icons.search_off_rounded,
                      size: 44,
                      color: Colors.orange,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No clear reading detected.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Try retaking the photo or enter manually.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
                  ],

                  if (candidates.length > 1) ...[
                    const SizedBox(height: 18),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Other possible readings',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...candidates.skip(1).take(4).map(
                      (number) {
                        return Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 8),
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.pop(dialogContext);
                              Navigator.pop(context, number);
                            },
                            child: Text(number),
                          ),
                        );
                      },
                    ),
                  ],

                  const SizedBox(height: 8),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: const Text(
                      'Show details',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          extractedText.isNotEmpty
                              ? extractedText
                              : 'No text detected.',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Retake'),
              ),
              if (bestNumber != null)
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    Navigator.pop(context, bestNumber);
                  },
                  child: const Text('Use Reading'),
                ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;

      _showSnackBar(
        'No clear reading detected. Try retaking the photo or enter manually.',
      );
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isElectric = widget.meterType == 'electric';

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(isElectric ? 'Scan Electric Meter' : 'Scan Water Meter'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: _capturedImagePath == null
            ? _buildCameraPreview()
            : _buildCapturedPreview(),
      ),
    );
  }

  Widget _buildCameraPreview() {
    if (!_isCameraReady || _cameraController == null) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    return Column(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(24),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                CameraPreview(_cameraController!),
                Container(color: Colors.black.withOpacity(0.18)),
                _ScanFrameOverlay(scanAnimation: _scanAnimation),
                Positioned(
                  left: 24,
                  right: 24,
                  bottom: 36,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.55),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Text(
                      'Align the meter numbers inside the frame',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Zoom slider (only shown when zoom range is meaningful)
        if (_maxZoom > _minZoom + 0.1)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Row(
              children: [
                const Icon(Icons.zoom_out_rounded,
                    color: Colors.white54, size: 20),
                Expanded(
                  child: Slider(
                    value: _currentZoom,
                    min: _minZoom,
                    max: _maxZoom,
                    divisions: ((_maxZoom - _minZoom) * 10).toInt().clamp(1, 100),
                    activeColor: Colors.white,
                    inactiveColor: Colors.white24,
                    onChanged: _setZoom,
                  ),
                ),
                const Icon(Icons.zoom_in_rounded,
                    color: Colors.white54, size: 20),
                const SizedBox(width: 4),
                Text(
                  '${_currentZoom.toStringAsFixed(1)}×',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
          color: Colors.black,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _CircleIconButton(
                icon: _isFlashOn
                    ? Icons.flash_on_rounded
                    : Icons.flash_off_rounded,
                label: 'Flash',
                isActive: _isFlashOn,
                onTap: _toggleFlash,
              ),
              SizedBox(
                width: 78,
                height: 78,
                child: ElevatedButton(
                  onPressed: _isCapturing ? null : _captureImage,
                  style: ElevatedButton.styleFrom(
                    shape: const CircleBorder(),
                    padding: EdgeInsets.zero,
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                  ),
                  child: _isCapturing
                      ? const SizedBox(
                          height: 28,
                          width: 28,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.camera_alt_rounded, size: 34),
                ),
              ),
              _CircleIconButton(
                icon: Icons.photo_library_rounded,
                label: 'Gallery',
                isActive: false,
                onTap: _pickFromGallery,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCapturedPreview() {
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Card(
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              elevation: 8,
              child: Image.file(
                File(_capturedImagePath!),
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          color: Colors.black,
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _retakePhoto,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retake'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _usePhoto,
                  icon: const Icon(Icons.document_scanner_rounded),
                  label: const Text('Scan Reading'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Scan frame overlay — corner brackets + animated scan line + label
// ---------------------------------------------------------------------------

class _ScanFrameOverlay extends StatelessWidget {
  final Animation<double> scanAnimation;

  const _ScanFrameOverlay({required this.scanAnimation});

  @override
  Widget build(BuildContext context) {
    const frameWidth = 280.0;
    const frameHeight = 130.0;

    return Center(
      child: SizedBox(
        width: frameWidth,
        height: frameHeight,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            // Corner brackets
            const _CornerBracket(alignment: Alignment.topLeft),
            const _CornerBracket(alignment: Alignment.topRight),
            const _CornerBracket(alignment: Alignment.bottomLeft),
            const _CornerBracket(alignment: Alignment.bottomRight),

            // Animated scan line
            AnimatedBuilder(
              animation: scanAnimation,
              builder: (context, _) {
                final top = scanAnimation.value * (frameHeight - 2);
                return Positioned(
                  left: 10,
                  right: 10,
                  top: top,
                  height: 2,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withOpacity(0.0),
                          Colors.white.withOpacity(0.85),
                          Colors.white.withOpacity(0.0),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),

            // "Meter Display" label
            Positioned(
              bottom: 6,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.45),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Meter Display',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Corner bracket widget
// ---------------------------------------------------------------------------

class _CornerBracket extends StatelessWidget {
  final Alignment alignment;

  const _CornerBracket({required this.alignment});

  @override
  Widget build(BuildContext context) {
    final isLeft = alignment == Alignment.topLeft ||
        alignment == Alignment.bottomLeft;
    final isTop = alignment == Alignment.topLeft ||
        alignment == Alignment.topRight;

    return Align(
      alignment: alignment,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          border: Border(
            left: isLeft
                ? const BorderSide(color: Colors.white, width: 4)
                : BorderSide.none,
            right: !isLeft
                ? const BorderSide(color: Colors.white, width: 4)
                : BorderSide.none,
            top: isTop
                ? const BorderSide(color: Colors.white, width: 4)
                : BorderSide.none,
            bottom: !isTop
                ? const BorderSide(color: Colors.white, width: 4)
                : BorderSide.none,
          ),
          borderRadius: BorderRadius.only(
            topLeft: isLeft && isTop ? const Radius.circular(12) : Radius.zero,
            topRight:
                !isLeft && isTop ? const Radius.circular(12) : Radius.zero,
            bottomLeft:
                isLeft && !isTop ? const Radius.circular(12) : Radius.zero,
            bottomRight:
                !isLeft && !isTop ? const Radius.circular(12) : Radius.zero,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Reusable circle icon button
// ---------------------------------------------------------------------------

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _CircleIconButton({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isActive ? Colors.white : Colors.white.withOpacity(0.12),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24),
            ),
            child: Icon(
              icon,
              color: isActive ? Colors.black : Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
