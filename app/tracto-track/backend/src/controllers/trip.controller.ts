import { Request, Response } from 'express';
import { TripModel } from '../models/trip.model';
import { UserModel } from '../models/user.model';
import { TruckModel } from '../models/truck.model';
import { ExpenseModel } from '../models/expense.model';

export class TripController {
  // --------------------------------------------------------------------------
  // OBTENER VIAJES (SI VIENE choferUsername FILTRA ESTRICTAMENTE POR ESE CHOFER)
  // --------------------------------------------------------------------------
  static async getAllTrips(req: Request, res: Response): Promise<void> {
    try {
      const { choferUsername, estado } = req.query;
      const filter: Record<string, any> = {};

      if (choferUsername) {
        filter.choferUsername = String(choferUsername).trim().toLowerCase();
      }

      if (estado) {
        filter.estado = String(estado).trim().toUpperCase();
      }

      const trips = await TripModel.find(filter).sort({ createdAt: -1 });

      res.status(200).json({
        ok: true,
        trips,
      });
    } catch (error: any) {
      res.status(500).json({
        ok: false,
        message: error.message || 'Error al obtener los viajes',
      });
    }
  }

  // --------------------------------------------------------------------------
  // ASIGNAR NUEVO VIAJE A UN CHOFER REGISTRADO (RF-05)
  // --------------------------------------------------------------------------
  static async createTrip(req: Request, res: Response): Promise<void> {
    try {
      const {
        folio,
        cliente,
        origen,
        destino,
        origenLat,
        origenLng,
        destinoLat,
        destinoLng,
        choferUsername,
        choferNombre,
        unidadPlaca,
        tarifa,
        anticipo,
        estado,
      } = req.body;

      const cleanCliente = typeof cliente === 'string' ? cliente.trim() : '';
      const cleanOrigen = typeof origen === 'string' ? origen.trim() : '';
      const cleanDestino = typeof destino === 'string' ? destino.trim() : '';
      const cleanDriverUsername =
        typeof choferUsername === 'string'
          ? choferUsername.trim().toLowerCase()
          : '';
      const cleanPlate =
        typeof unidadPlaca === 'string'
          ? unidadPlaca.trim().toUpperCase()
          : '';

      if (
        !cleanCliente ||
        !cleanOrigen ||
        !cleanDestino ||
        !cleanDriverUsername ||
        !cleanPlate ||
        tarifa === undefined
      ) {
        res.status(400).json({
          ok: false,
          message:
            'No se permiten campos vacíos: cliente, origen, destino, chofer, unidad y tarifa son obligatorios.',
        });
        return;
      }

      if (cleanOrigen.toLowerCase() === cleanDestino.toLowerCase()) {
        res.status(400).json({
          ok: false,
          message: 'El punto de origen y el destino no pueden ser idénticos.',
        });
        return;
      }

      const numericTarifa = Number(tarifa);
      if (
        !Number.isFinite(numericTarifa) ||
        numericTarifa < 500 ||
        numericTarifa > 500000
      ) {
        res.status(400).json({
          ok: false,
          message:
            'La tarifa del viaje debe ser un monto coherente entre $500 y $500,000 MXN.',
        });
        return;
      }

      const numericAnticipo =
        anticipo !== undefined && anticipo !== ''
          ? Number(anticipo)
          : Math.round(numericTarifa * 0.5);

      if (
        !Number.isFinite(numericAnticipo) ||
        numericAnticipo < 0 ||
        numericAnticipo > numericTarifa
      ) {
        res.status(400).json({
          ok: false,
          message:
            'El anticipo al chofer no puede ser negativo ni mayor que la tarifa total del flete.',
        });
        return;
      }

      let finalFolio = folio ? String(folio).trim().toUpperCase() : '';
      if (!finalFolio) {
        const count = await TripModel.countDocuments();
        finalFolio = `FL-${900 + count + 1}`;
      }

      const existingFolio = await TripModel.findOne({ folio: finalFolio });
      if (existingFolio) {
        finalFolio = `FL-${Math.floor(900 + Math.random() * 99)}`;
      }

      const [driverDoc, truckDoc] = await Promise.all([
        UserModel.findOne({ username: cleanDriverUsername }),
        TruckModel.findOne({ placa: cleanPlate }),
      ]);

      const resolvedDriverName =
        driverDoc?.nombre || choferNombre || cleanDriverUsername;
      const resolvedTruckModel = truckDoc
        ? `${truckDoc.modelo} · ${truckDoc.anio}`
        : 'Kenworth T680 · 2021';
      const resolvedOdometer = truckDoc?.odometro ?? 148320;

      const initialStatus = estado
        ? String(estado).trim().toUpperCase()
        : 'PENDIENTE';

      const trip = await TripModel.create({
        folio: finalFolio,
        cliente: cleanCliente,
        origen: cleanOrigen,
        destino: cleanDestino,
        ...(origenLat !== undefined && { origenLat: Number(origenLat) }),
        ...(origenLng !== undefined && { origenLng: Number(origenLng) }),
        ...(destinoLat !== undefined && { destinoLat: Number(destinoLat) }),
        ...(destinoLng !== undefined && { destinoLng: Number(destinoLng) }),
        choferUsername: cleanDriverUsername,
        choferNombre: resolvedDriverName,
        unidadPlaca: cleanPlate,
        unidadModelo: resolvedTruckModel,
        odometroInicial: resolvedOdometer,
        tarifa: numericTarifa,
        anticipo: numericAnticipo,
        estado: initialStatus as any,
      });

      await Promise.all([
        UserModel.updateOne(
          { username: cleanDriverUsername },
          {
            $set: {
              estadoOperativo:
                  initialStatus === 'COMPLETADO' ? 'Disponible' : 'En Ruta',
              unidadAsignada: cleanPlate,
            },
          }
        ),
        TruckModel.updateOne(
          { placa: cleanPlate },
          {
            $set: {
              estado: initialStatus === 'COMPLETADO' ? 'Disponible' : 'En Ruta',
            },
          }
        ),
      ]);

      res.status(201).json({
        ok: true,
        message: `Viaje ${trip.folio} asignado a ${resolvedDriverName}`,
        trip,
      });
    } catch (error: any) {
      res.status(500).json({
        ok: false,
        message: error.message || 'Error al asignar el viaje',
      });
    }
  }

