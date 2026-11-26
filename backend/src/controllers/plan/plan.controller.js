const PlanService = require('../../services/plan/plan.service');
const ResponseUtil = require('../../utils/response.util');

class PlanController {

  static async listPlans(req, res, next) {
    try {
      // ?activos=true devuelve solo los disponibles para contratar
      const soloActivos = req.query.activos === 'true';
      const planes = await PlanService.listPlans(!soloActivos);

      return ResponseUtil.success(
        res,
        planes,
        'Planes obtenidos correctamente.'
      );
    } catch (error) {
      next(error);
    }
  }

  static async createPlan(req, res, next) {
    try {
      const plan = await PlanService.createPlan(req.body);

      return ResponseUtil.success(
        res,
        plan,
        'Plan creado correctamente.',
        201
      );
    } catch (error) {
      next(error);
    }
  }

  static async updatePlan(req, res, next) {
    try {
      const plan = await PlanService.updatePlan(req.params.id, req.body);

      return ResponseUtil.success(
        res,
        plan,
        'Plan actualizado correctamente.'
      );
    } catch (error) {
      next(error);
    }
  }
}

module.exports = PlanController;
