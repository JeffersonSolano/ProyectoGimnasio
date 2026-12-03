
const mongoose = require("mongoose");

const Client = require("../../models/client/client.model");
const Subscription = require("../../models/membership/membership.model");
const PaymentRequest = require(
  "../../models/renewal_request/renewal_request.model"
);
const ComprobanteStorage = require("./comprobante.storage");

require("../../models/plan/plan.model");
require("../../models/user/user.model");

const ROLES_PERSONAL = ["administrador", "recepcionista"];

const ZONA_HORARIA = "America/Costa_Rica";
const MS_POR_DIA = 24 * 60 * 60 * 1000;

const formatoDia = new Intl.DateTimeFormat("en-CA", {
  timeZone: ZONA_HORARIA,
  year: "numeric",
  month: "2-digit",
  day: "2-digit"
});

function crearError(mensaje, statusCode) {
  const error = new Error(mensaje);
  error.statusCode = statusCode;
  return error;
}

function validarObjectId(id, mensaje) {
  if (!mongoose.isObjectIdOrHexString(id)) {
    throw crearError(mensaje, 400);
  }
}

function diaDeHoy(ahora) {
  const [anio, mes, dia] = formatoDia.format(ahora).split("-").map(Number);
  return Date.UTC(anio, mes - 1, dia) / MS_POR_DIA;
}

function diaDeFecha(fecha) {
  const f = new Date(fecha);
  return Date.UTC(f.getUTCFullYear(), f.getUTCMonth(), f.getUTCDate()) /
    MS_POR_DIA;
}

function texto(decimal) {
  return decimal == null ? null : decimal.toString();
}

function resumenPlan(plan) {
  if (!plan || typeof plan !== "object" || !plan.nombre) return null;
  return {
    _id: plan._id,
    nombre: plan.nombre,
    duracionMeses: plan.duracionMeses
  };
}

function calcularEstadoMembresia(suscripciones, ahora = new Date()) {
  const hoy = diaDeHoy(ahora);

  const periodos = suscripciones
    .map((s) => ({
      suscripcion: s,
      inicio: diaDeFecha(s.fechaInicio),
      fin: diaDeFecha(s.fechaVencimiento)
    }))
    .sort((a, b) => a.inicio - b.inicio);

  if (periodos.length === 0) {
    return {
      estado: "sin_membresia",
      vigente: false,
      fechaInicio: null,
      fechaVencimiento: null,
      diasRestantes: null,
      diasVencida: null,
      plan: null
    };
  }

  const actuales = periodos.filter((p) => p.inicio <= hoy && hoy <= p.fin);

  if (actuales.length > 0) {
    const actual = actuales.reduce((a, b) => (b.fin > a.fin ? b : a));

    let fin = actual.fin;
    let extendido = true;
    while (extendido) {
      extendido = false;
      for (const p of periodos) {
        if (p.inicio <= fin + 1 && p.fin > fin) {
          fin = p.fin;
          extendido = true;
        }
      }
    }

    return {
      estado: "vigente",
      vigente: true,
      fechaInicio: actual.suscripcion.fechaInicio,
      fechaVencimiento: new Date(fin * MS_POR_DIA),
      diasRestantes: fin - hoy,
      diasVencida: null,
      plan: resumenPlan(actual.suscripcion.planId)
    };
  }

  const futuras = periodos.filter((p) => p.inicio > hoy);
  const pasadas = periodos.filter((p) => p.fin < hoy);

  if (pasadas.length === 0 && futuras.length > 0) {
    const proxima = futuras[0];
    return {
      estado: "programada",
      vigente: false,
      fechaInicio: proxima.suscripcion.fechaInicio,
      fechaVencimiento: proxima.suscripcion.fechaVencimiento,
      diasRestantes: null,
      diasVencida: null,
      plan: resumenPlan(proxima.suscripcion.planId)
    };
  }

  const ultima = pasadas.reduce((a, b) => (b.fin > a.fin ? b : a));

  return {
    estado: "vencida",
    vigente: false,
    fechaInicio: ultima.suscripcion.fechaInicio,
    fechaVencimiento: ultima.suscripcion.fechaVencimiento,
    diasRestantes: null,
    diasVencida: hoy - ultima.fin,
    plan: resumenPlan(ultima.suscripcion.planId)
  };
}

