const crypto = require("node:crypto");
const cloudinary = require("cloudinary").v2;

// Carga backend/.env
require("../../config/environment");

// Comprobantes de pago adjuntos a las solicitudes (Cloudinary).
const TAMANO_MAXIMO = 5 * 1024 * 1024;
const MINUTOS_ENLACE = 5;
const FORMATOS = ["jpg", "png", "pdf"];

let configurado = false;

function crearError(mensaje, statusCode) {
  const error = new Error(mensaje);
  error.statusCode = statusCode;
  return error;
}

function carpetaBase() {
  return (process.env.CLOUDINARY_FOLDER || "gimnasio").replace(/\/+$/, "");
}

function configurar() {
  if (configurado) return;

  const { CLOUDINARY_CLOUD_NAME, CLOUDINARY_API_KEY, CLOUDINARY_API_SECRET } =
    process.env;

  if (!CLOUDINARY_CLOUD_NAME || !CLOUDINARY_API_KEY || !CLOUDINARY_API_SECRET) {
    throw crearError(
      "El almacenamiento de comprobantes no está configurado",
      503
    );
  }

  cloudinary.config({
    cloud_name: CLOUDINARY_CLOUD_NAME,
    api_key: CLOUDINARY_API_KEY,
    api_secret: CLOUDINARY_API_SECRET,
    secure: true
  });
  configurado = true;
}

// El tipo se decide por el contenido real del archivo, no por su nombre
function detectarFormato(buffer) {
  if (!Buffer.isBuffer(buffer) || buffer.length < 4) return null;

  if (buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff) {
    return "jpg";
  }
  if (
    buffer[0] === 0x89 && buffer[1] === 0x50 &&
    buffer[2] === 0x4e && buffer[3] === 0x47
  ) {
    return "png";
  }
  if (buffer.subarray(0, 5).toString("latin1") === "%PDF-") {
    return "pdf";
  }
  return null;
}

// Separa "carpeta/archivo.png" en { publicId, formato }.
// Valores antiguos (p. ej. "privado://...") no son archivos de Cloudinary.
function leerIdentificador(identificador) {
  const coincide = /^([A-Za-z0-9_\-/]+)\.(jpg|png|pdf)$/.exec(
    String(identificador ?? "")
  );
  if (!coincide || !coincide[1].startsWith(`${carpetaBase()}/`)) return null;

  return { publicId: coincide[1], formato: coincide[2] };
}

function subirBuffer(buffer, opciones) {
  return new Promise((resolver, rechazar) => {
    cloudinary.uploader
      .upload_stream(opciones, (error, resultado) =>
        error ? rechazar(error) : resolver(resultado)
      )
      .end(buffer);
  });
}

class ComprobanteStorage {}

ComprobanteStorage.TAMANO_MAXIMO = TAMANO_MAXIMO;
ComprobanteStorage.MINUTOS_ENLACE = MINUTOS_ENLACE;
ComprobanteStorage.FORMATOS = FORMATOS;
ComprobanteStorage.detectarFormato = detectarFormato;
ComprobanteStorage.leerIdentificador = leerIdentificador;

// Sube el archivo y devuelve el identificador que se guarda en la DB
ComprobanteStorage.subir = async function (buffer, clienteId) {
  const formato = detectarFormato(buffer);
  if (!formato) {
    throw crearError(
      "El comprobante debe ser una imagen JPG o PNG, o un archivo PDF",
      400
    );
  }

  configurar();

  let resultado;
  try {
    resultado = await subirBuffer(buffer, {
      folder: `${carpetaBase()}/comprobantes/${clienteId}`,
      public_id: crypto.randomUUID(),
      type: "authenticated",
      resource_type: "image",
      overwrite: false
    });
  } catch (error) {
    console.error(
      "Cloudinary no aceptó el comprobante:",
      error?.message ?? error?.error?.message ?? error
    );
    throw crearError(
      "No se pudo guardar el comprobante. Intenta de nuevo.",
      502
    );
  }

  return `${resultado.public_id}.${formato}`;
};

// Enlace temporal para ver el archivo (null si no es de Cloudinary)
ComprobanteStorage.enlaceTemporal = function (identificador, ahora = Date.now()) {
  const datos = leerIdentificador(identificador);
  if (!datos) return null;

  configurar();

  const expiraEn = Math.floor(ahora / 1000) + MINUTOS_ENLACE * 60;
  const url = cloudinary.utils.private_download_url(
    datos.publicId,
    datos.formato,
    {
      type: "authenticated",
      resource_type: "image",
      expires_at: expiraEn
    }
  );

  return {
    url,
    formato: datos.formato,
    expiraEn: new Date(expiraEn * 1000)
  };
};

// Borra un archivo (por ejemplo, si la solicitud no se pudo guardar)
ComprobanteStorage.eliminar = async function (identificador) {
  const datos = leerIdentificador(identificador);
  if (!datos) return;

  try {
    configurar();
    await cloudinary.uploader.destroy(datos.publicId, {
      type: "authenticated",
      resource_type: "image",
      invalidate: true
    });
  } catch (error) {
    console.error(
      "No se pudo borrar el comprobante en Cloudinary:",
      error?.message ?? error
    );
  }
};

module.exports = ComprobanteStorage;
