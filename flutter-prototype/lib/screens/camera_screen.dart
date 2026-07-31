import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../widgets/circular_guide_painter.dart';
import '../widgets/countdown_timer_widget.dart';

// ─── Duración total de grabación ───────────────────────────────────────────
const int _kRecordingSeconds = 30;

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with TickerProviderStateMixin {
  // Cámara
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  bool _isCameraReady  = false;
  bool _isRecording    = false;
  bool _isFront        = true;

  // Countdown
  int _secondsLeft = _kRecordingSeconds;
  Timer? _timer;

  // Progreso del arco
  double _progress = 0.0; // 0.0 → 1.0

  // Animación del pulso
  late AnimationController _pulseCtrl;
  late AnimationController _rotateCtrl;

  // Instrucciones de rotación
  int _instructionStep = 0;
  final List<String> _instructions = [
    'Mantén el teléfono frente a ti\ny gira lentamente',
    'Gira hacia tu derecha →',
    'Continúa girando →',
    'Ya casi terminas →',
    '¡Sigue adelante!',
  ];

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _rotateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: _kRecordingSeconds),
    );
    _initCamera();
  }

  Future<void> _initCamera() async {
    _cameras = await availableCameras();
    if (_cameras.isEmpty) return;

    final desc = _isFront
        ? _cameras.firstWhere(
            (c) => c.lensDirection == CameraLensDirection.front,
            orElse: () => _cameras.first)
        : _cameras.firstWhere(
            (c) => c.lensDirection == CameraLensDirection.back,
            orElse: () => _cameras.first);

    _controller = CameraController(
      desc,
      ResolutionPreset.high,
      enableAudio: true,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );

    await _controller!.initialize();
    if (!mounted) return;
    setState(() => _isCameraReady = true);
  }

  Future<void> _toggleCamera() async {
    if (_isRecording) return;
    setState(() {
      _isFront = !_isFront;
      _isCameraReady = false;
    });
    await _controller?.dispose();
    await _initCamera();
  }

  Future<void> _startRecording() async {
    if (!_isCameraReady || _controller == null) return;
    await _controller!.startVideoRecording();

    setState(() {
      _isRecording   = true;
      _secondsLeft   = _kRecordingSeconds;
      _progress      = 0.0;
      _instructionStep = 0;
    });

    _rotateCtrl.forward(from: 0);

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        _secondsLeft--;
        _progress = 1 - (_secondsLeft / _kRecordingSeconds);
        _instructionStep = ((_kRecordingSeconds - _secondsLeft) ~/
            (_kRecordingSeconds ~/ _instructions.length))
            .clamp(0, _instructions.length - 1);
      });

      if (_secondsLeft <= 0) {
        t.cancel();
        _stopRecording();
      }
    });
  }

  Future<void> _stopRecording() async {
    if (!_isRecording) return;
    _timer?.cancel();
    _rotateCtrl.stop();

    final file = await _controller!.stopVideoRecording();
    setState(() => _isRecording = false);

    if (!mounted) return;
    context.go('/upload', extra: file.path);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseCtrl.dispose();
    _rotateCtrl.dispose();
    _controller?.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Preview de cámara ──────────────────────────────────────
          if (_isCameraReady && _controller != null)
            Positioned.fill(
              child: CameraPreview(_controller!),
            )
          else
            Container(color: Colors.black),

          // ── Guía circular 360° ────────────────────────────────────
          Positioned.fill(
            child: CustomPaint(
              painter: CircularGuidePainter(
                progress: _progress,
                isRecording: _isRecording,
                pulseValue: _pulseCtrl.value,
              ),
              child: AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (_, __) => const SizedBox.expand(),
              ),
            ),
          ),

          // ── Barra superior ────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Botón volver
                  if (!_isRecording)
                    _CircleBtn(
                      icon: Icons.arrow_back_ios_new_rounded,
                      onTap: () => context.go('/home'),
                    ).animate().fadeIn()
                  else
                    const SizedBox(width: 46),

                  // Timer central
                  if (_isRecording)
                    CountdownTimerWidget(seconds: _secondsLeft)
                        .animate()
                        .scale(begin: const Offset(0.7, 0.7)),

                  // Flip cámara
                  if (!_isRecording)
                    _CircleBtn(
                      icon: Icons.flip_camera_ios_outlined,
                      onTap: _toggleCamera,
                    ).animate().fadeIn()
                  else
                    const SizedBox(width: 46),
                ],
              ),
            ),
          ),

          // ── Instrucción animada ───────────────────────────────────
          if (_isRecording)
            Positioned(
              top: size.height * 0.14,
              left: 0,
              right: 0,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                transitionBuilder: (child, anim) =>
                    FadeTransition(opacity: anim, child: child),
                child: Text(
                  _instructions[_instructionStep],
                  key: ValueKey(_instructionStep),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                    shadows: [Shadow(color: Colors.black54, blurRadius: 12)],
                  ),
                ),
              ),
            ),

          // ── Indicador de pasos (arcos parciales) ──────────────────
          if (_isRecording)
            Positioned(
              bottom: size.height * 0.28,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_instructions.length, (i) {
                  final active = i == _instructionStep;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 20 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active
                          ? const Color(0xFF6C63FF)
                          : Colors.white.withOpacity(0.35),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ),

          // ── Tip inicial (antes de grabar) ─────────────────────────
          if (!_isRecording)
            Positioned(
              bottom: size.height * 0.28,
              left: 32,
              right: 32,
              child: Column(
                children: [
                  Text(
                    'Coloca tu cara dentro del círculo\ny gira 360° lentamente',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      shadows: const [
                        Shadow(color: Colors.black54, blurRadius: 10)
                      ],
                    ),
                  ).animate().fadeIn(delay: 400.ms),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _Chip(icon: Icons.timer_outlined, label: '30 seg'),
                      const SizedBox(width: 10),
                      _Chip(icon: Icons.rotate_right_rounded, label: 'Gira 360°'),
                      const SizedBox(width: 10),
                      _Chip(icon: Icons.view_in_ar_rounded, label: 'Modelo 3D'),
                    ],
                  ).animate(delay: 550.ms).fadeIn().slideY(begin: 0.15),
                ],
              ),
            ),

          // ── Botón de grabación ────────────────────────────────────
          Positioned(
            bottom: 56,
            left: 0,
            right: 0,
            child: Center(
              child: _RecordButton(
                isRecording: _isRecording,
                onTap: _isRecording ? _stopRecording : _startRecording,
              ).animate().scale(begin: const Offset(0.8, 0.8), delay: 200.ms),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Widgets auxiliares ─────────────────────────────────────────────────────

class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withOpacity(0.45),
          border: Border.all(color: Colors.white24),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

class _RecordButton extends StatelessWidget {
  final bool isRecording;
  final VoidCallback onTap;
  const _RecordButton({required this.isRecording, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: isRecording
                  ? Colors.red.withOpacity(0.6)
                  : const Color(0xFF6C63FF).withOpacity(0.5),
              blurRadius: 24,
              spreadRadius: 4,
            )
          ],
        ),
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            width: isRecording ? 28 : 60,
            height: isRecording ? 28 : 60,
            decoration: BoxDecoration(
              color: isRecording ? Colors.red : const Color(0xFF6C63FF),
              borderRadius:
                  BorderRadius.circular(isRecording ? 6 : 30),
            ),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Chip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.45),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white70, size: 13),
          const SizedBox(width: 4),
          Text(label,
              style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
