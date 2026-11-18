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

  static async updateUserStatus(req, res, next) {
    try {
      const usuario = await UserService.updateUserStatus(
        req.params.id,
        req.body.activo,
        req.user._id || req.user.id
      );

      return ResponseUtil.success(
        res,
        usuario,
        usuario.activo
          ? 'Cuenta activada correctamente.'
          : 'Cuenta desactivada correctamente. Ya no puede iniciar sesión.'
      );
    } catch (error) {
      next(error);
    }
  }

  static async resetUserPassword(req, res, next) {
    try {
      const resultado = await UserService.resetPassword(
        req.params.id,
        req.body.password
      );

      return ResponseUtil.success(
        res,
        resultado,
        'Contraseña restablecida. Entréguela al usuario; no se volverá a mostrar.'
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
