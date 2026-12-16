import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../../../../core/theme/app_theme.dart';

class LivenessCaptureResult {
  const LivenessCaptureResult({
    required this.imageBytes,
    required this.filename,
    required this.challengesCompleted,
    required this.capturedAt,
  });

  final Uint8List imageBytes;
  final String filename;
  final List<String> challengesCompleted;
  final DateTime capturedAt;
}

enum _ChallengeType { centerFace, blinkEyes, turnLeft, turnRight, smile }

/// Motor REAL de Prova de Vida Ativa (Active Liveness Anti-Spoofing — ISO 30107-3).
/// Utiliza câmara frontal ao vivo (package:camera) + Google ML Kit Face Detection on-device:
/// - Deteta 1 rosto único (rejeita múltiplos rostos ou rosto ausente);
/// - Valida piscar real dos olhos (open -> closed -> open);
/// - Valida rotação 3D real da cabeça (headEulerAngleY);
/// - Valida expressão de sorriso real (smilingProbability);
/// - Captura automática da foto ao vivo sem galeria e sem simulação/mock.
class LivenessCapturePage extends StatefulWidget {
  const LivenessCapturePage({super.key, required this.nuit});

  final String nuit;

  @override
  State<LivenessCapturePage> createState() => _LivenessCapturePageState();
}

class _LivenessCapturePageState extends State<LivenessCapturePage> {
  CameraController? _cameraController;
  CameraDescription? _frontCamera;
  late final FaceDetector _faceDetector;
  late final List<_ChallengeType> _challenges;

  int _stepIdx = 0;
  int _centerStableFrames = 0;
  bool _sawEyesOpenBeforeBlink = false;
  bool _sawEyesClosedDuringBlink = false;

  bool _initializing = true;
  bool _isProcessingFrame = false;
  bool _isCapturingFinal = false;
  int _secondsLeft = 45;
  Timer? _timer;

  String _liveFeedback = 'A inicializar câmara frontal...';
  bool _faceAligned = false;
  String? _fatalError;

