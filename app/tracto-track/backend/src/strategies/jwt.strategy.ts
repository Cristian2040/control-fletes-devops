import jwt from 'jsonwebtoken';
import { IUser, UserRole } from '../models/user.model';

export interface JwtPayloadData {
  id: string;
  username: string;
  role: UserRole;
  empresa: string;
}

export const generateToken = (user: IUser): string => {
  const secret =
    process.env.JWT_SECRET || 'tracto_track_super_secret_jwt_key_2026';

  const payload: JwtPayloadData = {
    id: String(user._id),
    username: user.username,
    role: user.role,
    empresa: user.empresa,
  };

  return jwt.sign(payload, secret, {
    expiresIn: '7d',
  });
};

export const verifyToken = (token: string): JwtPayloadData => {
  const secret =
    process.env.JWT_SECRET || 'tracto_track_super_secret_jwt_key_2026';
  return jwt.verify(token, secret) as JwtPayloadData;
};
