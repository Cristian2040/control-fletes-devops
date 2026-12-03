import bcrypt from 'bcrypt';
import { UserModel, IUser } from '../models/user.model';
import { generateToken } from '../strategies/jwt.strategy';

export interface LoginResult {
  token: string;
  user: {
    id: string;
    username: string;
    email: string;
    nombre: string;
    role: 'admin' | 'chofer';
    roleLabel: string;
    empresa: string;
  };
}

export class AuthService {
  /**
   * Inicia sesión aceptando ya sea 'username' (ej: "admin") o 'email' (ej: "admin@tractotrack.com")
   */
  static async login(
    identifier: string,
    passwordPlain: string
  ): Promise<LoginResult> {
    const cleanIdentifier = identifier.trim().toLowerCase();

    const user: IUser | null = await UserModel.findOne({
      $or: [{ username: cleanIdentifier }, { email: cleanIdentifier }],
    });

    if (!user) {
      throw new Error('Usuario o contraseña incorrectos');
    }

    if (!user.activo) {
      throw new Error('Esta cuenta se encuentra desactivada. Contacta al dueño de la flotilla.');
    }

    const isPasswordValid = await bcrypt.compare(
      passwordPlain,
      user.passwordHash
    );

    if (!isPasswordValid) {
      throw new Error('Usuario o contraseña incorrectos');
    }

    const token = generateToken(user);

    return {
      token,
      user: {
        id: String(user._id),
        username: user.username,
        email: user.email,
        nombre: user.nombre,
        role: user.role,
        roleLabel:
            user.role === 'admin'
              ? 'Dueño de Flotilla'
              : 'Chofer de Unidad',
        empresa: user.empresa,
      },
    };
  }

  static async getUserById(userId: string) {
    const user = await UserModel.findById(userId).select('-passwordHash');
    if (!user) {
      throw new Error('Usuario no encontrado');
    }
    return user;
  }
}
