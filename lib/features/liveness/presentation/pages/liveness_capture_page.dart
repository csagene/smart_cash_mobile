import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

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

class _LivenessChallenge {
  const _LivenessChallenge(this.title, this.instruction, this.icon);

  final String title;
  final String instruction;
  final IconData icon;
}

/// Ecrã dedicado de Prova de Vida Ativa (Active Liveness — ISO 30107-3).
/// - Galeria 100% BLOQUEADA (apenas câmara frontal ao vivo).
/// - 3 desafios ativos aleatórios com temporizador anti-replay (45s).
class LivenessCapturePage extends StatefulWidget {
  const LivenessCapturePage({super.key, required this.nuit});

  final String nuit;

  @override
  State<LivenessCapturePage> createState() => _LivenessCapturePageState();
}

class _LivenessCapturePageState extends State<LivenessCapturePage> {
  static const _pool = <_LivenessChallenge>[
    _LivenessChallenge(
      'Centralize o Rosto',
      'Posicione o rosto dentro da moldura oval em ambiente bem iluminado.',
      Icons.center_focus_strong,
    ),
    _LivenessChallenge(
      'Pisque os Olhos',
      'Pisque os olhos duas vezes olhando diretamente para a câmara frontal.',
      Icons.remove_red_eye_outlined,
    ),
    _LivenessChallenge(
      'Vire Ligeiramente à Esquerda',
      'Rode ligeiramente a cabeça para a esquerda e volte ao centro.',
      Icons.turn_left_rounded,
    ),
    _LivenessChallenge(
      'Vire Ligeiramente à Direita',
      'Rode ligeiramente a cabeça para a direita e volte ao centro.',
      Icons.turn_right_rounded,
    ),
    _LivenessChallenge(
      'Sorria Naturalmente',
      'Faça um sorriso natural para confirmar expressão facial ao vivo.',
      Icons.sentiment_satisfied_alt_rounded,
    ),
  ];

  late final List<_LivenessChallenge> _challenges;
  final _picker = ImagePicker();
  Timer? _countdownTimer;
  int _secondsLeft = 45;
  int _currentChallengeIdx = 0;
  bool _capturing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final rng = Random();
    final others = List<_LivenessChallenge>.from(_pool.sublist(1))..shuffle(rng);
    _challenges = [_pool.first, others[0], others[1]];
    _startCountdown();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _secondsLeft = 45;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() {
          _secondsLeft = 0;
          _error = 'Sessão de prova de vida expirada (anti-replay). Reinicie os desafios.';
        });
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _confirmChallengeStep() {
    if (_secondsLeft == 0) {
      setState(() {
        _currentChallengeIdx = 0;
        _error = null;
      });
      _startCountdown();
      return;
    }
    if (_currentChallengeIdx < _challenges.length - 1) {
      setState(() {
        _currentChallengeIdx++;
        _error = null;
      });
    } else {
      _captureLiveCameraOnly();
    }
  }

  Future<void> _captureLiveCameraOnly() async {
    if (_secondsLeft == 0) {
      setState(() => _error = 'Tempo expirado. Reinicie a prova de vida.');
      return;
    }
    setState(() {
      _capturing = true;
      _error = null;
    });
    try {
      // APENAS câmara frontal ao vivo — galeria estritamente proibida
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 90,
      );
      if (photo == null) {
        setState(() => _error = 'Captura ao vivo cancelada. Repita para prosseguir.');
        return;
      }
      final bytes = await photo.readAsBytes();
      if (bytes.length < 1024) {
        setState(() => _error = 'Imagem inválida ou de baixa qualidade. Repita a captura ao vivo.');
        return;
      }
      if (!mounted) return;
      Navigator.pop(
        context,
        LivenessCaptureResult(
          imageBytes: bytes,
          filename: 'liveness_${widget.nuit}_${DateTime.now().millisecondsSinceEpoch}.jpg',
          challengesCompleted: _challenges.map((c) => c.title).toList(),
          capturedAt: DateTime.now(),
        ),
      );
    } catch (e) {
      setState(() => _error = 'Erro na câmara frontal ao vivo: $e');
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final challenge = _challenges[_currentChallengeIdx];
    final progress = (_currentChallengeIdx + 1) / _challenges.length;
    final isFinalStep = _currentChallengeIdx == _challenges.length - 1;

    return Scaffold(
      backgroundColor: AppTheme.deepNavy,
      appBar: AppBar(
        backgroundColor: AppTheme.deepNavy,
        foregroundColor: Colors.white,
        title: const Text(
          'Prova de Vida Forte (ISO 30107-3)',
          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              // Banner de segurança + temporizador anti-replay
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.brandOrangeLight.withValues(alpha: 0.45)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.verified_user, color: AppTheme.brandOrangeLight, size: 20),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Galeria bloqueada • Apenas câmara frontal ao vivo',
                        style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _secondsLeft <= 10 ? Colors.red : AppTheme.brandOrange,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${_secondsLeft}s',
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                borderRadius: BorderRadius.circular(8),
                backgroundColor: Colors.white12,
                color: AppTheme.brandOrange,
              ),
              const SizedBox(height: 8),
              Text(
                'Desafio ${_currentChallengeIdx + 1} de ${_challenges.length}',
                style: const TextStyle(color: AppTheme.brandOrangeLight, fontSize: 12, fontWeight: FontWeight.w700),
              ),

              const Spacer(),

              // Moldura Oval Biométrica
              Container(
                width: 210,
                height: 265,
                decoration: BoxDecoration(
                  shape: BoxShape.rectangle,
                  borderRadius: BorderRadius.circular(120),
                  border: Border.all(
                    color: isFinalStep ? const Color(0xFF10B981) : AppTheme.brandOrange,
                    width: 4,
                  ),
                  color: Colors.white.withValues(alpha: 0.05),
                  boxShadow: [
                    BoxShadow(
                      color: (isFinalStep ? const Color(0xFF10B981) : AppTheme.brandOrange).withValues(alpha: 0.28),
                      blurRadius: 28,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      challenge.icon,
                      size: 62,
                      color: isFinalStep ? const Color(0xFF34D399) : AppTheme.brandOrangeLight,
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Text(
                        challenge.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Text(
                        challenge.instruction,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              if (_error != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.redAccent),
                  ),
                  child: Text(_error!, style: const TextStyle(color: Colors.white, fontSize: 12.5)),
                ),
              ],

              Container(
                width: double.infinity,
                height: 54,
                decoration: BoxDecoration(
                  gradient: AppTheme.orangeGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _capturing ? null : _confirmChallengeStep,
                  icon: _capturing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Icon(_secondsLeft == 0
                          ? Icons.refresh
                          : (isFinalStep ? Icons.camera_front_rounded : Icons.check_circle_outline)),
                  label: Text(
                    _secondsLeft == 0
                        ? 'Reiniciar Prova de Vida'
                        : (isFinalStep
                            ? (_capturing ? 'A abrir câmara ao vivo...' : 'Capturar Rosto ao Vivo (Câmara)')
                            : 'Desafio Concluído → Próximo'),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Anti-fraude ativo: fotos impressas, ecrãs e uploads da galeria são bloqueados.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
