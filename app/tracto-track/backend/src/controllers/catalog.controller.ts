import { Request, Response } from 'express';
import bcrypt from 'bcrypt';
import mongoose from 'mongoose';
import { TruckModel } from '../models/truck.model';
import { UserModel } from '../models/user.model';
import { ClientModel } from '../models/client.model';
import { RateModel } from '../models/rate.model';

export class CatalogController {
  // --------------------------------------------------------------------------
  // OBTENER TODOS LOS CATÁLOGOS EN UNA SOLA LLAMADA O POR SEPARADO
  // --------------------------------------------------------------------------
  static async getAllCatalogs(_req: Request, res: Response): Promise<void> {
    try {
      const [trucks, drivers, clients, rates] = await Promise.all([
        TruckModel.find().sort({ createdAt: -1 }),
        UserModel.find({ role: 'chofer' })
          .select('-passwordHash')
          .sort({ createdAt: -1 }),
        ClientModel.find().sort({ createdAt: -1 }),
        RateModel.find().sort({ createdAt: -1 }),
      ]);

      res.status(200).json({
        ok: true,
        trucks,
        drivers,
        clients,
        rates,
      });
    } catch (error: any) {
      res.status(500).json({
        ok: false,
        message: error.message || 'Error al obtener los catálogos',
      });
    }
  }

  // --------------------------------------------------------------------------
  // 1. ALTA DE CAMIÓN (UNIDADES)
  // --------------------------------------------------------------------------
  static async createTruck(req: Request, res: Response): Promise<void> {
    try {
      const { placa, modelo, anio, odometro, estado } = req.body;

      const cleanPlaca = typeof placa === 'string' ? placa.trim().toUpperCase() : '';
      const cleanModelo = typeof modelo === 'string' ? modelo.trim() : '';
      const numericAnio = Number(anio);
      const numericOdometro = Number(odometro ?? 0);

      if (!cleanPlaca || !cleanModelo || !anio) {
        res.status(400).json({
          ok: false,
          message: 'No se permiten campos vacíos: placa, modelo y año son obligatorios.',
        });
        return;
      }

      if (cleanPlaca.length < 4 || cleanPlaca.length > 15 || !/^[A-Z0-9-]+$/.test(cleanPlaca)) {
        res.status(400).json({
          ok: false,
          message: 'La placa debe tener entre 4 y 15 caracteres alfanuméricos o guiones (ej. MTY-4510-D).',
        });
        return;
      }

      const currentYear = new Date().getFullYear() + 1;
      if (!Number.isInteger(numericAnio) || numericAnio < 1990 || numericAnio > currentYear) {
        res.status(400).json({
          ok: false,
          message: `El año de la unidad debe estar entre 1990 y ${currentYear}.`,
        });
        return;
      }

      if (!Number.isFinite(numericOdometro) || numericOdometro < 0 || numericOdometro > 3_500_000) {
        res.status(400).json({
          ok: false,
          message: 'El odómetro inicial debe estar entre 0 y 3,500,000 km.',
        });
        return;
      }

      const exists = await TruckModel.findOne({ placa: cleanPlaca });
      if (exists) {
        res.status(400).json({
          ok: false,
          message: `Ya existe un camión registrado con la placa ${cleanPlaca}`,
        });
        return;
      }

      const truck = await TruckModel.create({
        placa: cleanPlaca,
        modelo: cleanModelo,
        anio: numericAnio,
        odometro: Math.round(numericOdometro),
        estado: estado || 'Disponible',
      });

      res.status(201).json({
        ok: true,
        message: 'Camión dado de alta correctamente',
        truck,
      });
    } catch (error: any) {
      res.status(500).json({
        ok: false,
        message: error.message || 'Error al registrar el camión',
      });
    }
  }