  // --------------------------------------------------------------------------
  // CAMBIAR ESTADO DE UN VIAJE (PENDIENTE -> EN CURSO -> COMPLETADO)
  // --------------------------------------------------------------------------
  static async updateTripStatus(req: Request, res: Response): Promise<void> {
    try {
      const { id } = req.params;
      const { estado } = req.body;

      if (!estado) {
        res.status(400).json({
          ok: false,
          message: 'El nuevo estado del viaje es obligatorio',
        });
        return;
      }

      const cleanStatus = String(estado).trim().toUpperCase();
      const updated = await TripModel.findByIdAndUpdate(
        id,
        { $set: { estado: cleanStatus } },
        { new: true }
      );

      if (!updated) {
        res.status(404).json({
          ok: false,
          message: 'Viaje no encontrado',
        });
        return;
      }

      // Actualizar estado operativo de la unidad y del chofer si se completa o inicia
      const isDone =
        cleanStatus === 'COMPLETADO' || cleanStatus === 'FINALIZADO';
      await Promise.all([
        UserModel.updateOne(
          { username: updated.choferUsername },
          { $set: { estadoOperativo: isDone ? 'Disponible' : 'En Ruta' } }
        ),
        TruckModel.updateOne(
          { placa: updated.unidadPlaca },
          { $set: { estado: isDone ? 'Disponible' : 'En Ruta' } }
        ),
      ]);

      res.status(200).json({
        ok: true,
        message: `Estado del viaje ${updated.folio} actualizado a ${cleanStatus}`,
        trip: updated,
      });
    } catch (error: any) {
      res.status(500).json({
        ok: false,
        message: error.message || 'Error al actualizar el estado del viaje',
      });
    }
  }

