const AuthService = require('../../services/auth/auth.service');
const ResponseUtil = require('../../utils/response.util');

class AuthController {

  static async login(req, res, next) {
    try {
      const resultado = await AuthService.login(req.body);

      return ResponseUtil.success(
        res,
        resultado,
        'Inicio de sesión correcto.'
      );
    } catch (error) {
      next(error);
    }
  }

  static async logout(req, res, next) {
    try {
      const authorization = req.headers.authorization || '';
      const token = authorization.startsWith('Bearer ')
        ? authorization.slice(7)
        : '';

      await AuthService.logout(token);

      return ResponseUtil.success(
        res,
        null,
        'Sesión cerrada correctamente.'
      );
    } catch (error) {
      next(error);
    }
  }

  static async me(req, res, next) {
    try {
      const usuario = await AuthService.getProfile(req.user._id || req.user.id);

      return ResponseUtil.success(
        res,
        usuario,
        'Perfil obtenido correctamente.'
      );
    } catch (error) {
      next(error);
    }
  }
}

module.exports = AuthController;
