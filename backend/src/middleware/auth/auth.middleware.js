const crypto = require('node:crypto');
const jwt = require('jsonwebtoken');
const EnvironmentConfig = require('../../config/environment');
const User = require('../../models/user/user.model');
const AuthToken = require('../../models/auth_token/auth_token.model');

function crearError(message, statusCode) {
  const error = new Error(message);
  error.statusCode = statusCode;
  return error;
}

function hashToken(token) {
  return crypto.createHash('sha256').update(token).digest('hex');
}

class AuthMiddleware {

  static async authenticate(req, res, next) {
    try {
      const authorization = req.headers.authorization || '';
      const [tipo, token] = authorization.split(' ');

      if (tipo !== 'Bearer' || !token) {
        throw crearError('No se proporcionó un token de autenticación.', 401);
      }

      const secret = EnvironmentConfig.jwtSecret;

      if (!secret) {
        throw crearError('JWT_SECRET no está configurado en el servidor.', 500);
      }

      const payload = jwt.verify(token, secret);

      if (!payload.sub) {
        throw crearError('El token no contiene un usuario válido.', 401);
      }

      const tokenInvalidado = await AuthToken.exists({
        tokenHash: hashToken(token)
      });

      if (tokenInvalidado) {
        throw crearError('La sesión fue cerrada. Inicie sesión nuevamente.', 401);
      }

      const usuario = await User.findById(payload.sub)
        .select('-passwordHash')
        .lean();

      if (!usuario || usuario.activo === false) {
        throw crearError('La cuenta no existe o está desactivada.', 401);
      }

      req.user = usuario;
      next();
    } catch (error) {
      if (error.name === 'TokenExpiredError') {
        return next(crearError('El token expiró. Inicie sesión nuevamente.', 401));
      }

      if (error.name === 'JsonWebTokenError') {
        return next(crearError('El token no es válido.', 401));
      }

      next(error);
    }
  }
}

module.exports = AuthMiddleware;
