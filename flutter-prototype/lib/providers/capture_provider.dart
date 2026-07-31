import 'package:flutter/material.dart';
import '../services/api_service.dart';

class CaptureProvider extends ChangeNotifier {
  final _api = ApiService();

  String?  _currentJobId;
  String?  _latestModelUrl;
  JobState _jobState = JobState.idle;

  // Lista de modelos 3D ya generados (historial del usuario)
  List<Map<String, dynamic>> _pastModels = [];

  String?  get currentJobId    => _currentJobId;
  String?  get latestModelUrl  => _latestModelUrl;
  JobState get jobState        => _jobState;
  List<Map<String, dynamic>> get pastModels => List.unmodifiable(_pastModels);

  // ── Iniciar job de generación ──────────────────────────────────
  void setJobId(String jobId) {
    _currentJobId = jobId;
    _jobState     = JobState.processing;
    notifyListeners();
  }

  // ── Actualizar estado del job ──────────────────────────────────
  void setJobCompleted(String modelUrl) {
    _latestModelUrl = modelUrl;
    _jobState       = JobState.completed;
    _pastModels.insert(0, {
      'id':       _currentJobId ?? DateTime.now().millisecondsSinceEpoch.toString(),
      'name':     'Avatar ${DateTime.now().day}/${DateTime.now().month}',
      'modelUrl': modelUrl,
      'date':     _formatDate(DateTime.now()),
    });
    notifyListeners();
  }

  void setJobFailed() {
    _jobState = JobState.failed;
    notifyListeners();
  }

  void reset() {
    _currentJobId   = null;
    _latestModelUrl = null;
    _jobState       = JobState.idle;
    notifyListeners();
  }

  // ── Cargar historial desde el servidor ────────────────────────
  Future<void> loadUserModels(String token) async {
    try {
      final models = await _api.getUserModels(token);
      _pastModels = models.map((m) => {
        'id':       m.id,
        'name':     m.name,
        'modelUrl': m.modelUrl,
        'date':     m.date,
      }).toList();
      notifyListeners();
    } catch (_) {
      // Silencioso — historial se carga en segundo plano
    }
  }

  // ── Helpers ───────────────────────────────────────────────────
  String _formatDate(DateTime dt) {
    const months = [
      '', 'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic'
    ];
    return '${dt.day} ${months[dt.month]} ${dt.year}';
  }
}

enum JobState { idle, processing, completed, failed }
