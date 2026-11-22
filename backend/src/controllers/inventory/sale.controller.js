
const SaleService = require(
  '../../services/inventory/sale.service'
);

const ResponseUtil = require(
  '../../utils/response.util'
);

class SaleController {

  // ==========================================
  // REGISTRAR UNA VENTA
  // ==========================================

  static async registrarVenta(req, res, next) {
    try {

      // El usuario viene del token JWT validado
      const usuarioId = req.user._id;

      // Registrar venta y descontar existencias
      const venta = await SaleService.registrarVenta(
        req.body,
        usuarioId
      );

      // Devolver respuesta exitosa
      return ResponseUtil.success(
        res,
        venta,
        'Venta registrada correctamente',
        201
      );

    } catch (error) {
      next(error);
    }
  }


  // ==========================================
  // CONSULTAR HISTORIAL DE VENTAS
  // ==========================================

  static async obtenerVentas(req, res, next) {
    try {

      // Obtener los parámetros de paginación
      const pagina = req.query.pagina ?? 1;
      const limite = req.query.limite ?? 20;

      // Consultar las ventas registradas
      const resultado = await SaleService.obtenerVentas(
        pagina,
        limite
      );

      // Devolver el historial
      return ResponseUtil.success(
        res,
        resultado,
        'Historial de ventas obtenido correctamente'
      );

    } catch (error) {
      next(error);
    }
  }

  // ==========================================
  // OBTENER REPORTE DIARIO DE VENTAS
  // ==========================================

  static async obtenerReporteDiario(req, res, next) {
    try {

      // Fecha solicitada: AAAA-MM-DD
      const fecha = req.query.fecha;

      // Consultar y calcular el reporte
      const reporte = await SaleService.obtenerReporteDiario(
        fecha
      );

      return ResponseUtil.success(
        res,
        reporte,
        'Reporte diario obtenido correctamente'
      );

    } catch (error) {
      next(error);
    }
  }


  // ==========================================
  // OBTENER REPORTE DE VENTAS POR PERIODO
  // ==========================================

  static async obtenerReportePeriodo(req, res, next) {
    try {

      // Fechas recibidas desde la consulta HTTP
      const { fechaInicio, fechaFin } = req.query;

      // Consultar ventas entre ambas fechas
      const reporte = await SaleService.obtenerReportePeriodo(
        fechaInicio,
        fechaFin
      );

      // Devolver los resultados al frontend
      return ResponseUtil.success(
        res,
        reporte,
        'Reporte por período obtenido correctamente'
      );

    } catch (error) {
      next(error);
    }
  }


}

module.exports = SaleController;
