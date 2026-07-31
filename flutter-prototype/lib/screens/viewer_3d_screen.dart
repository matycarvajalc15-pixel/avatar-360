import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
// import 'package:model_viewer_plus/model_viewer_plus.dart'; // Descomentar en producción

class Viewer3DScreen extends StatefulWidget {
  final String modelUrl;
  const Viewer3DScreen({super.key, required this.modelUrl});

  @override
  State<Viewer3DScreen> createState() => _Viewer3DScreenState();
}

class _Viewer3DScreenState extends State<Viewer3DScreen>
    with TickerProviderStateMixin {
  bool _autoRotate  = true;
  bool _showWireframe = false;
  bool _showControls  = true;
  double _ambientLight = 0.7;

  late AnimationController _spinCtrl;

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF08080F),
      body: Stack(
        children: [
          // ── Visor 3D ──────────────────────────────────────────────────
          Positioned.fill(
            child: _build3DViewer(),
          ),

          // ── Barra superior ────────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  _GlassBtn(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: () => context.go('/home'),
                  ).animate().fadeIn(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Mi Avatar 3D',
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontSize: 18, color: Colors.white),
                    ).animate(delay: 100.ms).fadeIn(),
                  ),
                  _GlassBtn(
                    icon: Icons.share_rounded,
                    onTap: _shareModel,
                  ).animate(delay: 150.ms).fadeIn(),
                  const SizedBox(width: 10),
                  _GlassBtn(
                    icon: Icons.download_rounded,
                    onTap: _downloadModel,
                  ).animate(delay: 200.ms).fadeIn(),
                ],
              ),
            ),
          ),

          // ── Panel de controles (lateral derecho) ─────────────────────
          if (_showControls)
            Positioned(
              right: 16,
              top: MediaQuery.of(context).size.height * 0.25,
              child: _ControlsPanel(
                autoRotate: _autoRotate,
                showWireframe: _showWireframe,
                ambientLight: _ambientLight,
                onAutoRotateToggle: () =>
                    setState(() => _autoRotate = !_autoRotate),
                onWireframeToggle: () =>
                    setState(() => _showWireframe = !_showWireframe),
                onLightChanged: (v) => setState(() => _ambientLight = v),
              ).animate(delay: 400.ms).slideX(begin: 0.3).fadeIn(),
            ),

          // ── Botón para mostrar/ocultar controles ─────────────────────
          Positioned(
            right: 16,
            top: MediaQuery.of(context).size.height * 0.20,
            child: GestureDetector(
              onTap: () => setState(() => _showControls = !_showControls),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.12),
                  border: Border.all(color: Colors.white24),
                ),
                child: Icon(
                  _showControls
                      ? Icons.tune_rounded
                      : Icons.tune_rounded,
                  color: _showControls
                      ? const Color(0xFF6C63FF)
                      : Colors.white60,
                  size: 18,
                ),
              ),
            ).animate(delay: 350.ms).fadeIn(),
          ),

          // ── Instrucciones gesture ─────────────────────────────────────
          Positioned(
            bottom: 140,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                _GestureHint(icon: Icons.touch_app_rounded, label: 'Rotar'),
                SizedBox(width: 20),
                _GestureHint(icon: Icons.pinch_rounded, label: 'Zoom'),
                SizedBox(width: 20),
                _GestureHint(
                    icon: Icons.open_with_rounded, label: 'Mover'),
              ],
            ).animate(delay: 600.ms).fadeIn(),
          ),

          // ── Barra de acciones inferior ────────────────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _BottomActionBar(
              onNewCapture: () => context.go('/camera'),
              onDownload:   _downloadModel,
              onShare:      _shareModel,
            ).animate(delay: 500.ms).slideY(begin: 0.3).fadeIn(),
          ),
        ],
      ),
    );
  }

  Widget _build3DViewer() {
    // ── En producción, usar ModelViewer ───────────────────────────────
    // return ModelViewer(
    //   src: widget.modelUrl,
    //   alt: "Avatar 3D",
    //   ar: true,
    //   autoRotate: _autoRotate,
    //   cameraControls: true,
    //   shadowIntensity: 1,
    //   environmentImage: 'neutral',
    //   exposure: _ambientLight.toString(),
    // );

    // ── Placeholder visual para el prototipo ──────────────────────────
    return AnimatedBuilder(
      animation: _spinCtrl,
      builder: (_, __) {
        return Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.2),
              radius: 1.2,
              colors: [Color(0xFF1A1040), Color(0xFF08080F)],
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Grid de fondo (perspectiva 3D)
              CustomPaint(
                size: Size.infinite,
                painter: _GridPainter(offset: _spinCtrl.value),
              ),

              // Figura humana 3D simulada
              Transform.rotate(
                angle: _spinCtrl.value * 2 * 3.14159,
                child: Container(
                  width: 180,
                  height: 340,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(90),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: _showWireframe
                          ? [
                              Colors.transparent,
                              Colors.transparent,
                            ]
                          : [
                              const Color(0xFF6C63FF).withOpacity(0.8),
                              const Color(0xFF00E5CC).withOpacity(0.6),
                            ],
                    ),
                    border: _showWireframe
                        ? Border.all(color: const Color(0xFF00E5CC), width: 1.5)
                        : null,
                    boxShadow: _showWireframe
                        ? []
                        : [
                            BoxShadow(
                              color: const Color(0xFF6C63FF).withOpacity(0.5),
                              blurRadius: 60,
                              spreadRadius: 10,
                            )
                          ],
                  ),
                  child: const Center(
                    child: Icon(Icons.person_rounded,
                        size: 120, color: Colors.white70),
                  ),
                ),
              ),

              // Indicador "rotate" central
              if (_autoRotate)
                Positioned(
                  top: MediaQuery.of(context).size.height * 0.75,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.rotate_right_rounded,
                            color: Colors.white54, size: 14),
                        const SizedBox(width: 5),
                        Text('Auto-rotación activa',
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.5),
                                fontSize: 11)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _shareModel() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A2E),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Compartir Avatar',
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontSize: 18)),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _ShareOption(icon: Icons.link_rounded, label: 'Copiar link'),
                _ShareOption(icon: Icons.message_rounded, label: 'Mensaje'),
                _ShareOption(icon: Icons.share_rounded, label: 'Más'),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _downloadModel() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.download_rounded, color: Colors.white),
            SizedBox(width: 12),
            Text('Descargando modelo 3D...'),
          ],
        ),
        backgroundColor: const Color(0xFF6C63FF),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

