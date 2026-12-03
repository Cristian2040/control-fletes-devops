import { Request, Response } from 'express';
import { ExpenseModel } from '../models/expense.model';
import { TruckModel } from '../models/truck.model';
import { TripModel } from '../models/trip.model';
import { validateStrictlyImageBase64 } from '../middlewares/security.middleware';

// Límites coherentes de negocio para transporte de carga (MXN)
const EXPENSE_COHERENCE_LIMITS: Record<
  string,
  { min: number; max: number; label: string }
> = {
  'Diésel': {
    min: 100,
    max: 35000,
    label: 'Combustible Diésel ($100 a $35,000 MXN por carga de tanque)',
  },
  'Fluidos': {
    min: 50,
    max: 12000,
    label: 'Fluidos / Urea / Aceite ($50 a $12,000 MXN)',
  },
  'Viáticos': {
    min: 20,
    max: 5000,
    label: 'Viáticos / Alimentos / Casetas ($20 a $5,000 MXN por ticket)',
  },
};

export class ExpenseController {
  // --------------------------------------------------------------------------
  // OBTENER GASTOS (FILTRADOS POR CHOFER, VIAJE O ESTADO DE AUDITORÍA)
  // --------------------------------------------------------------------------
  static async getExpenses(req: Request, res: Response): Promise<void> {
    try {
      const { choferUsername, choferNombre, tripFolio, estadoAuditoria } =
        req.query;
      const filter: Record<string, any> = {};

      if (choferUsername && choferNombre) {
        filter.$or = [
          { choferUsername: String(choferUsername).trim().toLowerCase() },
          {
            choferNombre: {
              $regex: new RegExp(`^${String(choferNombre).trim()}$`, 'i'),
            },
          },
        ];
      } else if (choferUsername) {
        filter.choferUsername = String(choferUsername).trim().toLowerCase();
      } else if (choferNombre) {
        filter.choferNombre = {
          $regex: new RegExp(`^${String(choferNombre).trim()}$`, 'i'),
        };
      }

      if (tripFolio) {
        filter.tripFolio = String(tripFolio).trim().toUpperCase();
      }

      if (estadoAuditoria) {
        filter.estadoAuditoria = String(estadoAuditoria).trim().toLowerCase();
      }

      const expenses = await ExpenseModel.find(filter).sort({ createdAt: -1 });

      res.status(200).json({
        ok: true,
        expenses,
      });
    } catch (error: any) {
      res.status(500).json({
        ok: false,
        message: error.message || 'Error al obtener los comprobantes de gasto',
      });
    }
  }

