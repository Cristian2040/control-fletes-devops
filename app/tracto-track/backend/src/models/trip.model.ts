import mongoose, { Document, Schema } from 'mongoose';

export type TripStatus =
  | 'PENDIENTE'
  | 'EN CURSO'
  | 'COMPLETADO'
  | 'EN RUTA'
  | 'FINALIZADO'
  | 'PROGRAMADO';

export type SettlementStatus = 'PENDIENTE' | 'EN CURSO' | 'COMPLETADA';

export interface ITrip extends Document {
  folio: string;
  cliente: string;
  origen: string;
  destino: string;
  origenLat?: number;
  origenLng?: number;
  destinoLat?: number;
  destinoLng?: number;
  choferUsername: string;
  choferNombre: string;
  unidadPlaca: string;
  unidadModelo: string;
  odometroInicial: number;
  tarifa: number;
  anticipo: number;
  estado: TripStatus;
  estadoLiquidacion: SettlementStatus;
  currentLat?: number;
  currentLng?: number;
  remainingKm?: number;
  remainingMinutes?: number;
  nextInstruction?: string;
  lastLocationUpdate?: Date;
  createdAt: Date;
  updatedAt: Date;
}

const TripSchema = new Schema<ITrip>(
  {
    folio: {
      type: String,
      required: true,
      unique: true,
      trim: true,
      uppercase: true,
    },
    cliente: {
      type: String,
      required: true,
      trim: true,
    },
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
    choferUsername: {
      type: String,
      required: true,
      trim: true,
      lowercase: true,
    },
    choferNombre: {
      type: String,
      required: true,
      trim: true,
    },
    unidadPlaca: {
      type: String,
      required: true,
      trim: true,
      uppercase: true,
    },
    unidadModelo: {
      type: String,
      default: 'Kenworth T680 · 2021',
      trim: true,
    },
    odometroInicial: {
      type: Number,
      default: 148320,
    },
    tarifa: {
      type: Number,
      required: true,
    },
    anticipo: {
      type: Number,
      default: 0,
    },
    estado: {
      type: String,
      enum: [
        'PENDIENTE',
        'EN CURSO',
        'COMPLETADO',
        'EN RUTA',
        'FINALIZADO',
        'PROGRAMADO',
      ],
      default: 'PENDIENTE',
    },
    estadoLiquidacion: {
      type: String,
      enum: ['PENDIENTE', 'EN CURSO', 'COMPLETADA'],
      default: 'PENDIENTE',
    },
    currentLat: {
      type: Number,
    },
    currentLng: {
      type: Number,
    },
    remainingKm: {
      type: Number,
      default: 0,
    },
    remainingMinutes: {
      type: Number,
      default: 0,
    },
    nextInstruction: {
      type: String,
      default: 'En ruta hacia el destino',
    },
    lastLocationUpdate: {
      type: Date,
    },
  },
  { timestamps: true }
);

export const TripModel = mongoose.model<ITrip>('Trip', TripSchema);
