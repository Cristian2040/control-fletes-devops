import { Router } from 'express';
import { TripController } from '../controllers/trip.controller';
import {
  authenticateJWT,
  authorizeRoles,
} from '../middlewares/auth.middleware';

const router = Router();

// GET /api/trips -> Requiere autenticación JWT
router.get('/', authenticateJWT, TripController.getAllTrips);

// GET /api/trips/reports/consolidated -> Reporte consolidado por chofer y camión (Sprint 10 · S10-02, solo admin)
router.get(
  '/reports/consolidated',
  authenticateJWT,
  authorizeRoles('admin'),
  TripController.getConsolidatedReport
);

// GET /api/trips/:id/settlement -> Motor de liquidaciones automatizadas (Sprint 10 · S10-01 / US-13, solo admin)
router.get(
  '/:id/settlement',
  authenticateJWT,
  authorizeRoles('admin'),
  TripController.getTripSettlement
);

// POST /api/trips -> Solo el Dueño de Flotilla ('admin') puede asignar nuevos viajes (anti-bypass)
router.post(
  '/',
  authenticateJWT,
  authorizeRoles('admin'),
  TripController.createTrip
);

// PATCH /api/trips/:id/status -> Cambia estado (PENDIENTE | EN CURSO | COMPLETADO)
router.patch('/:id/status', authenticateJWT, TripController.updateTripStatus);

// PATCH /api/trips/:id/settlement -> Solo el Dueño de Flotilla ('admin') puede liquidar viajes
router.patch(
  '/:id/settlement',
  authenticateJWT,
  authorizeRoles('admin'),
  TripController.updateSettlementStatus
);

// PATCH /api/trips/:id/telemetry -> Recibe posición GPS en vivo del chofer autenticado
router.patch(
  '/:id/telemetry',
  authenticateJWT,
  TripController.updateLiveTelemetry
);

export default router;