  // --------------------------------------------------------------------------
  // REGISTRAR NUEVO GASTO DE RUTA (RF-02 / Sprint 3 & Sprint 9 US-09comp)
  // --------------------------------------------------------------------------
  static async createExpense(req: Request, res: Response): Promise<void> {
    try {
      const {
        tripFolio,
        choferUsername,
        choferNombre,
        unidadPlaca,
        tipo,
        monto,
        odometro,
        proveedor,
        evidenciaBase64,
        tamanoOriginalKb,
        tamanoComprimidoKb,
      } = req.body;

      const cleanTipo = typeof tipo === 'string' ? tipo.trim() : '';
      const cleanProveedor =
        typeof proveedor === 'string' ? proveedor.trim() : '';
      const numericMonto = Number(monto);
      const numericOdometro = Number(odometro);

      if (
        !cleanTipo ||
        !cleanProveedor ||
        monto === undefined ||
        odometro === undefined
      ) {
        res.status(400).json({
          ok: false,
          message:
            'No se permiten campos vacíos: tipo de gasto, monto, lectura de odómetro y proveedor son obligatorios.',
        });
        return;
      }

      if (!['Diésel', 'Fluidos', 'Viáticos'].includes(cleanTipo)) {
        res.status(400).json({
          ok: false,
          message:
            'Tipo de gasto inválido. Solo se permite: Diésel, Fluidos o Viáticos.',
        });
        return;
      }

      if (cleanProveedor.length < 3 || cleanProveedor.length > 90) {
        res.status(400).json({
          ok: false,
          message:
            'El nombre del proveedor o estación debe tener entre 3 y 90 caracteres.',
        });
        return;
      }

      if (!Number.isFinite(numericMonto) || numericMonto <= 0) {
        res.status(400).json({
          ok: false,
          message: 'El monto del comprobante debe ser un número positivo válido.',
        });
        return;
      }

      // Validación de coherencia financiera por tipo de insumo (Combustible, Fluidos, Viáticos)
      const limits = EXPENSE_COHERENCE_LIMITS[cleanTipo];
      if (
        limits &&
        (numericMonto < limits.min || numericMonto > limits.max)
      ) {
        res.status(400).json({
          ok: false,
          message: `Monto incoherente para ${cleanTipo}: ingresaste $${numericMonto.toFixed(2)} MXN. El rango permitido para ${limits.label}.`,
        });
        return;
      }

      if (
        !Number.isFinite(numericOdometro) ||
        !Number.isInteger(numericOdometro) ||
        numericOdometro < 1 ||
        numericOdometro > 3_500_000
      ) {
        res.status(400).json({
          ok: false,
          message:
            'La lectura del odómetro debe ser un número entero coherente entre 1 y 3,500,000 km.',
        });
        return;
      }

      // Validar que solo se suban fotografías o imágenes reales (bloquea PDFs, scripts o ejecutables)
      const imageValidation = validateStrictlyImageBase64(evidenciaBase64);
      if (!imageValidation.valid) {
        res.status(400).json({
          ok: false,
          message:
            imageValidation.reason ||
            'Solo se permite adjuntar fotografías válidas del comprobante.',
        });
        return;
      }

      const count = await ExpenseModel.countDocuments();
      const consecutive = String(count + 1).padStart(2, '0');
      const codigoTicket = `#TT-240918-${consecutive}`;

      const now = new Date();
      const hours = String(now.getHours()).padStart(2, '0');
      const minutes = String(now.getMinutes()).padStart(2, '0');
      const hora = req.body.hora || `${hours}:${minutes}`;

      const cleanPlaca = unidadPlaca
        ? String(unidadPlaca).trim().toUpperCase()
        : 'NLZ-8823-A';

      const expense = await ExpenseModel.create({
        codigoTicket,
        tripFolio: tripFolio
          ? String(tripFolio).trim().toUpperCase()
          : 'FL-901',
        choferUsername: choferUsername
          ? String(choferUsername).trim().toLowerCase()
          : 'chofer1',
        choferNombre: choferNombre
          ? String(choferNombre).trim()
          : 'Jorge González',
        unidadPlaca: cleanPlaca,
        tipo: cleanTipo,
        monto: Number(numericMonto.toFixed(2)),
        odometro: numericOdometro,
        proveedor: cleanProveedor,
        hora,
        evidenciaBase64: evidenciaBase64 || 'COMPRESSED_TICKET_US09COMP',
        tamanoOriginalKb: Number(tamanoOriginalKb) || 1480,
        tamanoComprimidoKb: Number(tamanoComprimidoKb) || 172,
        sincronizado: true,
        estadoAuditoria: 'pendiente',
      });

      if (numericOdometro > 0) {
        await Promise.all([
          TruckModel.updateOne(
            { placa: cleanPlaca },
            { $set: { odometro: numericOdometro } }
          ),
          TripModel.updateMany(
            { unidadPlaca: cleanPlaca, estado: 'EN RUTA' },
            { $set: { odometroInicial: numericOdometro } }
          ),
        ]);
      }

      res.status(201).json({
        ok: true,
        message: 'Comprobante guardado y transmitido correctamente',
        expense,
      });
    } catch (error: any) {
      res.status(500).json({
        ok: false,
        message: error.message || 'Error al registrar el gasto de ruta',
      });
    }
  }