  // --------------------------------------------------------------------------
  // 2. ALTA DE CHOFER (CREA USUARIO CON ROL 'chofer' Y PASSWORD HASHEADO)
  // --------------------------------------------------------------------------
  static async createDriver(req: Request, res: Response): Promise<void> {
    try {
      const {
        nombre,
        username,
        password,
        telefono,
        licencia,
        unidadAsignada,
        estadoOperativo,
      } = req.body;

      if (!nombre || !username || !password) {
        res.status(400).json({
          ok: false,
          message:
            'El nombre, usuario de acceso y contraseña del chofer son obligatorios',
        });
        return;
      }

      const cleanUsername = String(username).trim().toLowerCase();
      const generatedEmail =
        req.body.email?.trim().toLowerCase() ||
        `${cleanUsername}@tractotrack.com`;

      const existingUser = await UserModel.findOne({
        $or: [{ username: cleanUsername }, { email: generatedEmail }],
      });

      if (existingUser) {
        res.status(400).json({
          ok: false,
          message: `El usuario "${cleanUsername}" ya está registrado`,
        });
        return;
      }

      const passwordHash = await bcrypt.hash(String(password), 10);

      const driver = await UserModel.create({
        nombre: String(nombre).trim(),
        username: cleanUsername,
        email: generatedEmail,
        passwordHash,
        role: 'chofer',
        empresa: 'Transportes Flores S.A.',
        telefono: telefono ? String(telefono).trim() : '',
        licencia: licencia ? String(licencia).trim() : 'Licencia Federal B',
        unidadAsignada: unidadAsignada
          ? String(unidadAsignada).trim().toUpperCase()
          : 'Sin asignar',
        estadoOperativo: estadoOperativo || 'Disponible',
        activo: true,
      });

      res.status(201).json({
        ok: true,
        message: 'Chofer registrado correctamente (ya puede iniciar sesión)',
        driver: {
          _id: driver._id,
          nombre: driver.nombre,
          username: driver.username,
          email: driver.email,
          licencia: driver.licencia,
          unidadAsignada: driver.unidadAsignada,
          estadoOperativo: driver.estadoOperativo,
          telefono: driver.telefono,
        },
      });
    } catch (error: any) {
      res.status(500).json({
        ok: false,
        message: error.message || 'Error al dar de alta al chofer',
      });
    }
  }

  // --------------------------------------------------------------------------
  // 3. ALTA DE CLIENTE
  // --------------------------------------------------------------------------
  static async createClient(req: Request, res: Response): Promise<void> {
    try {
      const { nombreEmpresa, rfc, contacto, telefono, rutaFrecuente, estado } =
        req.body;

      if (!nombreEmpresa) {
        res.status(400).json({
          ok: false,
          message: 'El nombre de la empresa cliente es obligatorio',
        });
        return;
      }

      const client = await ClientModel.create({
        nombreEmpresa: String(nombreEmpresa).trim(),
        rfc: rfc ? String(rfc).trim().toUpperCase() : '',
        contacto: contacto ? String(contacto).trim() : '',
        telefono: telefono ? String(telefono).trim() : '',
        rutaFrecuente: rutaFrecuente
          ? String(rutaFrecuente).trim()
          : 'Ruta Nacional',
        estado: estado || 'Activo',
      });

      res.status(201).json({
        ok: true,
        message: 'Cliente dado de alta correctamente',
        client,
      });
    } catch (error: any) {
      res.status(500).json({
        ok: false,
        message: error.message || 'Error al registrar el cliente',
      });
    }
  }

