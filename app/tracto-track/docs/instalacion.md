# Guía de Instalación y Ejecución — Tracto Trak (SPF)

## 1. Requisitos Previos

- **Node.js** v18 LTS o v20 LTS (`npm` incluido)
- **MongoDB** v6+ / v8+ corriendo localmente en `mongodb://localhost:27017`
- **Flutter SDK** 3.10+ (Dart 3.10+) y **Android Studio / SDK** (para emulador o dispositivo físico Android)
- **Git**

---

## 2. Configuración del Backend

```powershell
cd backend
copy .env.example .env
npm install
npm run dev
```

Variables recomendadas en `backend/.env`:
```env
PORT=3000
MONGODB_URI=mongodb://localhost:27017/spf_autotransporte
JWT_SECRET=tracto_trak_secreto_dev
NODE_ENV=development
STORAGE_TYPE=local
```

Verifica que el servidor responde abriendo `http://localhost:3000/health`.

---

## 3. Configuración y Ejecución del Frontend (Flutter)

```powershell
cd frontend
flutter pub get
flutter run
```

> **Nota sobre plugins nativos**: Tras instalar o actualizar paquetes nativos como `image_picker`, se debe detener la aplicación y volver a ejecutar `flutter run` (un *Hot Reload* no registra plugins nuevos de Android).

---

## 4. Conexión en Emulador vs Dispositivo Físico

La URL del servidor puede ajustarse en caliente desde el ícono de configuración de red (esquina superior izquierda de la pantalla de Login):

| Escenario | URL Base a configurar |
|-----------|-----------------------|
| **Emulador Android Studio** (por defecto) | `http://10.0.2.2:3000` |
| **Celular físico por USB** (`adb reverse tcp:3000 tcp:3000`) | `http://127.0.0.1:3000` |
| **Celular físico en la misma red Wi-Fi / Hotspot** | `http://<IP_DE_TU_LAPTOP>:3000` (ej. `http://192.168.137.1:3000`) |

Si pruebas en red Wi-Fi local en Windows, asegúrate de permitir el puerto TCP `3000` en el Firewall de Windows.