  // --------------------------------------------------------------------------
  // SINCRONIZACIÓN AUTOMÁTICA POR LOTES (Sprint 5 - Batch Offline Sync)
  // --------------------------------------------------------------------------
  static async syncBatchExpenses(req: Request, res: Response): Promise<void> {
    try {
      const { records } = req.body;
      if (!Array.isArray(records) || records.length === 0) {
        res.status(400).json({
          ok: false,
          message: 'No se recibieron registros pendientes para sincronizar',
        });
        return;
      }

      const syncedExpenses = [];
      let baseCount = await ExpenseModel.countDocuments();

      for (const item of records) {
        baseCount += 1;
        const consecutive = String(baseCount).padStart(2, '0');
        const codigoTicket = item.codigoTicket?.startsWith('#TT-')
          ? item.codigoTicket
          : `#TT-240918-${consecutive}`;

        const created = await ExpenseModel.create({
          codigoTicket,
          tripFolio: (item.tripFolio || 'FL-901').toUpperCase(),
          choferUsername: (item.choferUsername || 'chofer1').toLowerCase(),
          choferNombre: item.choferNombre || 'Jorge González',
          unidadPlaca: (item.unidadPlaca || 'NLZ-8823-A').toUpperCase(),
          tipo: item.tipo || 'Diésel',
          monto: Number(item.monto) || 0,
          odometro: Number(item.odometro) || 148320,
          proveedor: item.proveedor || 'Estación en Ruta',
          hora: item.hora || '12:00',
          evidenciaBase64: item.evidenciaBase64 || 'COMPRESSED_OFFLINE_US09',
          tamanoOriginalKb: Number(item.tamanoOriginalKb) || 1520,
          tamanoComprimidoKb: Number(item.tamanoComprimidoKb) || 168,
          sincronizado: true,
          estadoAuditoria: 'pendiente',
        });

        syncedExpenses.push(created);
      }

      res.status(201).json({
        ok: true,
        message: `${syncedExpenses.length} comprobantes sincronizados por lote con éxito`,
        syncedCount: syncedExpenses.length,
        expenses: syncedExpenses,
      });
    } catch (error: any) {
      res.status(500).json({
        ok: false,
        message: error.message || 'Error en la sincronización por lotes',
      });
    }
  }

  // --------------------------------------------------------------------------
  // ACEPTAR / RECHAZAR UN GASTO CON NOTIFICACIÓN AL CHOFER (Sprint 8 - RF-06)
  // --------------------------------------------------------------------------
  static async updateAuditStatus(req: Request, res: Response): Promise<void> {
    try {
      const { id } = req.params;
      const { estadoAuditoria, motivoAuditoria } = req.body;

      if (
        !estadoAuditoria ||
        !['pendiente', 'aprobado', 'rechazado'].includes(estadoAuditoria)
      ) {
        res.status(400).json({
          ok: false,
          message:
            'Estado de auditoría inválido (debe ser aprobado, rechazado o pendiente)',
        });
        return;
      }

      const updated = await ExpenseModel.findByIdAndUpdate(
        id,
        {
          $set: {
            estadoAuditoria,
            motivoAuditoria: motivoAuditoria || '',
            auditadoEn: new Date(),
            notificadoChofer: false,
          },
        },
        { new: true }
      );

      if (!updated) {
        res.status(404).json({
          ok: false,
          message: 'Comprobante no encontrado',
        });
        return;
      }

      res.status(200).json({
        ok: true,
        message:
          estadoAuditoria === 'aprobado'
            ? 'Ticket aprobado correctamente'
            : 'Ticket rechazado por auditoría',
        expense: updated,
      });
    } catch (error: any) {
      res.status(500).json({
        ok: false,
        message: error.message || 'Error al actualizar estado de auditoría',
      });
    }
  }
}
