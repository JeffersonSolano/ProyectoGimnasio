
class ErrorMiddleware {

  // Manejar rutas que no existen
  static notFound(req, res) {
    return res.status(404).json({
      success: false,
      message: 'Ruta no encontrada'
    });
  }

  // Manejar errores generales del servidor
  static handle(error, req, res, next) {
    console.error('Error del servidor:', error);

    const statusCode =
      Number.isInteger(error.statusCode) &&
      error.statusCode >= 400 &&
      error.statusCode <= 599
        ? error.statusCode
        : 500;

    return res.status(statusCode).json({
      success: false,
      message: statusCode === 500
        ? 'Error interno del servidor'
        : error.message || 'Error en la solicitud'
    });
  }
}

module.exports = ErrorMiddleware;