  // --------------------------------------------------------------------------
  // 4. ALTA DE TARIFA
  // --------------------------------------------------------------------------
  static async createRate(req: Request, res: Response): Promise<void> {
    try {
      const {
        origen,
        destino,
        origenLat,
        origenLng,
        destinoLat,
        destinoLng,
        distanciaKm,
        cliente,
        tarifaPactada,
        anticipoSugerido,
        estado,
      } = req.body;

      const cleanOrigen = typeof origen === 'string' ? origen.trim() : '';
      const cleanDestino = typeof destino === 'string' ? destino.trim() : '';
      const numericTarifa = Number(tarifaPactada);

      if (!cleanOrigen || !cleanDestino || tarifaPactada === undefined) {
        res.status(400).json({
          ok: false,
          message:
            'No se permiten campos vacíos: origen, destino y tarifa pactada son obligatorios.',
        });
        return;
      }

      if (cleanOrigen.toLowerCase() === cleanDestino.toLowerCase()) {
        res.status(400).json({
          ok: false,
          message:
            'El origen y el destino de la tarifa no pueden ser el mismo lugar.',
        });
        return;
      }

      if (
        !Number.isFinite(numericTarifa) ||
        numericTarifa < 500 ||
        numericTarifa > 500000
      ) {
        res.status(400).json({
          ok: false,
          message:
            'La tarifa pactada debe ser un monto coherente entre $500 y $500,000 MXN.',
        });
        return;
      }

      const numericAnticipo =
        anticipoSugerido !== undefined && anticipoSugerido !== ''
          ? Number(anticipoSugerido)
          : Math.round(numericTarifa * 0.5);

      if (
        !Number.isFinite(numericAnticipo) ||
        numericAnticipo < 0 ||
        numericAnticipo > numericTarifa
      ) {
        res.status(400).json({
          ok: false,
          message:
            'El anticipo sugerido no puede ser negativo ni superar la tarifa pactada.',
        });
        return;
      }

      const rate = await RateModel.create({
        origen: cleanOrigen,
        destino: cleanDestino,
        ...(origenLat !== undefined && { origenLat: Number(origenLat) }),
        ...(origenLng !== undefined && { origenLng: Number(origenLng) }),
        ...(destinoLat !== undefined && { destinoLat: Number(destinoLat) }),
        ...(destinoLng !== undefined && { destinoLng: Number(destinoLng) }),
        ...(distanciaKm !== undefined && { distanciaKm: Number(distanciaKm) }),
        cliente: cliente ? String(cliente).trim() : 'General',
        tarifaPactada: numericTarifa,
        anticipoSugerido: numericAnticipo,
        estado: estado || 'Vigente',
      });

      res.status(201).json({
        ok: true,
        message: 'Tarifa registrada correctamente',
        rate,
      });
    } catch (error: any) {
      res.status(500).json({
        ok: false,
        message: error.message || 'Error al registrar la tarifa',
      });
    }
  }

  // --------------------------------------------------------------------------
  // 5. EDICIÓN CRUD DE CATÁLOGOS (Sprint 6 - PUT /api/catalogs/...)
  // --------------------------------------------------------------------------
  static async updateTruck(req: Request, res: Response): Promise<void> {
    try {
      const updated = await TruckModel.findByIdAndUpdate(
        req.params.id,
        { $set: req.body },
        { new: true }
      );
      if (!updated) {
        res.status(404).json({ ok: false, message: 'Camión no encontrado' });
        return;
      }
      res.status(200).json({
        ok: true,
        message: 'Camión actualizado correctamente',
        truck: updated,
      });
    } catch (error: any) {
      res.status(500).json({ ok: false, message: error.message });
    }
  }

  static async updateDriver(req: Request, res: Response): Promise<void> {
    try {
      const updateData: Record<string, any> = { ...req.body };
      if (updateData.password && String(updateData.password).trim().length > 0) {
        updateData.passwordHash = await bcrypt.hash(
          String(updateData.password),
          10
        );
      }
      delete updateData.password;

      const updated = await UserModel.findByIdAndUpdate(
        req.params.id,
        { $set: updateData },
        { new: true }
      ).select('-passwordHash');

      if (!updated) {
        res.status(404).json({ ok: false, message: 'Chofer no encontrado' });
        return;
      }
      res.status(200).json({
        ok: true,
        message: 'Chofer actualizado correctamente',
        driver: updated,
      });
    } catch (error: any) {
      res.status(500).json({ ok: false, message: error.message });
    }
  }

  static async updateClient(req: Request, res: Response): Promise<void> {
    try {
      const updated = await ClientModel.findByIdAndUpdate(
        req.params.id,
        { $set: req.body },
        { new: true }
      );
      if (!updated) {
        res.status(404).json({ ok: false, message: 'Cliente no encontrado' });
        return;
      }
      res.status(200).json({
        ok: true,
        message: 'Cliente actualizado correctamente',
        client: updated,
      });
    } catch (error: any) {
      res.status(500).json({ ok: false, message: error.message });
    }
  }

