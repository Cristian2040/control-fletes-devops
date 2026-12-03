import { Router } from 'express';
import { ExpenseController } from '../controllers/expense.controller';
import {
  authenticateJWT,
  authorizeRoles,
} from '../middlewares/auth.middleware';

const router = Router();

// GET /api/expenses -> Requiere sesión JWT
router.get('/', authenticateJWT, ExpenseController.getExpenses);

// POST /api/expenses -> Registra un nuevo gasto en ruta (chofer o admin autenticado)
router.post('/', authenticateJWT, ExpenseController.createExpense);

// POST /api/expenses/batch-sync -> Sincronización automática por lotes (Sprint 5)
router.post('/batch-sync', authenticateJWT, ExpenseController.syncBatchExpenses);

// PATCH /api/expenses/:id/audit -> Solo el Dueño de Flotilla ('admin') puede aprobar o rechazar tickets (anti-bypass)
router.patch(
  '/:id/audit',
  authenticateJWT,
  authorizeRoles('admin'),
  ExpenseController.updateAuditStatus
);

export default router;