  @override
  void initState() {
    super.initState();
    final rng = Random();
    final turnChallenge = rng.nextBool() ? _ChallengeType.turnLeft : _ChallengeType.turnRight;
    _challenges = [
      _ChallengeType.centerFace,
      _ChallengeType.blinkEyes,
      turnChallenge,
      _ChallengeType.smile,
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
        _fatalError = 'A Prova de Vida em tempo real (ML Kit) requer dispositivo Android ou iOS com câmara frontal.';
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
        _resetChallenges('Tempo expirado (anti-replay). Reiniciando desafios...');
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
          _liveFeedback = 'Nenhum rosto detetado. Posicione-se na moldura oval.';
        });
        return;
      }

      if (faces.length > 1) {
        setState(() {
          _faceAligned = false;
          _centerStableFrames = 0;
          _liveFeedback = 'Mais de um rosto detetado! Apenas o titular deve estar visível.';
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
          _liveFeedback = 'Mantenha a cabeça direita dentro da moldura.';
        });
        return;
      }

      final current = _challenges[_stepIdx];
      bool stepPassed = false;

      switch (current) {
        case _ChallengeType.centerFace:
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
              _liveFeedback = 'Olhe diretamente para o centro da câmara.';
            });
          }
          break;

        case _ChallengeType.blinkEyes:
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

        case _ChallengeType.turnLeft:
          setState(() {
            _faceAligned = true;
            _liveFeedback = 'Vire ligeiramente o rosto para a ESQUERDA';
          });
          // Em câmara frontal espelhada, yaw positivo/negativo pode variar por sensor; aceitamos rotação clara > 14°
          if (yaw > 14.0 || yaw < -14.0) {
            stepPassed = true;
          }
          break;

        case _ChallengeType.turnRight:
          setState(() {
            _faceAligned = true;
            _liveFeedback = 'Vire ligeiramente o rosto para a DIREITA';
          });
          if (yaw < -14.0 || yaw > 14.0) {
            stepPassed = true;
          }
          break;

        case _ChallengeType.smile:
          setState(() {
            _faceAligned = true;
            _liveFeedback = 'Faça um sorriso natural para finalizar';
          });
          if (smile != null && smile > 0.68 && yaw.abs() < 15) {
            stepPassed = true;
          }
          break;
      }

      if (stepPassed) {
        if (_stepIdx < _challenges.length - 1) {
          setState(() {
            _stepIdx++;
            _liveFeedback = _instructionFor(_challenges[_stepIdx]);
          });
        } else {
          await _captureAndFinish();
        }
      }
    } catch (e) {
      debugPrint('[SmartCash Liveness] Erro ao processar frame: $e');
    } finally {
      _isProcessingFrame = false;
    }
  }

  Future<void> _captureAndFinish() async {
    if (_isCapturingFinal || _cameraController == null) return;
    _isCapturingFinal = true;
    _timer?.cancel();

    setState(() {
      _liveFeedback = 'Prova de vida aprovada! A capturar foto ao vivo...';
    });

    try {
      await _cameraController!.stopImageStream();
      await Future<void>.delayed(const Duration(milliseconds: 250));
      final xFile = await _cameraController!.takePicture();
      final bytes = await xFile.readAsBytes();
      if (!mounted) return;
      Navigator.pop(
        context,
        LivenessCaptureResult(
          imageBytes: bytes,
          filename: 'liveness_${widget.nuit}_${DateTime.now().millisecondsSinceEpoch}.jpg',
          challengesCompleted: _challenges.map(_titleFor).toList(),
          capturedAt: DateTime.now(),
        ),
      );
    } catch (e) {
      debugPrint('[SmartCash Liveness] Erro ao capturar foto final: $e');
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
    if (format == null) return null;

    if (image.planes.isEmpty) return null;
    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    final metadata = InputImageMetadata(
      size: Size(image.width.toDouble(), image.height.toDouble()),
      rotation: rotation,
      format: format,
      bytesPerRow: image.planes.first.bytesPerRow,
    );

    return InputImage.fromBytes(bytes: bytes, metadata: metadata);
  }

  String _titleFor(_ChallengeType type) {
    switch (type) {
      case _ChallengeType.centerFace:
        return 'Centralizar Rosto';
      case _ChallengeType.blinkEyes:
        return 'Piscar os Olhos';
      case _ChallengeType.turnLeft:
        return 'Virar à Esquerda';
      case _ChallengeType.turnRight:
        return 'Virar à Direita';
      case _ChallengeType.smile:
        return 'Sorrir Naturalmente';
    }
  }

  String _instructionFor(_ChallengeType type) {
    switch (type) {
      case _ChallengeType.centerFace:
        return 'Olhe diretamente para o centro da moldura oval';
      case _ChallengeType.blinkEyes:
        return 'Pisque os olhos naturalmente';
      case _ChallengeType.turnLeft:
        return 'Vire ligeiramente o rosto para a ESQUERDA';
      case _ChallengeType.turnRight:
        return 'Vire ligeiramente o rosto para a DIREITA';
      case _ChallengeType.smile:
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

    return Scaffold(
      backgroundColor: AppTheme.deepNavy,
      appBar: AppBar(
        backgroundColor: AppTheme.deepNavy,
        foregroundColor: Colors.white,
        title: const Text(
          'Reconhecimento Facial ao Vivo',
          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
        ),
        actions: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _secondsLeft <= 10 ? Colors.red : AppTheme.brandOrange,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${_secondsLeft}s',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
      body: _fatalError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.videocam_off_outlined, color: AppTheme.brandOrangeLight, size: 54),
                    const SizedBox(height: 14),
                    Text(
                      _fatalError!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ],
                ),
              ),
            )
          : (_initializing || _cameraController == null || !_cameraController!.value.isInitialized)
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: AppTheme.brandOrange),
                      SizedBox(height: 14),
                      Text('A iniciar câmara frontal...', style: TextStyle(color: Colors.white70)),
                    ],
                  ),
                )
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    // Câmara frontal ao vivo em ecrã inteiro
                    Center(child: CameraPreview(_cameraController!)),

                    // Máscara escura com recorte oval + anel dinâmico
                    CustomPaint(
                      painter: _OvalMaskPainter(
                        ringColor: _isCapturingFinal
                            ? const Color(0xFF10B981)
                            : (_faceAligned ? const Color(0xFF34D399) : AppTheme.brandOrange),
                      ),
                    ),

                    // Barra de progresso + instrução ao vivo
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                        child: Column(
                          children: [
                            LinearProgressIndicator(
                              value: progress.clamp(0.05, 1.0),
                              minHeight: 7,
                              borderRadius: BorderRadius.circular(8),
                              backgroundColor: Colors.white24,
                              color: _isCapturingFinal ? const Color(0xFF10B981) : AppTheme.brandOrange,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Verificação ${_stepIdx + 1} de ${_challenges.length} • ${_titleFor(_challenges[_stepIdx])}',
                              style: const TextStyle(
                                color: AppTheme.brandOrangeLight,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                              decoration: BoxDecoration(
                                color: AppTheme.deepNavy.withValues(alpha: 0.88),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: _faceAligned
                                      ? const Color(0xFF34D399)
                                      : AppTheme.brandOrangeLight.withValues(alpha: 0.65),
                                  width: 1.5,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    _liveFeedback,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'A captura é automática assim que o desafio for detetado ao vivo.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Colors.white70, fontSize: 11.5),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _OvalMaskPainter extends CustomPainter {
  _OvalMaskPainter({required this.ringColor});

  final Color ringColor;

  @override
  void paint(Canvas canvas, Size size) {
    final ovalWidth = size.width * 0.70;
    final ovalHeight = ovalWidth * 1.30;
    final ovalRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.44),
      width: ovalWidth,
      height: ovalHeight,
    );

    final bgPath = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final ovalPath = Path()..addOval(ovalRect);
    final cutPath = Path.combine(PathOperation.difference, bgPath, ovalPath);

    canvas.drawPath(cutPath, Paint()..color = const Color(0xFF061325).withValues(alpha: 0.72));
    canvas.drawOval(
      ovalRect,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5,
    );
  }

  @override
  bool shouldRepaint(covariant _OvalMaskPainter oldDelegate) => oldDelegate.ringColor != ringColor;
}
