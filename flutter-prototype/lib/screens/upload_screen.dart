import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../providers/auth_provider.dart';

class UploadScreen extends StatefulWidget {
  final String videoPath;
  const UploadScreen({super.key, required this.videoPath});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  double _uploadProgress = 0.0;
  UploadState _state = UploadState.preview;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
  }

  Future<void> _startUpload() async {
    setState(() {
      _state = UploadState.uploading;
      _uploadProgress = 0.0;
    });

    final auth = context.read<AuthProvider>();
    final api  = ApiService();

    try {
      final jobId = await api.uploadVideo(
        videoPath: widget.videoPath,
        token: auth.token ?? '',
        onProgress: (sent, total) {
          if (!mounted) return;
          setState(() => _uploadProgress = sent / total);
        },
      );

      if (!mounted) return;
      setState(() => _state = UploadState.done);
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      context.go('/processing', extra: jobId);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _state = UploadState.error;
        _errorMessage = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const SizedBox(height: 24),

              // Header
              Row(
                children: [
                  if (_state == UploadState.preview)
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded),
                      onPressed: () => context.go('/camera'),
                      padding: EdgeInsets.zero,
                    ),
                  const SizedBox(width: 4),
                  Text(
                    _state == UploadState.preview
                        ? 'Tu video está listo'
                        : _state == UploadState.uploading
                            ? 'Subiendo video...'
                            : _state == UploadState.done
                                ? '¡Listo!'
                                : 'Error al subir',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ],
              ).animate().fadeIn(),

              const SizedBox(height: 32),

              // Vista previa del video
              Expanded(
                child: _VideoPreviewCard(videoPath: widget.videoPath),
              ),

              const SizedBox(height: 24),

              // Metadata del video
              _VideoMetadata(videoPath: widget.videoPath)
                  .animate(delay: 200.ms).slideY(begin: 0.2).fadeIn(),

              const SizedBox(height: 24),

              // Estado de upload
              if (_state == UploadState.uploading) ...[
                _UploadProgress(progress: _uploadProgress)
                    .animate().fadeIn(),
                const SizedBox(height: 24),
              ],

              if (_state == UploadState.error) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.red.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded,
                          color: Colors.redAccent),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _errorMessage ?? 'Error desconocido',
                          style: const TextStyle(color: Colors.redAccent),
                        ),
                      ),
                    ],
                  ),
                ).animate().shake(),
                const SizedBox(height: 16),
              ],

              // Botones de acción
              if (_state == UploadState.preview || _state == UploadState.error)
                Column(
                  children: [
                    ElevatedButton.icon(
                      onPressed: _startUpload,
                      icon: const Icon(Icons.cloud_upload_rounded),
                      label: Text(_state == UploadState.error
                          ? 'Reintentar'
                          : 'Enviar para procesar'),
                    ).animate(delay: 300.ms).slideY(begin: 0.2).fadeIn(),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/camera'),
                      icon: const Icon(Icons.videocam_rounded),
                      label: const Text('Grabar de nuevo'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 56),
                        foregroundColor: Colors.white60,
                        side: const BorderSide(color: Colors.white24),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                    ).animate(delay: 380.ms).slideY(begin: 0.2).fadeIn(),
                  ],
                ),

              if (_state == UploadState.uploading)
                OutlinedButton(
                  onPressed: () {
                    setState(() => _state = UploadState.preview);
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 52),
                    foregroundColor: Colors.white54,
                    side: const BorderSide(color: Colors.white24),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text('Cancelar'),
                ).animate().fadeIn(),

              if (_state == UploadState.done)
                Column(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF00E5CC).withOpacity(0.15),
                      ),
                      child: const Icon(Icons.check_rounded,
                          color: Color(0xFF00E5CC), size: 36),
                    )
                        .animate()
                        .scale(begin: const Offset(0.5, 0.5),
                               duration: 400.ms, curve: Curves.elasticOut),
                    const SizedBox(height: 16),
                    Text('Video enviado correctamente',
                        style: Theme.of(context)
                            .textTheme
                            .bodyLarge
                            ?.copyWith(color: const Color(0xFF00E5CC))),
                  ],
                ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

enum UploadState { preview, uploading, done, error }

// ─── Subwidgets ─────────────────────────────────────────────────────────────

class _VideoPreviewCard extends StatelessWidget {
  final String videoPath;
  const _VideoPreviewCard({required this.videoPath});

  @override
  Widget build(BuildContext context) {
    final fileExists = File(videoPath).existsSync();
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            if (fileExists)
              const Center(
                // En producción: VideoPlayer(controller)
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.play_circle_fill_rounded,
                        size: 64, color: Color(0xFF6C63FF)),
                    SizedBox(height: 12),
                    Text('Video grabado — 30 seg',
                        style: TextStyle(color: Colors.white60)),
                  ],
                ),
              )
            else
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.videocam_off_rounded,
                        size: 52, color: Colors.white.withOpacity(0.2)),
                    const SizedBox(height: 12),
                    Text('Preview no disponible en prototipo',
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.3),
                            fontSize: 13)),
                  ],
                ),
              ),
            // Badge 360°
            Positioned(
              top: 14,
              right: 14,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6C63FF), Color(0xFF00E5CC)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('360°',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12)),
              ),
            ),
          ],
        ),
      ),
    ).animate(delay: 100.ms).fadeIn().scale(begin: const Offset(0.95, 0.95));
  }
}

class _VideoMetadata extends StatelessWidget {
  final String videoPath;
  const _VideoMetadata({required this.videoPath});

  @override
  Widget build(BuildContext context) {
    final filename = videoPath.split('/').last;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.video_file_rounded,
              color: Color(0xFF6C63FF), size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(filename,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                const Text('Duración: 30 seg · Video 360° HD',
                    style: TextStyle(color: Colors.white38, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UploadProgress extends StatelessWidget {
  final double progress;
  const _UploadProgress({required this.progress});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Subiendo video...',
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(color: Colors.white70, fontSize: 14)),
            Text('${(progress * 100).toInt()}%',
                style: const TextStyle(
                    color: Color(0xFF6C63FF), fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: Colors.white12,
            valueColor: const AlwaysStoppedAnimation(Color(0xFF6C63FF)),
          ),
        ),
        const SizedBox(height: 10),
        Text('Por favor, mantén la app abierta mientras se sube el video.',
            style: TextStyle(color: Colors.white.withOpacity(0.35), fontSize: 12)),
      ],
    );
  }
}
