import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../../../../core/theme/app_theme.dart';
import '../pages/liveness_capture_page.dart';

enum _EmbeddedChallenge { centerFace, blinkEyes, turnLeft, turnRight, smile }

/// Widget embutido de Câmara Frontal ao Vivo + Google ML Kit Active Liveness (ISO 30107-3).
/// Corre diretamente dentro do Card do Passo 2 (sem abrir ecrã inteiro) e captura automaticamente
/// assim que todos os desafios anti-spoofing são detetados ao vivo.
class EmbeddedLivenessCamera extends StatefulWidget {
  const EmbeddedLivenessCamera({
    super.key,
    required this.nuit,
    required this.onCaptured,
  });

  final String nuit;
  final ValueChanged<LivenessCaptureResult> onCaptured;

  @override
  State<EmbeddedLivenessCamera> createState() => _EmbeddedLivenessCameraState();
}

class _EmbeddedLivenessCameraState extends State<EmbeddedLivenessCamera> {
  CameraController? _cameraController;
  CameraDescription? _frontCamera;
  late final FaceDetector _faceDetector;
  late final List<_EmbeddedChallenge> _challenges;

  int _stepIdx = 0;
  int _centerStableFrames = 0;
  bool _sawEyesOpenBeforeBlink = false;
  bool _sawEyesClosedDuringBlink = false;

  bool _initializing = true;
  bool _isProcessingFrame = false;
  bool _isCapturingFinal = false;
  int _secondsLeft = 45;
  Timer? _timer;

  String _liveFeedback = 'A iniciar câmara frontal...';
  bool _faceAligned = false;
  String? _fatalError;