  // --------------------------------------------------------------------------
  // CAMBIAR ESTADO DE LIQUIDACIÓN (PENDIENTE -> EN CURSO -> COMPLETADA / LIQUIDADA)
  // --------------------------------------------------------------------------
  static async updateSettlementStatus(
    req: Request,
    res: Response
  ): Promise<void> {
    try {
      const { id } = req.params;
      const { estadoLiquidacion } = req.body;

      if (!estadoLiquidacion) {
        res.status(400).json({
          ok: false,
          message: 'El estado de liquidación es obligatorio',
        });
        return;
      }

      const cleanSettlement = String(estadoLiquidacion).trim().toUpperCase();
      const updateFields: Record<string, any> = {
        estadoLiquidacion: cleanSettlement,
      };

      // Si la liquidación se marca como COMPLETADA (Liquidada), también marca el viaje como COMPLETADO
      if (cleanSettlement === 'COMPLETADA') {
        updateFields.estado = 'COMPLETADO';
      } else if (cleanSettlement === 'EN CURSO') {
        updateFields.estado = 'EN CURSO';
      }

      const updated = await TripModel.findByIdAndUpdate(
        id,
        { $set: updateFields },
        { new: true }
      );

      if (!updated) {
        res.status(404).json({
          ok: false,
          message: 'Viaje no encontrado',
        });
        return;
      }

      if (cleanSettlement === 'COMPLETADA') {
        await Promise.all([
          UserModel.updateOne(
            { username: updated.choferUsername },
            { $set: { estadoOperativo: 'Disponible' } }
          ),
          TruckModel.updateOne(
            { placa: updated.unidadPlaca },
            { $set: { estado: 'Disponible' } }
          ),
        ]);
      }

      res.status(200).json({
        ok: true,
        message:
          cleanSettlement === 'COMPLETADA'
            ? `Flete ${updated.folio} marcado como LIQUIDADO (Completada)`
            : `Liquidación de ${updated.folio} marcada como ${cleanSettlement}`,
        trip: updated,
      });
    } catch (error: any) {
      res.status(500).json({
        ok: false,
        message:
            error.message || 'Error al actualizar el estado de liquidación',
      });
    }
  }

  // --------------------------------------------------------------------------
  // TELEMETRÍA GPS EN TIEMPO REAL DEL CHOFER PARA MONITOREO DEL DUEÑO
  // --------------------------------------------------------------------------
  static async updateLiveTelemetry(
    req: Request,
    res: Response
  ): Promise<void> {
    try {
      const { id } = req.params;
      const {
        currentLat,
        currentLng,
        remainingKm,
        remainingMinutes,
        nextInstruction,
      } = req.body;

      const updated = await TripModel.findByIdAndUpdate(
        id,
        {
          $set: {
            ...(currentLat !== undefined && { currentLat: Number(currentLat) }),
            ...(currentLng !== undefined && { currentLng: Number(currentLng) }),
            ...(remainingKm !== undefined && {
              remainingKm: Number(remainingKm),
            }),
            ...(remainingMinutes !== undefined && {
              remainingMinutes: Number(remainingMinutes),
            }),
            ...(nextInstruction !== undefined && {
              nextInstruction: String(nextInstruction),
            }),
            lastLocationUpdate: new Date(),
          },
        },
        { new: true }
      );

      if (!updated) {
        res.status(404).json({
          ok: false,
          message: 'Viaje no encontrado para telemetría',
        });
        return;
      }

      res.status(200).json({
        ok: true,
        trip: updated,
      });
    } catch (error: any) {
      res.status(500).json({
        ok: false,
        message: error.message || 'Error al actualizar telemetría del viaje',
      });
    }
  }

