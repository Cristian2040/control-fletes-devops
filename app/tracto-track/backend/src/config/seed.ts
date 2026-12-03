import dotenv from 'dotenv';
import mongoose from 'mongoose';
import { connectDatabase } from './database';

dotenv.config();

const runSeed = async () => {
  try {
    await connectDatabase();
    console.log('Semilla verificada correctamente.');
  } catch (err) {
    console.error('Falló la ejecución del seed:', err);
  } finally {
    await mongoose.disconnect();
    process.exit(0);
  }
};

runSeed();
