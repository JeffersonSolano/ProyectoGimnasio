const mongoose = require("mongoose");

const Plan = require("../../models/plan/plan.model");
const Subscription = require("../../models/membership/membership.model");
const PaymentRequest = require(
  "../../models/renewal_request/renewal_request.model"
);

const PortalService = require("./portal.service");
const ComprobanteStorage = require("./comprobante.storage");
const PaymentInfo = require("../../config/payment_info");

const {
  crearError,
  obtenerClienteAutorizado,
  resumenPlan,
  texto,
  tipoSolicitud
} = PortalService.utilidades;

const METODOS_PAGO = ["sinpe", "transferencia"];

function resumenPlanConPrecio(plan) {
  return {
    _id: plan._id,
    nombre: plan.nombre,
    descripcion: plan.descripcion ?? null,
    duracionMeses: plan.duracionMeses,
    precio: texto(plan.precio)
  };
}

// Solo el cliente dueño de la cuenta crea solicitudes a su nombre
async function obtenerClientePropio(clienteId, usuario) {
  if (usuario.rol !== "cliente") {
    throw crearError("Solo el cliente puede enviar sus solicitudes", 403);
  }
  return obtenerClienteAutorizado(clienteId, usuario);
}

class PaymentRequestService {}

// GET /api/clientes/:clienteId/solicitudes/opciones
PaymentRequestService.obtenerOpciones = async function (
  clienteId,
  usuario,
  ahora = new Date()
) {
  const cliente = await obtenerClientePropio(clienteId, usuario);

  const [planes, suscripciones, pendiente] = await Promise.all([
    Plan.find({ activo: true }).sort({ duracionMeses: 1, nombre: 1 }).lean(),
    Subscription.find({ clienteId: cliente._id })
      .populate("planId", "nombre duracionMeses")
      .lean(),
    PaymentRequest.findOne({ clienteId: cliente._id, estado: "pendiente" })
      .select("fechaSolicitud planId")
      .populate("planId", "nombre duracionMeses")
      .lean()
  ]);

  const membresia = PortalService.calcularEstadoMembresia(suscripciones, ahora);

  return {
    tipo: suscripciones.length === 0 ? "inicio" : "renovacion",
    membresia: {
      estado: membresia.estado,
      fechaVencimiento: membresia.fechaVencimiento
    },
    planes: planes.map(resumenPlanConPrecio),
    solicitudPendiente: pendiente
      ? {
        _id: pendiente._id,
        fechaSolicitud: pendiente.fechaSolicitud,
        plan: resumenPlan(pendiente.planId)
      }
      : null,
    metodosPago: METODOS_PAGO,
    datosPago: PaymentInfo.datos,
    formatos: ComprobanteStorage.FORMATOS,
    tamanoMaximoMB: ComprobanteStorage.TAMANO_MAXIMO / (1024 * 1024)
  };
};

// POST /api/clientes/:clienteId/solicitudes (multipart/form-data)
// Campos: planId, metodoPago y el archivo "comprobante".
PaymentRequestService.crear = async function (
  clienteId,
  usuario,
  datos,
  archivo
) {
  const cliente = await obtenerClientePropio(clienteId, usuario);

  const planId = String(datos?.planId ?? "").trim();
  const metodoPago = String(datos?.metodoPago ?? "").trim();

  if (!mongoose.isObjectIdOrHexString(planId)) {
    throw crearError("Selecciona un plan válido", 400);
  }
  if (!METODOS_PAGO.includes(metodoPago)) {
    throw crearError("El método de pago debe ser SINPE o transferencia", 400);
  }
  if (!archivo?.buffer?.length) {
    throw crearError("Adjunta el comprobante de pago", 400);
  }
  if (!ComprobanteStorage.detectarFormato(archivo.buffer)) {
    throw crearError(
      "El comprobante debe ser una imagen JPG o PNG, o un archivo PDF",
      400
    );
  }

  const plan = await Plan.findOne({ _id: planId, activo: true }).lean();
  if (!plan) {
    throw crearError("El plan seleccionado no está disponible", 400);
  }

  const mensajePendiente =
    "Ya tienes una solicitud pendiente. Espera a que recepción la revise.";

  // Se revisa antes de subir el archivo para no guardar archivos de más
  if (await PaymentRequest.exists({
    clienteId: cliente._id,
    estado: "pendiente"
  })) {
    throw crearError(mensajePendiente, 409);
  }

  const identificador = await ComprobanteStorage.subir(
    archivo.buffer,
    cliente._id.toString()
  );

  let solicitud;
  try {
    solicitud = await PaymentRequest.create({
      clienteId: cliente._id,
      planId: plan._id,
      // El monto es el precio del plan, no lo que envíe el cliente
      monto: plan.precio,
      metodoPago,
      comprobanteUrl: identificador,
      estado: "pendiente",
      fechaSolicitud: new Date()
    });
  } catch (error) {
    await ComprobanteStorage.eliminar(identificador);
    // Índice único de Atlas: una solicitud pendiente por cliente
    if (error?.code === 11000) {
      throw crearError(mensajePendiente, 409);
    }
    throw error;
  }

  const suscripciones = await Subscription.find({ clienteId: cliente._id })
    .select("fechaPago solicitudPagoId")
    .lean();

  return {
    _id: solicitud._id,
    tipo: tipoSolicitud(solicitud, suscripciones),
    fechaSolicitud: solicitud.fechaSolicitud,
    plan: resumenPlan(plan),
    monto: texto(solicitud.monto),
    metodoPago: solicitud.metodoPago,
    estado: solicitud.estado,
    fechaRevision: null,
    motivoRechazo: null,
    tieneComprobante: true
  };
};

module.exports = PaymentRequestService;