// ─── Subwidgets ─────────────────────────────────────────────────────────────

class _GlassBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _GlassBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(0.1),
          border: Border.all(color: Colors.white.withOpacity(0.2)),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

class _ControlsPanel extends StatelessWidget {
  final bool autoRotate;
  final bool showWireframe;
  final double ambientLight;
  final VoidCallback onAutoRotateToggle;
  final VoidCallback onWireframeToggle;
  final ValueChanged<double> onLightChanged;

  const _ControlsPanel({
    required this.autoRotate,
    required this.showWireframe,
    required this.ambientLight,
    required this.onAutoRotateToggle,
    required this.onWireframeToggle,
    required this.onLightChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.65),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Controles',
              style: TextStyle(
                  color: Colors.white60,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1)),
          const SizedBox(height: 12),
          _ToggleRow(
            label: 'Auto-rotar',
            value: autoRotate,
            onToggle: onAutoRotateToggle,
          ),
          const SizedBox(height: 8),
          _ToggleRow(
            label: 'Wireframe',
            value: showWireframe,
            onToggle: onWireframeToggle,
          ),
          const SizedBox(height: 12),
          const Text('Luz ambiental',
              style: TextStyle(color: Colors.white54, fontSize: 11)),
          const SizedBox(height: 6),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              thumbColor: const Color(0xFF6C63FF),
              activeTrackColor: const Color(0xFF6C63FF),
              inactiveTrackColor: Colors.white12,
              thumbShape:
                  const RoundSliderThumbShape(enabledThumbRadius: 8),
              trackHeight: 3,
              overlayShape: SliderComponentShape.noOverlay,
            ),
            child: Slider(
              value: ambientLight,
              min: 0.1,
              max: 1.0,
              onChanged: onLightChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String label;
  final bool value;
  final VoidCallback onToggle;
  const _ToggleRow(
      {required this.label, required this.value, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style:
                const TextStyle(color: Colors.white70, fontSize: 12)),
        GestureDetector(
          onTap: onToggle,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 36,
            height: 20,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: value
                  ? const Color(0xFF6C63FF)
                  : Colors.white.withOpacity(0.15),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 200),
              alignment:
                  value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 16,
                height: 16,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: const BoxDecoration(
                    shape: BoxShape.circle, color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GestureHint extends StatelessWidget {
  final IconData icon;
  final String label;
  const _GestureHint({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.white30, size: 20),
        const SizedBox(height: 4),
        Text(label,
            style:
                const TextStyle(color: Colors.white30, fontSize: 10)),
      ],
    );
  }
}

class _BottomActionBar extends StatelessWidget {
  final VoidCallback onNewCapture;
  final VoidCallback onDownload;
  final VoidCallback onShare;
  const _BottomActionBar(
      {required this.onNewCapture,
      required this.onDownload,
      required this.onShare});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).padding.bottom + 20,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            const Color(0xFF08080F),
            const Color(0xFF08080F).withOpacity(0.85),
            Colors.transparent,
          ],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: onNewCapture,
              icon: const Icon(Icons.videocam_rounded, size: 18),
              label: const Text('Nueva captura'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6C63FF),
                minimumSize: const Size(0, 52),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          _ActionBtn(icon: Icons.download_rounded, onTap: onDownload),
          const SizedBox(width: 10),
          _ActionBtn(icon: Icons.share_rounded, onTap: onShare),
        ],
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _ActionBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white12),
        ),
        child: Icon(icon, color: Colors.white70, size: 20),
      ),
    );
  }
}

class _ShareOption extends StatelessWidget {
  final IconData icon;
  final String label;
  const _ShareOption({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF6C63FF).withOpacity(0.15),
          ),
          child: Icon(icon, color: const Color(0xFF6C63FF), size: 24),
        ),
        const SizedBox(height: 8),
        Text(label,
            style: const TextStyle(color: Colors.white60, fontSize: 12)),
      ],
    );
  }
}

/// Pinta una cuadrícula de perspectiva animada como fondo del visor
class _GridPainter extends CustomPainter {
  final double offset;
  _GridPainter({required this.offset});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF6C63FF).withOpacity(0.06)
      ..strokeWidth = 0.8;

    const cols = 12;
    const rows = 12;
    final cx = size.width  / 2;
    final cy = size.height * 0.9;
    final dx = size.width  / cols;
    final dy = size.height / rows;

    // Perspectiva horizontal
    for (var i = 0; i <= cols; i++) {
      final x = i * dx;
      canvas.drawLine(Offset(x, 0), Offset(cx + (x - cx) * 0.1, cy), paint);
    }
    // Perspectiva vertical
    for (var j = 0; j <= rows; j++) {
      final t = (j / rows + offset) % 1.0;
      final y = t * cy;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.offset != offset;
}