  static async updateRate(req: Request, res: Response): Promise<void> {
    try {
      const updated = await RateModel.findByIdAndUpdate(
        req.params.id,
        { $set: req.body },
        { new: true }
      );
      if (!updated) {
        res.status(404).json({ ok: false, message: 'Tarifa no encontrada' });
        return;
      }
      res.status(200).json({
        ok: true,
        message: 'Tarifa actualizada correctamente',
        rate: updated,
      });
    } catch (error: any) {
      res.status(500).json({ ok: false, message: error.message });
    }
  }

  // --------------------------------------------------------------------------
  // 6. ELIMINACIÓN CRUD DE CATÁLOGOS (DELETE /api/catalogs/.../:id)
  // --------------------------------------------------------------------------
  static async deleteTruck(req: Request, res: Response): Promise<void> {
    try {
      const id = String(req.params.id || '');
      if (!mongoose.Types.ObjectId.isValid(id)) {
        res.status(400).json({ ok: false, message: 'ID de camión inválido' });
        return;
      }
      const deleted = await TruckModel.findByIdAndDelete(id);
      if (!deleted) {
        res.status(404).json({ ok: false, message: 'Camión no encontrado' });
        return;
      }
      res.status(200).json({
        ok: true,
        message: `Camión ${deleted.placa} eliminado correctamente`,
        deletedId: deleted._id,
      });
    } catch (error: any) {
      res.status(500).json({
        ok: false,
        message: error.message || 'Error al eliminar el camión',
      });
    }
  }

  static async deleteDriver(req: Request, res: Response): Promise<void> {
    try {
      const id = String(req.params.id || '');
      if (!mongoose.Types.ObjectId.isValid(id)) {
        res.status(400).json({ ok: false, message: 'ID de chofer inválido' });
        return;
      }
      const deleted = await UserModel.findOneAndDelete({
        _id: id,
        role: 'chofer',
      });
      if (!deleted) {
        res.status(404).json({ ok: false, message: 'Chofer no encontrado' });
        return;
      }
      res.status(200).json({
        ok: true,
        message: `Chofer ${deleted.nombre} eliminado correctamente`,
        deletedId: deleted._id,
      });
    } catch (error: any) {
      res.status(500).json({
        ok: false,
        message: error.message || 'Error al eliminar el chofer',
      });
    }
  }

  static async deleteClient(req: Request, res: Response): Promise<void> {
    try {
      const id = String(req.params.id || '');
      if (!mongoose.Types.ObjectId.isValid(id)) {
        res.status(400).json({ ok: false, message: 'ID de cliente inválido' });
        return;
      }
      const deleted = await ClientModel.findByIdAndDelete(id);
      if (!deleted) {
        res.status(404).json({ ok: false, message: 'Cliente no encontrado' });
        return;
      }
      res.status(200).json({
        ok: true,
        message: `Cliente ${deleted.nombreEmpresa} eliminado correctamente`,
        deletedId: deleted._id,
      });
    } catch (error: any) {
      res.status(500).json({
        ok: false,
        message: error.message || 'Error al eliminar el cliente',
      });
    }
  }

  static async deleteRate(req: Request, res: Response): Promise<void> {
    try {
      const id = String(req.params.id || '');
      if (!mongoose.Types.ObjectId.isValid(id)) {
        res.status(400).json({ ok: false, message: 'ID de tarifa inválido' });
        return;
      }
      const deleted = await RateModel.findByIdAndDelete(id);
      if (!deleted) {
        res.status(404).json({ ok: false, message: 'Tarifa no encontrada' });
        return;
      }
      res.status(200).json({
        ok: true,
        message: `Tarifa ${deleted.origen} -> ${deleted.destino} eliminada correctamente`,
        deletedId: deleted._id,
      });
    } catch (error: any) {
      res.status(500).json({
        ok: false,
        message: error.message || 'Error al eliminar la tarifa',
      });
    }
  }
}
