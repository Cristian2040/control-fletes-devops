# Flujo de Trabajo Git y Control de Versiones — Tracto Trak (SPF)

## 1. Repositorios Activos

| Repositorio | Remoto | Rama Principal |
|-------------|--------|----------------|
| **Tracto Trak (Standalone)** | `https://github.com/FelipeEstrellaPro/tracto-track.git` | `main` |
| **Control de Fletes DevOps** | `https://github.com/Cristian2040/control-fletes-devops.git` | `tracto-track-app` (bajo `app/tracto-track/`) |

## 2. Convención de Commits (Conventional Commits)

Los commits se dividen por entregable/punto de cada Sprint siguiendo el formato:

```text
<tipo>(<alcance>): <descripción breve en imperativo>
```

Tipos utilizados:
- `feat(sprintX)`: Nueva funcionalidad o pantalla del Sprint X.
- `fix(sprintX)`: Corrección de errores o bugs detectados en pruebas.
- `test(sprintX)`: Adición o actualización de pruebas automatizadas (Jest / Flutter).
- `docs(sprintX)`: Actualización de documentación técnica y `sprints.md`.
- `refactor(frontend)`: Limpieza de código y correcciones de lint (`dart fix`).

## 3. Reglas de Versionamiento

- Nunca subir archivos de credenciales (`.env`), carpetas `node_modules/`, `build/`, ni archivos temporales de `backend/uploads/`.
- Los documentos fuente en `docs/context/` son de solo lectura y no deben modificarse.
- Antes de hacer `push`, ejecutar `npm test` en `backend/` y `flutter test` en `frontend/` para garantizar cero regresiones.
