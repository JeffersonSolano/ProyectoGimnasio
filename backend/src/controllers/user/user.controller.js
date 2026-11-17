const UserService = require('../../services/user/user.service');
const ResponseUtil = require('../../utils/response.util');

class UserController {

  static async createEmployee(req, res, next) {
    try {
      const usuario = await UserService.createEmployee(req.body);

      return ResponseUtil.success(
        res,
        usuario,
        'Cuenta de empleado creada correctamente.',
        201
      );
    } catch (error) {
      next(error);
    }
  }

  static async listEmployees(req, res, next) {
    try {
      const usuarios = await UserService.listEmployees();

      return ResponseUtil.success(
        res,
        usuarios,
        'Empleados obtenidos correctamente.'
      );
    } catch (error) {
      next(error);
    }
  }
}

module.exports = UserController;
