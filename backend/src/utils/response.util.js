class ResponseUtil {

  static success(res, data = null, message = 'Operación exitosa', statusCode = 200) {
    return res.status(statusCode).json({
      success: true,
      message,
      data
    });
  }

  static error(res, message = 'Error en la solicitud', statusCode = 400) {
    return res.status(statusCode).json({
      success: false,
      message,
      data: null
    });
  }
}

module.exports = ResponseUtil;