  // --------------------------------------------------------------------------
  // SPRINT 10 (S10-01): MOTOR DE LIQUIDACIONES AUTOMATIZADAS (US-13)
  // Calcula el balance financiero oficial de un flete usando solo gastos aprobados.
  // --------------------------------------------------------------------------
  static calculateSettlementSummary(trip: any, expenses: any[]) {
    const folioUpper = String(trip.folio || '').toUpperCase();
    const plateUpper = String(trip.unidadPlaca || '').toUpperCase();

    const relatedExpenses = expenses.filter((e) => {
      const eFolio = String(e.tripFolio || '').toUpperCase();
      const ePlate = String(e.unidadPlaca || '').toUpperCase();
      return (
        (folioUpper && eFolio === folioUpper) ||
        (!eFolio && plateUpper && ePlate === plateUpper)
      );
    });

    const approvedExpenses = relatedExpenses.filter(
      (e) => String(e.estadoAuditoria || '').toLowerCase() === 'aprobado'
    );
    const pendingExpenses = relatedExpenses.filter(
      (e) => String(e.estadoAuditoria || '').toLowerCase() === 'pendiente'
    );
    const rejectedExpenses = relatedExpenses.filter(
      (e) => String(e.estadoAuditoria || '').toLowerCase() === 'rechazado'
    );

    const tarifa = Number(trip.tarifa || 0);
    const anticipo = Number(trip.anticipo || 0);
    const gastosValidados = Number(
      approvedExpenses
        .reduce((acc, item) => acc + Number(item.monto || 0), 0)
        .toFixed(2)
    );
    const gastosPendientes = Number(
      pendingExpenses
        .reduce((acc, item) => acc + Number(item.monto || 0), 0)
        .toFixed(2)
    );
    const saldoFinalChofer = Number((anticipo - gastosValidados).toFixed(2));
    const saldoNetoOperacion = Number(
      (tarifa - anticipo - gastosValidados).toFixed(2)
    );

    return {
      tripId: String(trip._id || trip.id || ''),
      folio: trip.folio,
      cliente: trip.cliente,
      origen: trip.origen,
      destino: trip.destino,
      choferUsername: trip.choferUsername,
      choferNombre: trip.choferNombre,
      unidadPlaca: trip.unidadPlaca,
      estadoViaje: trip.estado,
      estadoLiquidacion: trip.estadoLiquidacion || 'PENDIENTE',
      tarifa,
      anticipo,
      gastosValidados,
      gastosPendientes,
      cantidadTicketsAprobados: approvedExpenses.length,
      cantidadTicketsPendientes: pendingExpenses.length,
      cantidadTicketsRechazados: rejectedExpenses.length,
      saldoFinalChofer,
      saldoNetoOperacion,
      ticketsValidados: approvedExpenses,
    };
  }

  static async getTripSettlement(req: Request, res: Response): Promise<void> {
    try {
      const { id } = req.params;
      const trip = await TripModel.findById(id).lean();
      if (!trip) {
        res.status(404).json({
          ok: false,
          message: 'Viaje no encontrado para calcular liquidación',
        });
        return;
      }

      const expenses = await ExpenseModel.find({
        $or: [
          { tripFolio: trip.folio },
          { unidadPlaca: trip.unidadPlaca },
        ],
      })
        .sort({ createdAt: -1 })
        .lean();

      const settlement = TripController.calculateSettlementSummary(
        trip,
        expenses
      );

      res.status(200).json({
        ok: true,
        settlement,
      });
    } catch (error: any) {
      res.status(500).json({
        ok: false,
        message: error.message || 'Error al calcular la liquidación del flete',
      });
    }
  }

