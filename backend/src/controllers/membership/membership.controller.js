const MembershipService = require('../../services/membership/membership.service');
const ResponseUtil = require('../../utils/response.util');

class MembershipController {

  static async getSuscripciones(req, res, next) {
    try {
      const resultado = await MembershipService.getSuscripciones(
        req.params.clienteId
      );

      return ResponseUtil.success(
        res,
        resultado,
        'Membresía e historial obtenidos correctamente.'
      );
    } catch (error) {
      next(error);
    }
  }

  static async getPagos(req, res, next) {
    try {
      const pagos = await MembershipService.getPagos(req.params.clienteId);

      return ResponseUtil.success(
        res,
        pagos,
        'Historial de pagos obtenido correctamente.'
      );
    } catch (error) {
      next(error);
    }
  }

  static async registrarPago(req, res, next) {
    try {
      const resultado = await MembershipService.registrarPago(
        req.body,
        req.file
      );

      return ResponseUtil.success(
        res,
        resultado,
        'Pago registrado y membresía activada correctamente.',
        201
      );
    } catch (error) {
      next(error);
    }
  }
}

module.exports = MembershipController;
