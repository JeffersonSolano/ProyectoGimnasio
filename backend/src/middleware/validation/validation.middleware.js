const UserService = require('../../services/user/user.service');

class ValidationMiddleware {

  // Valida la estructura básica del cuerpo antes de crear un empleado.
  // Las reglas de negocio (correo único, rol permitido) las aplica el servicio.
  static validateEmployee(req, res, next) {
    try {
      UserService.validateEmployeeData(req.body);
      next();
    } catch (error) {
      next(error);
    }
  }
}

module.exports = ValidationMiddleware;