  // --------------------------------------------------------------------------
  // SPRINT 10 (S10-02): REPORTE CONSOLIDADO DE FLETES Y GASTOS POR CHOFER / CAMIÓN
  // --------------------------------------------------------------------------
  static buildConsolidatedReport(trips: any[], expenses: any[]) {
    const approvedExpenses = expenses.filter(
      (e) => String(e.estadoAuditoria || '').toLowerCase() === 'aprobado'
    );

    const settlements = trips.map((t) =>
      TripController.calculateSettlementSummary(t, expenses)
    );

    // Consolidado por Chofer
    const driverMap = new Map<string, any>();
    for (const s of settlements) {
      const key = String(s.choferUsername || s.choferNombre || 'sin_chofer')
        .toLowerCase()
        .trim();
      if (!driverMap.has(key)) {
        driverMap.set(key, {
          choferUsername: s.choferUsername,
          choferNombre: s.choferNombre,
          totalViajes: 0,
          viajesLiquidados: 0,
          totalTarifas: 0,
          totalAnticipos: 0,
          totalGastosValidados: 0,
          saldoFinalChofer: 0,
          folios: [] as string[],
        });
      }
      const entry = driverMap.get(key);
      entry.totalViajes += 1;
      if (String(s.estadoLiquidacion).toUpperCase() === 'COMPLETADA') {
        entry.viajesLiquidados += 1;
      }
      entry.totalTarifas = Number((entry.totalTarifas + s.tarifa).toFixed(2));
      entry.totalAnticipos = Number(
        (entry.totalAnticipos + s.anticipo).toFixed(2)
      );
      entry.totalGastosValidados = Number(
        (entry.totalGastosValidados + s.gastosValidados).toFixed(2)
      );
      entry.saldoFinalChofer = Number(
        (entry.totalAnticipos - entry.totalGastosValidados).toFixed(2)
      );
      entry.folios.push(s.folio);
    }

    // Consolidado por Camión / Unidad
    const truckMap = new Map<string, any>();
    for (const s of settlements) {
      const key = String(s.unidadPlaca || 'SIN-PLACA')
        .toUpperCase()
        .trim();
      if (!truckMap.has(key)) {
        truckMap.set(key, {
          unidadPlaca: key,
          totalViajes: 0,
          viajesLiquidados: 0,
          totalTarifas: 0,
          totalAnticipos: 0,
          totalGastosValidados: 0,
          balanceNetoUnidad: 0,
          folios: [] as string[],
        });
      }
      const entry = truckMap.get(key);
      entry.totalViajes += 1;
      if (String(s.estadoLiquidacion).toUpperCase() === 'COMPLETADA') {
        entry.viajesLiquidados += 1;
      }
      entry.totalTarifas = Number((entry.totalTarifas + s.tarifa).toFixed(2));
      entry.totalAnticipos = Number(
        (entry.totalAnticipos + s.anticipo).toFixed(2)
      );
      entry.totalGastosValidados = Number(
        (entry.totalGastosValidados + s.gastosValidados).toFixed(2)
      );
      entry.balanceNetoUnidad = Number(
        (entry.totalTarifas - entry.totalGastosValidados).toFixed(2)
      );
      entry.folios.push(s.folio);
    }

    const totalTarifas = Number(
      settlements.reduce((acc, s) => acc + s.tarifa, 0).toFixed(2)
    );
    const totalAnticipos = Number(
      settlements.reduce((acc, s) => acc + s.anticipo, 0).toFixed(2)
    );
    const totalGastosValidados = Number(
      approvedExpenses
        .reduce((acc, e) => acc + Number(e.monto || 0), 0)
        .toFixed(2)
    );

    return {
      generatedAt: new Date().toISOString(),
      resumenGlobal: {
        totalViajes: settlements.length,
        viajesLiquidados: settlements.filter(
          (s) => String(s.estadoLiquidacion).toUpperCase() === 'COMPLETADA'
        ).length,
        totalTicketsAprobados: approvedExpenses.length,
        totalTarifas,
        totalAnticipos,
        totalGastosValidados,
        balanceNetoLiquidaciones: Number(
          (totalAnticipos - totalGastosValidados).toFixed(2)
        ),
        utilidadBrutaFlotilla: Number(
          (totalTarifas - totalGastosValidados).toFixed(2)
        ),
      },
      porChofer: Array.from(driverMap.values()),
      porCamion: Array.from(truckMap.values()),
      porFlete: settlements,
    };
  }

  static async getConsolidatedReport(
    req: Request,
    res: Response
  ): Promise<void> {
    try {
      const { choferUsername, unidadPlaca, estadoLiquidacion } = req.query;
      const tripFilter: Record<string, any> = {};

      if (choferUsername) {
        tripFilter.choferUsername = String(choferUsername).trim().toLowerCase();
      }
      if (unidadPlaca) {
        tripFilter.unidadPlaca = String(unidadPlaca).trim().toUpperCase();
      }
      if (estadoLiquidacion) {
        tripFilter.estadoLiquidacion = String(estadoLiquidacion)
          .trim()
          .toUpperCase();
      }

      const [trips, expenses] = await Promise.all([
        TripModel.find(tripFilter).sort({ createdAt: -1 }).lean(),
        ExpenseModel.find({}).sort({ createdAt: -1 }).lean(),
      ]);

      const report = TripController.buildConsolidatedReport(trips, expenses);

      res.status(200).json({
        ok: true,
        report,
      });
    } catch (error: any) {
      res.status(500).json({
        ok: false,
        message:
          error.message ||
          'Error al generar el reporte consolidado de fletes y gastos',
      });
    }
  }
}
