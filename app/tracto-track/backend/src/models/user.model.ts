import mongoose, { Document, Schema } from 'mongoose';

export type UserRole = 'admin' | 'chofer';

export interface IUser extends Document {
  username: string;
  email: string;
  passwordHash: string;
  nombre: string;
  role: UserRole;
  empresa: string;
  telefono?: string;
  licencia?: string;
  unidadAsignada?: string;
  estadoOperativo?: 'Disponible' | 'En Ruta' | 'Descanso';
  activo: boolean;
  createdAt: Date;
  updatedAt: Date;
}

const UserSchema = new Schema<IUser>(
  {
    username: {
      type: String,
      required: true,
      unique: true,
      trim: true,
      lowercase: true,
    },
    email: {
      type: String,
      required: true,
      unique: true,
      trim: true,
      lowercase: true,
    },
    passwordHash: {
      type: String,
      required: true,
    },
    nombre: {
      type: String,
      required: true,
      trim: true,
    },
    role: {
      type: String,
      enum: ['admin', 'chofer'],
      default: 'chofer',
      required: true,
    },
    empresa: {
      type: String,
      default: 'Transportes Flores S.A.',
      trim: true,
    },
    telefono: {
      type: String,
      trim: true,
    },
    licencia: {
      type: String,
      trim: true,
      default: 'Licencia Federal B',
    },
    unidadAsignada: {
      type: String,
      trim: true,
      default: 'Sin asignar',
    },
    estadoOperativo: {
      type: String,
      enum: ['Disponible', 'En Ruta', 'Descanso'],
      default: 'Disponible',
    },
    activo: {
      type: Boolean,
      default: true,
    },
  },
  {
    timestamps: true,
  }
);

export const UserModel = mongoose.model<IUser>('User', UserSchema);
