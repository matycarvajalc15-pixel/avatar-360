# Avatar 360 — Prototipo Flutter

Aplicación móvil (Android & iOS) que permite al usuario grabar un video de 360° de sí mismo durante 30 segundos, enviarlo a un servidor para generar un modelo 3D, y visualizarlo directamente en la app.

---

## 📁 Estructura del proyecto

```
flutter-prototype/
├── pubspec.yaml                   # Dependencias y assets
├── android/
│   └── app/src/main/
│       └── AndroidManifest.xml   # Permisos Android (cámara, micrófono, internet)
├── ios/
│   └── Runner/
│       └── Info.plist            # Permisos iOS
└── lib/
    ├── main.dart                 # Punto de entrada, tema, enrutador (go_router)
    ├── providers/
    │   ├── auth_provider.dart    # Estado de autenticación (JWT, sesión persistida)
    │   └── capture_provider.dart # Estado de captura, jobs y modelos generados
    ├── services/
    │   └── api_service.dart      # HTTP/API: auth, upload video, polling de jobs
    ├── screens/
    │   ├── splash_screen.dart    # Pantalla de bienvenida con animación
    │   ├── login_screen.dart     # Formulario de inicio de sesión
    │   ├── register_screen.dart  # Formulario de registro de cuenta
    │   ├── home_screen.dart      # Dashboard con CTA y galería de avatares
    │   ├── camera_screen.dart    # ⭐ Captura 360° con guía circular animada
    │   ├── upload_screen.dart    # Preview del video + progreso de subida
    │   ├── processing_screen.dart# Polling del job con pasos de NeRF animados
    │   └── viewer_3d_screen.dart # Visualizador 3D con controles
    └── widgets/
        ├── circular_guide_painter.dart  # ⭐ CustomPainter del arco 360°
        ├── countdown_timer_widget.dart  # Timer durante grabación
        └── gradient_button.dart         # Botón con gradiente reutilizable
```

---

## 🔄 Flujo de la aplicación

```
Splash → Login / Registro
           ↓
         Home (dashboard)
           ↓
       [Botón "Nuevo Avatar 360°"]
           ↓
       Camera Screen          ← Guía circular + timer 30 seg
           ↓ (video grabado)
       Upload Screen          ← Preview + barra de progreso de subida
           ↓ (video enviado)
       Processing Screen      ← Pasos animados: NeRF → malla → texturas
           ↓ (job completado)
       Viewer 3D Screen       ← Modelo 3D interactivo (rotación, zoom, wireframe)
```

---

## 🎯 Pantallas principales

### 1. `camera_screen.dart` — Captura 360°
- Acceso a la cámara frontal/trasera con `package:camera`
- **Guía visual**: `CircularGuidePainter` dibuja un óvalo de silueta humana, overlay oscuro fuera del área, arco de progreso con gradiente violeta → cian
- Timer regresivo de 30 segundos con cambio de color al llegar a 5 seg
- Instrucciones que cambian dinámicamente con el ángulo de rotación
- Botón de grabación con animación de transición cuadrado/círculo

### 2. `circular_guide_painter.dart` — CustomPainter clave
```dart
CircularGuidePainter(
  progress: 0.0 → 1.0,    // Porcentaje del arco completado
  isRecording: true/false, // Activa el arco y desactiva el pulso de reposo
  pulseValue: 0.0 → 1.0,  // Animación de "latido" antes de grabar
)
```
Dibuja:
- Overlay oscuro fuera del óvalo (efecto enfoque)
- Borde del óvalo guía
- Arco SweepGradient (violeta → blanco → cian) proporcional al progreso
- Punta luminosa (glowing dot) al final del arco
- Marcas de cuadrante (12 ticks, 4 principales)
- Ícono de rotación con flechas animadas
- Porcentaje de progreso textual

### 3. `api_service.dart` — Conexión al servidor
```
POST /api/auth/register    → { token, user }
POST /api/auth/login       → { token, user }
POST /api/avatar/upload    → { jobId }          (multipart/form-data)
GET  /api/avatar/job/:id   → { status, modelUrl?, error? }
GET  /api/avatar/models    → [{ id, name, modelUrl, date }]
```

### 4. `viewer_3d_screen.dart` — Visualizador 3D
- `ModelViewer` (model_viewer_plus) para renderizar archivos `.glb`/`.gltf`
- Controles: auto-rotación, wireframe, luz ambiental (slider)
- Acciones: compartir, descargar, nueva captura
- AR listo (el widget de ModelViewer lo soporta nativamente)

---

## 🚀 Cómo ejecutar

### Prerrequisitos
- Flutter SDK 3.22+ ([flutter.dev/docs/get-started](https://flutter.dev/docs/get-started))
- Android Studio o Xcode
- Dispositivo físico recomendado (la cámara no funciona en simulador)

### Instalar dependencias
```bash
cd flutter-prototype
flutter pub get
```

### Ejecutar en Android
```bash
flutter run -d android
```

### Ejecutar en iOS
```bash
cd ios && pod install && cd ..
flutter run -d ios
```

### Build de producción
```bash
# Android APK
flutter build apk --release

# Android App Bundle (Play Store)
flutter build appbundle --release

# iOS (requiere cuenta Apple Developer)
flutter build ios --release
```

---

## ⚙️ Configuración para producción

### 1. URL del servidor
En `lib/services/api_service.dart`:
```dart
static const String _baseUrl = 'https://api.tu-dominio.com';
```

### 2. Activar el visualizador 3D real
En `lib/screens/viewer_3d_screen.dart`, descomenta:
```dart
return ModelViewer(
  src: widget.modelUrl,
  autoRotate: _autoRotate,
  cameraControls: true,
  ar: true,
  shadowIntensity: 1,
);
```

### 3. Formato del modelo 3D
El servidor debe retornar la URL del modelo en formato `.glb` (glTF Binary):
```json
{
  "status": "completed",
  "modelUrl": "https://cdn.tuservidor.com/models/user123/avatar.glb"
}
```

### 4. Recomendaciones de servidor 3D
Tecnologías para generar el modelo desde video 360°:
- **NeRF** (Neural Radiance Fields): [Nerfstudio](https://docs.nerf.studio), [Instant-NGP](https://github.com/NVlabs/instant-ngp)
- **Photogrametría**: [OpenMVS](https://github.com/cdcseacave/openMVS), [Meshroom](https://alicevision.org)
- **Servicios cloud**: [Kiri Engine API](https://www.kiriengine.app), [Polycam API](https://polycam.io)

---

## 📦 Dependencias principales

| Paquete | Uso |
|---|---|
| `camera` | Acceso a cámara y grabación de video |
| `dio` | HTTP client con soporte multipart para subida |
| `go_router` | Navegación declarativa |
| `provider` | Gestión de estado (auth, capture) |
| `model_viewer_plus` | Visualizador 3D WebGL (glTF/GLB) |
| `flutter_animate` | Animaciones declarativas fluidas |
| `permission_handler` | Solicitar permisos de cámara/micrófono |
| `shared_preferences` | Persistencia del token JWT |
| `google_fonts` | Tipografía Space Grotesk |

---

## 🎨 Sistema de diseño

| Token | Valor |
|---|---|
| Color primario | `#6C63FF` (violeta) |
| Color secundario | `#00E5CC` (cian) |
| Fondo | `#0F0F1A` |
| Superficie | `#1A1A2E` |
| Tipografía | Space Grotesk |
| Radio de bordes | 14-24px |
| Modo | Oscuro exclusivo |
