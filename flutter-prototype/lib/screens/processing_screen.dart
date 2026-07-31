import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../services/api_service.dart';

class ProcessingScreen extends StatefulWidget {
  final String jobId;
  const ProcessingScreen({super.key, required this.jobId});

  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen>
    with TickerProviderStateMixin {
  late AnimationController _spinCtrl;
  late AnimationController _pulseCtrl;

  Timer? _pollTimer;
  JobStatus _status = JobStatus.queued;
  int _pollCount    = 0;
  String? _modelUrl;
  String? _errorMsg;

  // Pasos del proceso
  final List<_ProcessStep> _steps = [
    _ProcessStep('Analizando video 360°',    Icons.videocam_rounded),
    _ProcessStep('Extrayendo fotogramas',    Icons.photo_library_rounded),
    _ProcessStep('Reconstrucción 3D (NeRF)', Icons.view_in_ar_rounded),
    _ProcessStep('Generando malla 3D',       Icons.grid_3x3_rounded),
    _ProcessStep('Aplicando texturas',       Icons.texture_rounded),
    _ProcessStep('Optimizando modelo',       Icons.tune_rounded),
  ];
  int _currentStep = 0;

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _startPolling();
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      if (!mounted) return;
      _pollCount++;

      // Simular avance de pasos durante el polling
      if (_pollCount <= _steps.length) {
        setState(() => _currentStep = _pollCount - 1);
      }

      try {
        final api    = ApiService();
        final result = await api.checkJobStatus(widget.jobId);

        if (!mounted) return;

        if (result['status'] == 'completed') {
          _pollTimer?.cancel();
          setState(() {
            _status   = JobStatus.completed;
            _modelUrl = result['modelUrl'] as String?;
          });
          await Future.delayed(const Duration(milliseconds: 1000));
          if (mounted) context.go('/viewer', extra: _modelUrl);

        } else if (result['status'] == 'failed') {
          _pollTimer?.cancel();
          setState(() {
            _status   = JobStatus.failed;
            _errorMsg = result['error'] as String? ?? 'El procesamiento falló';
          });

        } else {
          setState(() => _status = JobStatus.processing);
        }
      } catch (e) {
        // Silencioso en polling — no interrumpir la UI por errores de red
      }
    });
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    _pulseCtrl.dispose();
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            children: [
              // Header
              Row(
                children: [
                  Text(
                    _status == JobStatus.completed
                        ? '¡Modelo listo! 🎉'
                        : _status == JobStatus.failed
                            ? 'Error en procesamiento'
                            : 'Procesando tu avatar',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ],
              ).animate().fadeIn(),

              const SizedBox(height: 8),

              Text(
                _status == JobStatus.failed
                    ? _errorMsg ?? 'Ocurrió un error'
                    : 'Esto puede tomar 2-5 minutos. Puedes cerrar la app.',
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(color: Colors.white38, fontSize: 13),
              ).animate(delay: 100.ms).fadeIn(),

              const SizedBox(height: 48),

              // Esfera 3D animada
              Expanded(
                flex: 2,
                child: Center(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_spinCtrl, _pulseCtrl]),
                    builder: (_, __) {
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          // Aura exterior
                          Container(
                            width: 200 + _pulseCtrl.value * 16,
                            height: 200 + _pulseCtrl.value * 16,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF6C63FF)
                                  .withOpacity(0.07 + _pulseCtrl.value * 0.05),
                            ),
                          ),
                          // Aura media
                          Container(
                            width: 160 + _pulseCtrl.value * 10,
                            height: 160 + _pulseCtrl.value * 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF6C63FF)
                                  .withOpacity(0.10 + _pulseCtrl.value * 0.05),
                            ),
                          ),
                          // Esfera principal
                          Container(
                            width: 130,
                            height: 130,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: SweepGradient(
                                transform: GradientRotation(
                                    _spinCtrl.value * 2 * 3.14159),
                                colors: const [
                                  Color(0xFF6C63FF),
                                  Color(0xFF9C95FF),
                                  Color(0xFF00E5CC),
                                  Color(0xFF6C63FF),
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF6C63FF)
                                      .withOpacity(0.45),
                                  blurRadius: 40,
                                  spreadRadius: 10,
                                ),
                              ],
                            ),
                            child: const Center(
                              child: Icon(Icons.view_in_ar_rounded,
                                  size: 52, color: Colors.white),
                            ),
                          ),
                          // Anillo giratorio
                          SizedBox(
                            width: 160,
                            height: 160,
                            child: CircularProgressIndicator(
                              value: _status == JobStatus.completed ? 1.0 : null,
                              strokeWidth: 2,
                              color: const Color(0xFF00E5CC).withOpacity(0.5),
                              backgroundColor: Colors.transparent,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),

              const SizedBox(height: 36),

              // Lista de pasos
              Expanded(
                flex: 3,
                child: ListView.separated(
                  itemCount: _steps.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (ctx, i) {
                    final done    = i < _currentStep;
                    final active  = i == _currentStep;
                    final pending = i > _currentStep;
                    return _StepTile(
                      step: _steps[i],
                      done: done,
                      active: active && _status != JobStatus.failed,
                      pending: pending,
                    ).animate(delay: Duration(milliseconds: i * 80)).slideX(begin: 0.15).fadeIn();
                  },
                ),
              ),

              const SizedBox(height: 20),

              // ID del job
              Text('Job ID: ${widget.jobId}',
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.2), fontSize: 11)),

              const SizedBox(height: 16),

              if (_status == JobStatus.failed)
                ElevatedButton.icon(
                  onPressed: () => context.go('/home'),
                  icon: const Icon(Icons.home_rounded),
                  label: const Text('Volver al inicio'),
                ).animate().shake(),
            ],
          ),
        ),
      ),
    );
  }
}

enum JobStatus { queued, processing, completed, failed }

class _ProcessStep {
  final String label;
  final IconData icon;
  const _ProcessStep(this.label, this.icon);
}

class _StepTile extends StatelessWidget {
  final _ProcessStep step;
  final bool done;
  final bool active;
  final bool pending;
  const _StepTile(
      {required this.step,
      required this.done,
      required this.active,
      required this.pending});

  @override
  Widget build(BuildContext context) {
    Color iconBg;
    Color iconFg;
    Widget leading;

    if (done) {
      iconBg = const Color(0xFF00E5CC).withOpacity(0.15);
      iconFg = const Color(0xFF00E5CC);
      leading = Icon(Icons.check_rounded, color: iconFg, size: 18);
    } else if (active) {
      iconBg = const Color(0xFF6C63FF).withOpacity(0.2);
      iconFg = const Color(0xFF6C63FF);
      leading = SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: iconFg,
        ),
      );
    } else {
      iconBg = Colors.white.withOpacity(0.05);
      iconFg = Colors.white24;
      leading = Icon(step.icon, color: iconFg, size: 18);
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: active
            ? const Color(0xFF6C63FF).withOpacity(0.08)
            : const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: active
              ? const Color(0xFF6C63FF).withOpacity(0.3)
              : Colors.white.withOpacity(0.06),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(shape: BoxShape.circle, color: iconBg),
            child: Center(child: leading),
          ),
          const SizedBox(width: 14),
          Text(
            step.label,
            style: TextStyle(
              color: pending ? Colors.white30 : Colors.white,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              fontSize: 14,
            ),
          ),
          const Spacer(),
          if (done)
            const Icon(Icons.check_circle_rounded,
                color: Color(0xFF00E5CC), size: 18),
        ],
      ),
    );
  }
}