  @override
  void initState() {
    super.initState();
    final rng = Random();
    final turnChallenge = rng.nextBool() ? _EmbeddedChallenge.turnLeft : _EmbeddedChallenge.turnRight;
    _challenges = [
      _EmbeddedChallenge.centerFace,
      _EmbeddedChallenge.blinkEyes,
      turnChallenge,
      _EmbeddedChallenge.smile,
    ];

    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        enableClassification: true,
        enableTracking: true,
        performanceMode: FaceDetectorMode.accurate,
        minFaceSize: 0.22,
      ),
    );

    _initCamera();
  }

  Future<void> _initCamera() async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      setState(() {
        _initializing = false;
        _fatalError = 'O reconhecimento facial ao vivo requer dispositivo Android ou iOS com câmara frontal.';
      });
      return;
    }

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _initializing = false;
          _fatalError = 'Nenhuma câmara encontrada neste dispositivo.';
        });
        return;
      }

      _frontCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        _frontCamera!,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid ? ImageFormatGroup.nv21 : ImageFormatGroup.bgra8888,
      );

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      _cameraController = controller;
      setState(() {
        _initializing = false;
        _liveFeedback = _instructionFor(_challenges[_stepIdx]);
      });

      _startAntiReplayTimer();
      await controller.startImageStream(_processCameraImage);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _fatalError = 'Erro ao ativar câmara frontal: $e';
      });
    }
  }

  void _startAntiReplayTimer() {
    _timer?.cancel();
    _secondsLeft = 45;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        t.cancel();
        _resetChallenges('Tempo expirado. Reiniciando verificação...');
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _resetChallenges(String reason) {
    setState(() {
      _stepIdx = 0;
      _centerStableFrames = 0;
      _sawEyesOpenBeforeBlink = false;
      _sawEyesClosedDuringBlink = false;
      _faceAligned = false;
      _liveFeedback = reason;
    });
    _startAntiReplayTimer();
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isProcessingFrame || _isCapturingFinal || !mounted) return;
    _isProcessingFrame = true;

    try {
      final inputImage = _toInputImage(image);
      if (inputImage == null) return;

      final faces = await _faceDetector.processImage(inputImage);
      if (!mounted || _isCapturingFinal) return;

      if (faces.isEmpty) {
        setState(() {
          _faceAligned = false;
          _centerStableFrames = 0;
          _liveFeedback = 'Posicione o seu rosto na moldura oval';
        });
        return;
      }

      if (faces.length > 1) {
        setState(() {
          _faceAligned = false;
          _centerStableFrames = 0;
          _liveFeedback = 'Apenas o titular deve aparecer na câmara';
        });
        return;
      }

      final face = faces.first;
      final yaw = face.headEulerAngleY ?? 0.0;
      final roll = face.headEulerAngleZ ?? 0.0;
      final leftEye = face.leftEyeOpenProbability;
      final rightEye = face.rightEyeOpenProbability;
      final smile = face.smilingProbability;

      if (roll.abs() > 22) {
        setState(() {
          _faceAligned = false;
          _liveFeedback = 'Mantenha a cabeça direita';
        });
        return;
      }

      final current = _challenges[_stepIdx];
      bool stepPassed = false;

      switch (current) {
        case _EmbeddedChallenge.centerFace:
          final centered = yaw.abs() < 12;
          final eyesVisible = (leftEye == null || leftEye > 0.5) && (rightEye == null || rightEye > 0.5);
          if (centered && eyesVisible) {
            _centerStableFrames++;
            setState(() {
              _faceAligned = true;
              _liveFeedback = 'Rosto centralizado! Mantenha firme...';
            });
            if (_centerStableFrames >= 4) stepPassed = true;
          } else {
            _centerStableFrames = 0;
            setState(() {
              _faceAligned = false;
              _liveFeedback = 'Olhe diretamente para o centro';
            });
          }
          break;

        case _EmbeddedChallenge.blinkEyes:
          if (leftEye != null && rightEye != null) {
            final avgEye = (leftEye + rightEye) / 2.0;
            setState(() {
              _faceAligned = true;
              _liveFeedback = 'Pisque os olhos agora';
            });
            if (!_sawEyesOpenBeforeBlink && avgEye > 0.65) {
              _sawEyesOpenBeforeBlink = true;
            } else if (_sawEyesOpenBeforeBlink && !_sawEyesClosedDuringBlink && avgEye < 0.30) {
              _sawEyesClosedDuringBlink = true;
            } else if (_sawEyesClosedDuringBlink && avgEye > 0.60) {
              stepPassed = true;
            }
          }
          break;

        case _EmbeddedChallenge.turnLeft:
          setState(() {
            _faceAligned = true;
            _liveFeedback = 'Vire ligeiramente o rosto para a ESQUERDA';
          });
          if (yaw > 14.0 || yaw < -14.0) stepPassed = true;
          break;

        case _EmbeddedChallenge.turnRight:
          setState(() {
            _faceAligned = true;
            _liveFeedback = 'Vire ligeiramente o rosto para a DIREITA';
          });
          if (yaw < -14.0 || yaw > 14.0) stepPassed = true;
          break;

        case _EmbeddedChallenge.smile:
          setState(() {
            _faceAligned = true;
            _liveFeedback = 'Faça um sorriso natural para concluir';
          });
          if (smile != null && smile > 0.68 && yaw.abs() < 15) stepPassed = true;
          break;
      }

      if (stepPassed) {
        if (_stepIdx < _challenges.length - 1) {
          setState(() {
            _stepIdx++;
            _liveFeedback = _instructionFor(_challenges[_stepIdx]);
          });
        } else {
          await _captureAndNotify();
        }
      }
    } catch (e) {
      debugPrint('[SmartCash Liveness] Erro ao processar frame: $e');
    } finally {
      _isProcessingFrame = false;
    }
  }

  Future<void> _captureAndNotify() async {
    if (_isCapturingFinal || _cameraController == null) return;
    _isCapturingFinal = true;
    _timer?.cancel();

    setState(() => _liveFeedback = 'A capturar automaticamente...');

    try {
      await _cameraController!.stopImageStream();
      await Future<void>.delayed(const Duration(milliseconds: 220));
      final xFile = await _cameraController!.takePicture();
      final bytes = await xFile.readAsBytes();
      if (!mounted) return;
      widget.onCaptured(
        LivenessCaptureResult(
          imageBytes: bytes,
          filename: 'liveness_${widget.nuit}_${DateTime.now().millisecondsSinceEpoch}.jpg',
          challengesCompleted: _challenges.map(_instructionFor).toList(),
          capturedAt: DateTime.now(),
        ),
      );
    } catch (e) {
      debugPrint('[SmartCash Liveness] Erro na captura automática: $e');
      if (!mounted) return;
      _isCapturingFinal = false;
      _resetChallenges('Falha na captura. Tente novamente.');
      await _cameraController?.startImageStream(_processCameraImage);
    }
  }

  InputImage? _toInputImage(CameraImage image) {
    final camera = _frontCamera;
    if (camera == null) return null;
    final rotation = InputImageRotationValue.fromRawValue(camera.sensorOrientation);
    if (rotation == null) return null;
    final format = InputImageFormatValue.fromRawValue(image.format.raw as int);
    if (format == null || image.planes.isEmpty) return null;

    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    return InputImage.fromBytes(
      bytes: allBytes.done().buffer.asUint8List(),
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  String _instructionFor(_EmbeddedChallenge type) {
    switch (type) {
      case _EmbeddedChallenge.centerFace:
        return 'Olhe diretamente para o centro';
      case _EmbeddedChallenge.blinkEyes:
        return 'Pisque os olhos naturalmente';
      case _EmbeddedChallenge.turnLeft:
        return 'Vire ligeiramente o rosto para a ESQUERDA';
      case _EmbeddedChallenge.turnRight:
        return 'Vire ligeiramente o rosto para a DIREITA';
      case _EmbeddedChallenge.smile:
        return 'Faça um sorriso natural para concluir';
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cameraController?.dispose();
    _faceDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_stepIdx + (_isCapturingFinal ? 1 : 0)) / _challenges.length;

    if (_fatalError != null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(_fatalError!, style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 12.5)),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Progresso + temporizador anti-replay
        Row(
          children: [
            Expanded(
              child: LinearProgressIndicator(
                value: progress.clamp(0.08, 1.0),
                minHeight: 6,
                borderRadius: BorderRadius.circular(6),
                backgroundColor: const Color(0xFFE2E8F0),
                color: _isCapturingFinal ? const Color(0xFF10B981) : AppTheme.brandOrange,
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _secondsLeft <= 10 ? Colors.red : AppTheme.primaryNavy,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${_secondsLeft}s',
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Visor Oval da Câmara ao Vivo Embutido no Card
        Center(
          child: Container(
            width: 210,
            height: 245,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(110),
              border: Border.all(
                color: _isCapturingFinal
                    ? const Color(0xFF10B981)
                    : (_faceAligned ? const Color(0xFF10B981) : AppTheme.brandOrange),
                width: 4,
              ),
              boxShadow: [
                BoxShadow(
                  color: (_faceAligned ? const Color(0xFF10B981) : AppTheme.brandOrange).withValues(alpha: 0.25),
                  blurRadius: 16,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(106),
              child: (_initializing || _cameraController == null || !_cameraController!.value.isInitialized)
                  ? Container(
                      color: AppTheme.deepNavy,
                      child: const Center(
                        child: CircularProgressIndicator(color: AppTheme.brandOrange),
                      ),
                    )
                  : FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: _cameraController!.value.previewSize?.height ?? 210,
                        height: _cameraController!.value.previewSize?.width ?? 245,
                        child: CameraPreview(_cameraController!),
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Instrução em tempo real
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: _faceAligned ? const Color(0xFFECFDF5) : AppTheme.orangeSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${_stepIdx + 1}/${_challenges.length} • $_liveFeedback',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: _faceAligned ? const Color(0xFF047857) : AppTheme.brandOrangeDark,
            ),
          ),
        ),
      ],
    );
  }
}
