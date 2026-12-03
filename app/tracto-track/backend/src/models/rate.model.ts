import mongoose, { Document, Schema } from 'mongoose';

export interface IRate extends Document {
  origen: string;
  destino: string;
  origenLat?: number;
  origenLng?: number;
  destinoLat?: number;
  destinoLng?: number;
  distanciaKm?: number;
  cliente?: string;
  tarifaPactada: number;
  anticipoSugerido: number;
  estado: 'Vigente' | 'Inactiva';
  createdAt: Date;
  updatedAt: Date;
}

const RateSchema = new Schema<IRate>(
  {
    origen: {
      type: String,
      required: true,
      trim: true,
    },
    destino: {
      type: String,
      required: true,
      trim: true,
    },
    origenLat: {
      type: Number,
    },
    origenLng: {
      type: Number,
    },
    destinoLat: {
      type: Number,
    },
    destinoLng: {
      type: Number,
    },
    distanciaKm: {
      type: Number,
      default: 0,
    },
    cliente: {
      type: String,
      trim: true,
      default: 'General',
    },
    tarifaPactada: {
      type: Number,
      required: true,
    },
    anticipoSugerido: {
      type: Number,
      default: 0,
    },
    estado: {
      type: String,
      enum: ['Vigente', 'Inactiva'],
      default: 'Vigente',
    },
  },
  { timestamps: true }
);

export const RateModel = mongoose.model<IRate>('Rate', RateSchema);