function numeroComprobante(pago) {
  const fecha = new Date(pago.fechaPago);
  const dia = [
    fecha.getUTCFullYear(),
    String(fecha.getUTCMonth() + 1).padStart(2, "0"),
    String(fecha.getUTCDate()).padStart(2, "0")
  ].join("");

  return `CI-${dia}-${pago._id.toString().slice(-6).toUpperCase()}`;
}

async function obtenerClienteAutorizado(clienteId, usuario) {
  validarObjectId(clienteId, "El identificador del cliente no es válido");

  const cliente = await Client.findById(clienteId)
    .populate("usuarioId", "nombre apellidos correo")
    .lean();

  if (!cliente) {
    throw crearError("El cliente no existe", 404);
  }

  const esPersonal = ROLES_PERSONAL.includes(usuario.rol);
  const esElMismo = usuario.rol === "cliente" &&
    String(cliente.usuarioId?._id ?? cliente.usuarioId) === usuario.id;

  if (!esPersonal && !esElMismo) {
    throw crearError("No tienes permiso para consultar este cliente", 403);
  }

  return cliente;
}

function resumenCliente(cliente) {
  return {
    _id: cliente._id,
    codigoCliente: cliente.codigoCliente,
    nombre: cliente.usuarioId?.nombre ?? "",
    apellidos: cliente.usuarioId?.apellidos ?? "",
    estado: cliente.estado
  };
}

class PortalService {}

// GET /api/portal/mi-cliente
// El login (módulo 1) identifica al usuario, pero el portal necesita
// el cliente asociado a esa cuenta.
PortalService.obtenerMiCliente = async function (usuario) {
  if (usuario.rol !== "cliente") {
    throw crearError("Esta opción es solo para clientes", 403);
  }

  const cliente = await Client.findOne({ usuarioId: usuario.id })
    .populate("usuarioId", "nombre apellidos")
    .lean();

  if (!cliente) {
    throw crearError(
      "Tu cuenta no tiene un perfil de cliente asociado. " +
      "Comunícate con recepción.",
      404
    );
  }

  return resumenCliente(cliente);
};

PortalService.obtenerPerfil = async function (clienteId, usuario) {
  const cliente = await obtenerClienteAutorizado(clienteId, usuario);

  return {
    _id: cliente._id,
    codigoCliente: cliente.codigoCliente,
    nombre: cliente.usuarioId?.nombre ?? "",
    apellidos: cliente.usuarioId?.apellidos ?? "",
    correo: cliente.usuarioId?.correo ?? "",
    estado: cliente.estado,
    fechaNacimiento: cliente.fechaNacimiento,
    fechaRegistro: cliente.fechaRegistro,
    telefono: cliente.telefono ?? null,
    objetivos: cliente.objetivos ?? null,
    lesionesAfecciones: cliente.lesionesAfecciones ?? null
  };
};

PortalService.obtenerSuscripciones = async function (
  clienteId,
  usuario,
  ahora = new Date()
) {
  const cliente = await obtenerClienteAutorizado(clienteId, usuario);

  const suscripciones = await Subscription.find({ clienteId: cliente._id })
    .populate("planId", "nombre duracionMeses")
    .sort({ fechaInicio: -1, _id: -1 })
    .lean();

  return {
    cliente: resumenCliente(cliente),
    membresia: calcularEstadoMembresia(suscripciones, ahora),
    suscripciones: suscripciones.map((s) => ({
      _id: s._id,
      plan: resumenPlan(s.planId),
      fechaInicio: s.fechaInicio,
      fechaVencimiento: s.fechaVencimiento,
      fechaPago: s.fechaPago,
      montoPagado: texto(s.montoPagado),
      metodoPago: s.metodoPago,
      estadoPago: s.estadoPago
    }))
  };
};

