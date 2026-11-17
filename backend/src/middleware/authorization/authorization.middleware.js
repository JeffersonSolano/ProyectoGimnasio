const { hasPermission } = require('../../config/permissions');

function crearError(message, statusCode) {
  const error = new Error(message);
  error.statusCode = statusCode;
  return error;
}

class AuthorizationMiddleware {

  static can(user, permission) {
    if (!user || !user.rol) {
      return false;
    }

    return hasPermission(user.rol, permission);
  }

  static requireRole(...roles) {
    return (req, res, next) => {
      if (!req.user) {
        return next(crearError('Debe iniciar sesión para continuar.', 401));
      }

      if (!roles.includes(req.user.rol)) {
        return next(
          crearError('No tiene permisos para realizar esta acción.', 403)
        );
      }

      next();
    };
  }

  static requirePermission(permission) {
    return (req, res, next) => {
      if (!req.user) {
        return next(crearError('Debe iniciar sesión para continuar.', 401));
      }

      if (!this.can(req.user, permission)) {
        return next(
          crearError('No tiene permisos para realizar esta acción.', 403)
        );
      }

      next();
    };
  }
}

module.exports = AuthorizationMiddleware;
