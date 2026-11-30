const ClassTypeService = require('../../services/class_type/class_type.service');
const ResponseUtil = require('../../utils/response.util');

class ClassTypeController {

  // GET /api/tipos-clase  (opcional: ?activo=true)
  static async obtenerTiposClase(req, res, next) {
    try {
      const tiposClase = await ClassTypeService.obtenerTiposClase({
        soloActivos: req.query.activo === 'true'
      });

      return ResponseUtil.success(
        res,
        tiposClase,
        'Tipos de clase consultados correctamente'
      );
    } catch (error) {
      next(error);
    }
  }

  // POST /api/tipos-clase
  static async crearTipoClase(req, res, next) {
    try {
      const tipoClase = await ClassTypeService.crearTipoClase(req.body);

      return ResponseUtil.success(
        res,
        tipoClase,
        'Tipo de clase registrado correctamente',
        201
      );
    } catch (error) {
      next(error);
    }
  }

  // PUT /api/tipos-clase/:id
  static async actualizarTipoClase(req, res, next) {
    try {
      const tipoClase = await ClassTypeService.actualizarTipoClase(
        req.params.id,
        req.body
      );

      return ResponseUtil.success(
        res,
        tipoClase,
        'Tipo de clase actualizado correctamente'
      );
    } catch (error) {
      next(error);
    }
  }

  // PATCH /api/tipos-clase/:id/estado
  static async cambiarEstadoTipoClase(req, res, next) {
    try {
      const tipoClase = await ClassTypeService.cambiarEstadoTipoClase(
        req.params.id,
        req.body?.activo
      );

      return ResponseUtil.success(
        res,
        tipoClase,
        tipoClase.activo
          ? 'Tipo de clase activado correctamente'
          : 'Tipo de clase desactivado correctamente'
      );
    } catch (error) {
      next(error);
    }
  }

  // DELETE /api/tipos-clase/:id
  static async eliminarTipoClase(req, res, next) {
    try {
      const tipoClase = await ClassTypeService.eliminarTipoClase(req.params.id);

      return ResponseUtil.success(
        res,
        tipoClase,
        'Tipo de clase eliminado correctamente'
      );
    } catch (error) {
      next(error);
    }
  }
}

module.exports = ClassTypeController;
