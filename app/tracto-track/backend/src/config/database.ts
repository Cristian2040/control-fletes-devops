import mongoose from 'mongoose';
import bcrypt from 'bcrypt';
import { UserModel } from '../models/user.model';
import { TruckModel } from '../models/truck.model';
import { ClientModel } from '../models/client.model';
import { RateModel } from '../models/rate.model';
import { TripModel } from '../models/trip.model';
import { ExpenseModel } from '../models/expense.model';

export const connectDatabase = async (): Promise<void> => {
  const mongoUri =
    process.env.MONGODB_URI || 'mongodb://127.0.0.1:27017/tracto_track';

  try {
    await mongoose.connect(mongoUri);
    const safeUri = mongoUri.replace(/\/\/([^:]+):([^@]+)@/, '//$1:***@');
    console.log('Conectado a MongoDB:', safeUri);
    await seedInitialData();
  } catch (error) {
    console.error('Error al conectar a MongoDB:', error);
    throw error;
  }
};

export const seedInitialData = async (): Promise<void> => {
  try {
    // 1. Semilla de Admin y actualización de nombre si chofer1 tenía el nombre antiguo
    await UserModel.updateOne(
      {
        username: 'chofer1',
        nombre: 'Carlos Ramírez (Operador Unidad #01)',
      },
      { $set: { nombre: 'Jorge González' } }
    );

    const existingAdmin = await UserModel.findOne({ username: 'admin' });
    if (!existingAdmin) {
      const passwordHash = await bcrypt.hash('admin123', 10);
      await UserModel.create({
        username: 'admin',
        email: 'admin@tractotrack.com',
        passwordHash,
        nombre: 'Dueño de Flotilla (Admin)',
        role: 'admin',
        empresa: 'Transportes Flores S.A.',
        activo: true,
      });
      console.log('🌱 Admin creado -> admin / admin123');
    }

    // 2. Semilla de Choferes iniciales
    const existingChofer = await UserModel.findOne({ username: 'chofer1' });
    if (!existingChofer) {
      const passwordHash = await bcrypt.hash('chofer123', 10);
      await UserModel.insertMany([
        {
          username: 'chofer1',
          email: 'jorge@tractotrack.com',
          passwordHash,
          nombre: 'Jorge González',
          role: 'chofer',
          empresa: 'Transportes Flores S.A.',
          telefono: '+52 81 1234 5678',
          licencia: 'Licencia Federal B',
          unidadAsignada: 'NLZ-8823-A',
          estadoOperativo: 'En Ruta',
          activo: true,
        },
        {
          username: 'ricardo',
          email: 'ricardo@tractotrack.com',
          passwordHash,
          nombre: 'Ricardo Morales',
          role: 'chofer',
          empresa: 'Transportes Flores S.A.',
          telefono: '+52 81 8765 4321',
          licencia: 'Licencia Federal B',
          unidadAsignada: 'SLP-4421-B',
          estadoOperativo: 'En Ruta',
          activo: true,
        },
      ]);
      console.log('Choferes semilla creados -> chofer1 / chofer123');
    }

    // 3. Semilla de Camiones iniciales
    const trucksCount = await TruckModel.countDocuments();
    if (trucksCount === 0) {
      await TruckModel.insertMany([
        {
          placa: 'NLZ-8823-A',
          modelo: 'Kenworth T680',
          anio: 2021,
          odometro: 148320,
          estado: 'En Ruta',
        },
        {
          placa: 'SLP-4421-B',
          modelo: 'Freightliner Cascadia',
          anio: 2019,
          odometro: 210450,
          estado: 'Disponible',
        },
        {
          placa: 'MTY-9902-C',
          modelo: 'Peterbilt 579',
          anio: 2022,
          odometro: 95400,
          estado: 'En Taller',
        },
      ]);
      console.log('Camiones semilla creados');
    }

    // 4. Semilla de Clientes iniciales
    const clientsCount = await ClientModel.countDocuments();
    if (clientsCount === 0) {
      await ClientModel.insertMany([
        {
          nombreEmpresa: 'CEMEX S.A.',
          rfc: 'CEM880101AAA',
          contacto: 'Ing. Roberto Garza',
          telefono: '81 8328 3000',
          rutaFrecuente: 'Nuevo Laredo a CDMX Centro',
          estado: 'Activo',
        },
        {
          nombreEmpresa: 'Gruma Corp.',
          rfc: 'GRU920512BBB',
          contacto: 'Lic. Mariana Solís',
          telefono: '81 8399 3300',
          rutaFrecuente: 'San Luis Potosí a Guadalajara',
          estado: 'Activo',
        },
      ]);
      console.log('Clientes semilla creados');
    }

    // 5. Semilla de Tarifas iniciales
    const ratesCount = await RateModel.countDocuments();
    if (ratesCount === 0) {
      await RateModel.insertMany([
        {
          origen: 'Nuevo Laredo',
          destino: 'CDMX Centro',
          cliente: 'CEMEX S.A.',
          tarifaPactada: 18500,
          anticipoSugerido: 9250,
          estado: 'Vigente',
        },
        {
          origen: 'San Luis Potosí',
          destino: 'Guadalajara',
          cliente: 'Gruma Corp.',
          tarifaPactada: 12400,
          anticipoSugerido: 6200,
          estado: 'Vigente',
        },
      ]);
      console.log('Tarifas semilla creadas');
    }

    // 6. Semilla de Viajes y Fletes iniciales
    const tripsCount = await TripModel.countDocuments();
    if (tripsCount === 0) {
      await TripModel.insertMany([
        {
          folio: 'FL-901',
          cliente: 'CEMEX S.A.',
          origen: 'Nuevo Laredo',
          destino: 'CDMX Centro',
          choferUsername: 'chofer1',
          choferNombre: 'Jorge González',
          unidadPlaca: 'NLZ-8823-A',
          unidadModelo: 'Kenworth T680 · 2021',
          odometroInicial: 148320,
          tarifa: 18500,
          anticipo: 9250,
          estado: 'EN RUTA',
        },
        {
          folio: 'FL-900',
          cliente: 'Gruma Corp.',
          origen: 'San Luis Potosí',
          destino: 'Guadalajara',
          choferUsername: 'ricardo',
          choferNombre: 'Ricardo Morales',
          unidadPlaca: 'SLP-4421-B',
          unidadModelo: 'Freightliner Cascadia · 2019',
          odometroInicial: 210450,
          tarifa: 12400,
          anticipo: 6200,
          estado: 'EN RUTA',
        },
      ]);
      console.log('Viajes semilla creados -> FL-901 y FL-900');
    }

    // 7. Semilla de Gastos / Comprobantes iniciales
    const expensesCount = await ExpenseModel.countDocuments();
    if (expensesCount === 0) {
      await ExpenseModel.insertMany([
        {
          codigoTicket: '#TT-240918-01',
          tripFolio: 'FL-901',
          choferUsername: 'chofer1',
          choferNombre: 'Jorge González',
          unidadPlaca: 'NLZ-8823-A',
          tipo: 'Diésel',
          monto: 1240.0,
          odometro: 148320,
          proveedor: 'PEMEX Nuevo Laredo',
          hora: '07:42',
          sincronizado: true,
          estadoAuditoria: 'pendiente',
        },
        {
          codigoTicket: '#TT-240918-02',
          tripFolio: 'FL-901',
          choferUsername: 'chofer1',
          choferNombre: 'Jorge González',
          unidadPlaca: 'NLZ-8823-A',
          tipo: 'Fluidos',
          monto: 380.0,
          odometro: 148450,
          proveedor: 'Taller Caminos',
          hora: '09:15',
          sincronizado: true,
          estadoAuditoria: 'aprobado',
        },
        {
          codigoTicket: '#TT-240918-03',
          tripFolio: 'FL-901',
          choferUsername: 'chofer1',
          choferNombre: 'Jorge González',
          unidadPlaca: 'NLZ-8823-A',
          tipo: 'Viáticos',
          monto: 650.0,
          odometro: 148600,
          proveedor: 'Caseta MTY-SLP',
          hora: '11:30',
          sincronizado: true,
          estadoAuditoria: 'pendiente',
        },
      ]);
      console.log('Comprobantes semilla creados');
    }
  } catch (error) {
    console.error('Error ejecutando datos semilla:', error);
  }
};
