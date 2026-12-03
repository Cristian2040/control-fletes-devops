import { Router } from 'express';
import { CatalogController } from '../controllers/catalog.controller';
import {
  authenticateJWT,
  authorizeRoles,
} from '../middlewares/auth.middleware';

const router = Router();

// GET /api/catalogs -> Requiere sesión activa (admin o chofer)
router.get('/', authenticateJWT, CatalogController.getAllCatalogs);

// POST /api/catalogs/... -> Solo el Dueño de Flotilla ('admin') puede dar de alta catálogos (anti-bypass)
router.post(
  '/trucks',
  authenticateJWT,
  authorizeRoles('admin'),
  CatalogController.createTruck
);
router.post(
  '/drivers',
  authenticateJWT,
  authorizeRoles('admin'),
  CatalogController.createDriver
);
router.post(
  '/clients',
  authenticateJWT,
  authorizeRoles('admin'),
  CatalogController.createClient
);
router.post(
  '/rates',
  authenticateJWT,
  authorizeRoles('admin'),
  CatalogController.createRate
);

// PUT /api/catalogs/.../:id -> Solo el Dueño de Flotilla ('admin') puede modificar catálogos
router.put(
  '/trucks/:id',
  authenticateJWT,
  authorizeRoles('admin'),
  CatalogController.updateTruck
);
router.put(
  '/drivers/:id',
  authenticateJWT,
  authorizeRoles('admin'),
  CatalogController.updateDriver
);
router.put(
  '/clients/:id',
  authenticateJWT,
  authorizeRoles('admin'),
  CatalogController.updateClient
);
router.put(
  '/rates/:id',
  authenticateJWT,
  authorizeRoles('admin'),
  CatalogController.updateRate
);

// DELETE /api/catalogs/.../:id -> Solo el Dueño de Flotilla ('admin') puede eliminar registros de catálogo
router.delete(
  '/trucks/:id',
  authenticateJWT,
  authorizeRoles('admin'),
  CatalogController.deleteTruck
);
router.delete(
  '/drivers/:id',
  authenticateJWT,
  authorizeRoles('admin'),
  CatalogController.deleteDriver
);
router.delete(
  '/clients/:id',
  authenticateJWT,
  authorizeRoles('admin'),
  CatalogController.deleteClient
);
router.delete(
  '/rates/:id',
  authenticateJWT,
  authorizeRoles('admin'),
  CatalogController.deleteRate
);

export default router;
