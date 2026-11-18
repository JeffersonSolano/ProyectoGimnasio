const multer = require("multer");

const ComprobanteStorage = require(
  "../../services/portal/comprobante.storage"
);

// Archivos recibidos como multipart/form-data.
// Se guardan en memoria (máx. 5 MB) y el servicio decide qué hacer con ellos.
const recibirComprobante = multer({
  storage: multer.memoryStorage(),
  limits: {
    fileSize: ComprobanteStorage.TAMANO_MAXIMO,
    files: 1,
    fields: 10
  }
}).single("comprobante");

function mensajeDeMulter(error) {
  switch (error.code) {
    case "LIMIT_FILE_SIZE":
      return "El comprobante no puede pesar más de 5 MB";
    case "LIMIT_FILE_COUNT":
    case "LIMIT_UNEXPECTED_FILE":
      return "Adjunta un solo archivo en el campo \"comprobante\"";
    default:
      return "No se pudo leer el archivo enviado";
  }
}

class UploadMiddleware {

  // Comprobante de pago de una solicitud (campo "comprobante")
  static comprobante(req, res, next) {
    recibirComprobante(req, res, (error) => {
      if (!error) return next();

      const respuesta = new Error(
        error instanceof multer.MulterError
          ? mensajeDeMulter(error)
          : "No se pudo leer el archivo enviado"
      );
      respuesta.statusCode = 400;
      return next(respuesta);
    });
  }
}

module.exports = UploadMiddleware;
