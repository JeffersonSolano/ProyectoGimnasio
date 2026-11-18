
const PhysicalProgressService = require(
  "../../services/physical_progress/physical_progress.service"
);

class PhysicalProgressController {

  // GET /api/progreso/clientes?buscar=texto
  static async buscarClientes(req, res, next) {
    try {
      const clientes = await PhysicalProgressService.buscarClientes(
        req.query.buscar
      );

      return res.status(200).json({
        success: true,
        data: clientes
      });

    } catch (error) {
      next(error);
    }
  }

  // GET /api/progreso/clientes/recientes
  static async clientesRecientes(req, res, next) {
    try {
      const clientes = await PhysicalProgressService.clientesRecientes(
        req.usuario
      );

      return res.status(200).json({
        success: true,
        data: clientes
      });

    } catch (error) {
      next(error);
    }
  }

  // GET /api/clientes/:clienteId/progreso
  static async obtenerHistorial(req, res, next) {
    try {
      const historial =
        await PhysicalProgressService.obtenerHistorial(
          req.params.clienteId,
          req.usuario
        );

      return res.status(200).json({
        success: true,
        data: historial
      });

    } catch (error) {
      next(error);
    }
  }

  // GET /api/clientes/:clienteId/progreso/grafica
  static async obtenerGrafica(req, res, next) {
    try {
      const grafica =
        await PhysicalProgressService.obtenerGrafica(
          req.params.clienteId,
          req.usuario
        );

      return res.status(200).json({
        success: true,
        data: grafica
      });

    } catch (error) {
      next(error);
    }
  }

  // POST /api/clientes/:clienteId/progreso
  static async crearRevision(req, res, next) {
    try {
      const revision =
        await PhysicalProgressService.crearRevision(
          req.params.clienteId,
          req.body,
          req.usuario
        );

      return res.status(201).json({
        success: true,
        message: "Revisión física registrada correctamente",
        data: revision
      });

    } catch (error) {
      next(error);
    }
  }

  // GET /api/progreso/:id
  static async obtenerRevision(req, res, next) {
    try {
      const revision =
        await PhysicalProgressService.obtenerRevision(
          req.params.id,
          req.usuario
        );

      return res.status(200).json({
        success: true,
        data: revision
      });

    } catch (error) {
      next(error);
    }
  }

  // DELETE /api/progreso/:id
  static async eliminarRevision(req, res, next) {
    try {
      const revision =
        await PhysicalProgressService.eliminarRevision(
          req.params.id,
          req.usuario
        );

      return res.status(200).json({
        success: true,
        message: "Revisión física eliminada correctamente",
        data: revision
      });

    } catch (error) {
      next(error);
    }
  }

  // PUT /api/progreso/:id
  static async actualizarRevision(req, res, next) {
    try {
      const revision =
        await PhysicalProgressService.actualizarRevision(
          req.params.id,
          req.body,
          req.usuario
        );

      return res.status(200).json({
        success: true,
        message: "Revisión física actualizada correctamente",
        data: revision
      });

    } catch (error) {
      next(error);
    }
  }
}

module.exports = PhysicalProgressController;