PortalService.obtenerPagos = async function (clienteId, usuario) {
  const cliente = await obtenerClienteAutorizado(clienteId, usuario);

  const pagos = await Subscription.find({
    clienteId: cliente._id,
    estadoPago: "confirmado"
  })
    .populate("planId", "nombre duracionMeses")
    .sort({ fechaPago: -1, _id: -1 })
    .lean();

  return {
    cliente: resumenCliente(cliente),
    pagos: pagos.map((p) => ({
      _id: p._id,
      numeroComprobante: p.numeroComprobante ?? numeroComprobante(p),
      fechaPago: p.fechaPago,
      monto: texto(p.montoPagado),
      metodoPago: p.metodoPago,
      estadoPago: p.estadoPago,
      plan: resumenPlan(p.planId),
      periodo: {
        fechaInicio: p.fechaInicio,
        fechaVencimiento: p.fechaVencimiento
      },
      solicitudPagoId: p.solicitudPagoId ?? null
    }))
  };
};

// "inicio": el cliente no tenía membresías cuando envió la solicitud.
// "renovacion": ya tenía (o tiene) alguna. No se guarda: se calcula.
function tipoSolicitud(solicitud, suscripciones) {
  const fecha = new Date(solicitud.fechaSolicitud);
  const anterior = suscripciones.some(
    (s) =>
      String(s.solicitudPagoId ?? "") !== String(solicitud._id) &&
      new Date(s.fechaPago) <= fecha
  );
  return anterior ? "renovacion" : "inicio";
}

PortalService.obtenerSolicitudes = async function (clienteId, usuario) {
  const cliente = await obtenerClienteAutorizado(clienteId, usuario);

  const [solicitudes, suscripciones] = await Promise.all([
    PaymentRequest.find({ clienteId: cliente._id })
      .select("-comprobanteUrl -revisadoPor")
      .populate("planId", "nombre duracionMeses")
      .sort({ fechaSolicitud: -1, _id: -1 })
      .lean(),
    Subscription.find({ clienteId: cliente._id })
      .select("fechaPago solicitudPagoId")
      .lean()
  ]);

  return {
    cliente: resumenCliente(cliente),
    solicitudes: solicitudes.map((s) => ({
      _id: s._id,
      tipo: tipoSolicitud(s, suscripciones),
      fechaSolicitud: s.fechaSolicitud,
      plan: resumenPlan(s.planId),
      monto: texto(s.monto),
      metodoPago: s.metodoPago,
      estado: s.estado,
      fechaRevision: s.fechaRevision ?? null,
      motivoRechazo: s.motivoRechazo ?? null,
      tieneComprobante: true
    }))
  };
};

// Enlace temporal al comprobante adjunto. Solo para el dueño o el personal
// autorizado; el identificador guardado nunca sale del servidor.
PortalService.obtenerComprobanteSolicitud = async function (id, usuario) {
  validarObjectId(id, "El identificador de la solicitud no es válido");

  const solicitud = await PaymentRequest.findById(id)
    .select("clienteId comprobanteUrl")
    .lean();

  if (!solicitud) {
    throw crearError("La solicitud no existe", 404);
  }

  await obtenerClienteAutorizado(solicitud.clienteId.toString(), usuario);

  const enlace = ComprobanteStorage.enlaceTemporal(solicitud.comprobanteUrl);
  if (!enlace) {
    throw crearError("El archivo del comprobante no está disponible", 404);
  }

  return {
    solicitudId: solicitud._id,
    url: enlace.url,
    formato: enlace.formato,
    expiraEn: enlace.expiraEn
  };
};

PortalService.calcularEstadoMembresia = calcularEstadoMembresia;
PortalService.numeroComprobante = numeroComprobante;

// Funciones compartidas con el servicio de solicitudes de pago
PortalService.utilidades = {
  crearError,
  obtenerClienteAutorizado,
  resumenPlan,
  texto,
  tipoSolicitud
};

module.exports = PortalService;
