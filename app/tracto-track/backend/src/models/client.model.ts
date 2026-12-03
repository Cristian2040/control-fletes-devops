import mongoose, { Document, Schema } from 'mongoose';

export interface IClient extends Document {
  nombreEmpresa: string;
  rfc?: string;
  contacto?: string;
  telefono?: string;
  rutaFrecuente?: string;
  estado: 'Activo' | 'Inactivo';
  createdAt: Date;
  updatedAt: Date;
}

const ClientSchema = new Schema<IClient>(
  {
    nombreEmpresa: {
      type: String,
      required: true,
      trim: true,
    },
    rfc: {
      type: String,
      trim: true,
      uppercase: true,
    },
    contacto: {
      type: String,
      trim: true,
    },
    telefono: {
      type: String,
      trim: true,
    },
    rutaFrecuente: {
      type: String,
      trim: true,
      default: 'Ruta Nacional',
    },
    estado: {
      type: String,
      enum: ['Activo', 'Inactivo'],
      default: 'Activo',
    },
  },
  { timestamps: true }
);

export const ClientModel = mongoose.model<IClient>('Client', ClientSchema);
