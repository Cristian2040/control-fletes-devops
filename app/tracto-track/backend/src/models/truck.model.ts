import mongoose, { Document, Schema } from 'mongoose';

export type TruckStatus = 'Disponible' | 'En Ruta' | 'En Taller';

export interface ITruck extends Document {
  placa: string;
  modelo: string;
  anio: number;
  odometro: number;
  estado: TruckStatus;
  createdAt: Date;
  updatedAt: Date;
}

const TruckSchema = new Schema<ITruck>(
  {
    placa: {
      type: String,
      required: true,
      unique: true,
      trim: true,
      uppercase: true,
    },
    modelo: {
      type: String,
      required: true,
      trim: true,
    },
    anio: {
      type: Number,
      required: true,
    },
    odometro: {
      type: Number,
      default: 0,
    },
    estado: {
      type: String,
      enum: ['Disponible', 'En Ruta', 'En Taller'],
      default: 'Disponible',
    },
  },
  { timestamps: true }
);

export const TruckModel = mongoose.model<ITruck>('Truck', TruckSchema);
