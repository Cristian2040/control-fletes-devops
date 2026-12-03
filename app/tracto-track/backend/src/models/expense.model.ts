import mongoose, { Document, Schema } from 'mongoose';

export type ExpenseType = 'Diésel' | 'Fluidos' | 'Viáticos';
export type ExpenseAuditStatus = 'pendiente' | 'aprobado' | 'rechazado';

export interface IExpense extends Document {
  codigoTicket: string;
  tripFolio: string;
  choferUsername: string;
  choferNombre: string;
  unidadPlaca: string;
  tipo: ExpenseType;
  monto: number;
  odometro: number;
  proveedor: string;
  hora: string;
  evidenciaBase64?: string;
  tamanoOriginalKb?: number;
  tamanoComprimidoKb?: number;
  sincronizado: boolean;
  estadoAuditoria: ExpenseAuditStatus;
  motivoAuditoria?: string;
  auditadoEn?: Date;
  notificadoChofer?: boolean;
  createdAt: Date;
  updatedAt: Date;
}

const ExpenseSchema = new Schema<IExpense>(
  {
    codigoTicket: {
      type: String,
      required: true,
      trim: true,
    },
    tripFolio: {
      type: String,
      default: 'FL-901',
      trim: true,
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
    tipo: {
      type: String,
      enum: ['Diésel', 'Fluidos', 'Viáticos'],
      default: 'Diésel',
      required: true,
    },
    monto: {
      type: Number,
      required: true,
    },
    odometro: {
      type: Number,
      required: true,
    },
    proveedor: {
      type: String,
      required: true,
      trim: true,
    },
    hora: {
      type: String,
      required: true,
      trim: true,
    },
    evidenciaBase64: {
      type: String,
      default: '',
    },
    tamanoOriginalKb: {
      type: Number,
      default: 1420,
    },
    tamanoComprimidoKb: {
      type: Number,
      default: 185,
    },
    sincronizado: {
      type: Boolean,
      default: true,
    },
    estadoAuditoria: {
      type: String,
      enum: ['pendiente', 'aprobado', 'rechazado'],
      default: 'pendiente',
    },
    motivoAuditoria: {
      type: String,
      default: '',
      trim: true,
    },
    auditadoEn: {
      type: Date,
    },
    notificadoChofer: {
      type: Boolean,
      default: false,
    },
  },
  { timestamps: true }
);

export const ExpenseModel = mongoose.model<IExpense>('Expense', ExpenseSchema);
