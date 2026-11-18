
const AuthMiddleware = require("../auth/auth.middleware");

// ==========================================================
// Control de acceso del módulo 3 (progreso físico y portal)
//
// La autenticación la hace el AuthMiddleware del módulo 1 (JWT en
// el encabezado "Authorization: Bearer <token>"), que deja el
// usuario en req.user. Aquí solo se adapta a req.usuario = { id, rol },
// que es lo que usan los servicios del módulo 3.
// ==========================================================

function crearError(mensaje, statusCode) {
  const error = new Error(mensaje);
  error.statusCode = statusCode;
  return error;
}

class ProgressAuthMiddleware {

  // Verificar el token e identificar al usuario
  static identificarUsuario(req, res, next) {
    AuthMiddleware.authenticate(req, res, (error) => {
      if (error) return next(error);

      req.usuario = {
        id: req.user._id.toString(),
        rol: req.user.rol
      };

      return next();
    });
  }

  // Permitir el acceso solo a ciertos roles
  static permitirRoles(...roles) {
    return (req, res, next) => {
      if (!req.usuario || !roles.includes(req.usuario.rol)) {
        return next(crearError(
          "No tienes permiso para realizar esta acción",
          403
        ));
      }

      return next();
    };
  }
}

module.exports = ProgressAuthMiddleware;
