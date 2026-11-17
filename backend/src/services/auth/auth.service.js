const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const EnvironmentConfig = require('../../config/environment');
const User = require('../../models/user/user.model');
const AuthToken = require('../../models/auth_token/auth_token.model');

function crearError(message, statusCode) {
  const error = new Error(message);
  error.statusCode = statusCode;
  return error;
}

function normalizarCorreo(correo) {
  return String(correo || '').trim().toLowerCase();
}

function sanitizarUsuario(usuario) {
  const objeto = usuario.toObject ? usuario.toObject() : { ...usuario };
  objeto.id = objeto._id ? objeto._id.toString() : objeto.id;
  delete objeto._id;
  delete objeto.passwordHash;
  return objeto;
}

class AuthService {

  static async login(data = {}) {
    const correo = normalizarCorreo(data.correo);
    const password = String(data.password || '');

    if (!correo || !password) {
      throw crearError('Ingrese su correo y contraseña.', 400);
    }

    const usuario = await User.findOne({ correo }).select('+passwordHash');

    // Mismo mensaje para no revelar si el correo existe o la contraseña falló.
    const passwordValida = usuario
      ? await bcrypt.compare(password, usuario.passwordHash || '')
      : false;

    if (!usuario || !passwordValida) {
      throw crearError('Correo o contraseña incorrectos.', 401);
    }

    if (usuario.activo === false) {
      throw crearError('La cuenta está desactivada. Contacte al administrador.', 403);
    }

    const secret = EnvironmentConfig.jwtSecret;

    if (!secret) {
      throw crearError('JWT_SECRET no está configurado en el servidor.', 500);
    }

    const token = jwt.sign(
      {
        sub: usuario._id.toString(),
        correo: usuario.correo,
        rol: usuario.rol
      },
      secret,
      { expiresIn: EnvironmentConfig.jwtExpiresIn }
    );

    return {
      token,
      user: sanitizarUsuario(usuario)
    };
  }

  static hashToken(token) {
    const crypto = require('node:crypto');
    return crypto.createHash('sha256').update(token).digest('hex');
  }

  static async logout(token) {
    if (!token) {
      throw crearError('No se proporcionó el token de sesión.', 400);
    }

    const decoded = jwt.decode(token);
    const expiresAt = decoded && decoded.exp
      ? new Date(decoded.exp * 1000)
      : new Date(Date.now() + 8 * 60 * 60 * 1000);

    const tokenHash = this.hashToken(token);

    await AuthToken.updateOne(
      { tokenHash },
      {
        $set: { expiresAt },
        $setOnInsert: { tokenHash }
      },
      { upsert: true }
    );
  }

  static async isTokenBlacklisted(token) {
    const existe = await AuthToken.exists({ tokenHash: this.hashToken(token) });
    return Boolean(existe);
  }

  static async getProfile(userId) {
    const usuario = await User.findById(userId)
      .select('-passwordHash')
      .lean();

    if (!usuario) {
      throw crearError('Usuario no encontrado.', 404);
    }

    const objeto = { ...usuario };
    objeto.id = objeto._id ? objeto._id.toString() : objeto.id;
    delete objeto._id;
    return objeto;
  }
}

module.exports = AuthService;
