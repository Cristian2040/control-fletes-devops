# Guía de Instalación, Red Local y Build de Entrega — Tracto Track (SPF)

## 1. Requisitos Previos
- **Node.js** v20 LTS (`npm`)
- **MongoDB** v6+ / v8+ en ejecución (`mongodb://localhost:27017`)
- **Flutter SDK** 3.10+ (Dart 3.10+) y Android SDK (API 34–36)

## 2. Backend (TypeScript / Express)
```powershell
cd backend
npm install
npm run seed          # Crea usuarios base (admin, chofer1, chofer2), camiones, clientes, tarifas y viajes
npm run dev           # Levanta el servidor en http://localhost:3000
npm run build         # Genera el build de producción en backend/dist/
```

## 3. Frontend (Flutter)
```powershell
cd frontend
flutter pub get
flutter run           # Emulador Android (http://10.0.2.2:3000/api) o dispositivo físico
```

### Alternar entre Emulador y Dispositivo Físico en la misma red Wi-Fi
Desde la pantalla de **Inicio de Sesión**, toca el botón **`Red: Emulador / Local`** para cambiar en vivo al modo **Dispositivo Físico (LAN)** e ingresar la IP local de tu laptop (ej. `192.168.0.102:3000`), configuración que se persiste automáticamente en `ApiConstants`.

## 4. Build de Entrega (Release APK — S10-05)
```powershell
cd frontend
flutter build apk --release
# Artefacto generado en: frontend/build/app/outputs/flutter-apk/app-release.apk
```
