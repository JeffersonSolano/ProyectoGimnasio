const mongoose = require('mongoose');

const Client = require('../../models/client/client.model');
const Plan = require('../../models/plan/plan.model');
const Subscription = require('../../models/membership/membership.model');
const ComprobanteStorage = require('../portal/comprobante.storage');
const PortalService = require('../portal/portal.service');

const {
  crearError,
  texto
} = PortalService.utilidades;

const METODOS_PAGO = ['efectivo', 'sinpe', 'transferencia'];
const MS_POR_DIA = 24 * 60 * 60 * 1000;

function validarObjectId(id, mensaje) {
  if (!mongoose.isObjectIdOrHexString(id)) {
    throw crearError(mensaje, 400);
  }
}

// Suma meses calendario con ajuste de fin de mes:
// 31-ene + 1 mes -> 28/29-feb, no 3-mar.
function sumarMesesCalendario(fecha, meses) {
  const resultado = new Date(fecha.getTime());
  const dia = resultado.getUTCDate();

  resultado.setUTCMonth(resultado.getUTCMonth() + meses);

  // Si el mes destino es más corto, setUTCMonth se desborda
  // al mes siguiente; se corrige al último día del mes destino.
  if (resultado.getUTCDate() !== dia) {
    resultado.setUTCDate(0);
  }

  return resultado;
}

// Medianoche UTC del día indicado (las comparaciones de vigencia
// del portal trabajan por día, no por hora exacta).
function aMedianocheUtc(fecha) {
  return new Date(Date.UTC(
    fecha.getUTCFullYear(),
    fecha.getUTCMonth(),
    fecha.getUTCDate()
  ));
}

// Día de hoy en Costa Rica (desde las 6 p. m. en UTC ya es mañana)
const formatoDiaCr = new Intl.DateTimeFormat('en-CA', {
  timeZone: 'America/Costa_Rica',
  year: 'numeric',
  month: '2-digit',
  day: '2-digit'
});

function hoyEnCostaRica(ahora) {
  const [anio, mes, dia] = formatoDiaCr.format(ahora).split('-').map(Number);
  return new Date(Date.UTC(anio, mes - 1, dia));
}

async function obtenerCliente(clienteId) {
  validarObjectId(clienteId, 'El identificador del cliente no es válido');

  const cliente = await Client.findById(clienteId).lean();
  if (!cliente) {
    throw crearError('Cliente no encontrado.', 404);
  }
  return cliente;
}

// Resumen del plan para la respuesta de la API
function resumenPlanApi(plan) {
  if (!plan) return null;
  const objeto = typeof plan.toObject === 'function' ? plan.toObject() : plan;
  return {
    id: objeto._id ? objeto._id.toString() : objeto.id,
    _id: objeto._id,
    nombre: objeto.nombre,
    duracionMeses: objeto.duracionMeses,
    precio: texto(objeto.precio)
  };
}

// Respuesta de una suscripción/pago con su comprobante visible
function aplanarSuscripcion(suscripcion, ahora = Date.now()) {
  const objeto =
    typeof suscripcion.toObject === 'function'
      ? suscripcion.toObject()
      : suscripcion;

  const plan = objeto.planId && typeof objeto.planId === 'object'
    ? objeto.planId
    : null;

  const comprobante = objeto.comprobanteUrl
    ? ComprobanteStorage.enlaceTemporal(objeto.comprobanteUrl, ahora)
    : null;

  return {
    id: objeto._id ? objeto._id.toString() : objeto.id,
    numeroComprobante: objeto.numeroComprobante ?? null,
    clienteId: objeto.clienteId
      ? objeto.clienteId.toString()
      : null,
    plan: plan ? resumenPlanApi(plan) : null,
    fechaInicio: objeto.fechaInicio,
    fechaVencimiento: objeto.fechaVencimiento,
    fechaPago: objeto.fechaPago,
    montoPagado: texto(objeto.montoPagado),
    metodoPago: objeto.metodoPago,
    estadoPago: objeto.estadoPago,
    tieneComprobante: Boolean(objeto.comprobanteUrl),
    comprobante: comprobante
      ? {
          url: comprobante.url,
          formato: comprobante.formato,
          expiraEn: comprobante.expiraEn
        }
      : null,
    observaciones: objeto.observaciones ?? null
  };
}

// Número interno del comprobante: CI-AAAAMMDD-XXXXXX
function generarNumeroComprobante(suscripcion) {
  const fecha = new Date(suscripcion.fechaPago);
  const dia = [
    fecha.getUTCFullYear(),
    String(fecha.getUTCMonth() + 1).padStart(2, '0'),
    String(fecha.getUTCDate()).padStart(2, '0')
  ].join('');

  return `CI-${dia}-${suscripcion._id.toString().slice(-6).toUpperCase()}`;
}

// Cálculo de fechas:
// - Membresía vigente -> la nueva empieza donde termina la actual
//   (la renovación anticipada conserva el tiempo restante).
// - Sin membresía o vencida -> empieza hoy.
function calcularPeriodo(suscripciones, duracionMeses, ahora = new Date()) {
  const membresia = PortalService.calcularEstadoMembresia(
    suscripciones,
    ahora
  );

  const vigente = membresia.vigente && membresia.fechaVencimiento;
  const fechaInicio = vigente
    ? aMedianocheUtc(new Date(membresia.fechaVencimiento))
    : hoyEnCostaRica(ahora);

  return {
    fechaInicio,
    fechaVencimiento: sumarMesesCalendario(fechaInicio, duracionMeses)
  };
}

class MembershipService {}

// GET /api/clientes/:id/suscripciones
// Estado actual de la membresía + historial completo de pagos.
MembershipService.getSuscripciones = async function (clienteId) {
  const cliente = await obtenerCliente(clienteId);

  const suscripciones = await Subscription.find({ clienteId: cliente._id })
    .populate('planId', 'nombre duracionMeses precio')
    .sort({ fechaPago: -1, fechaInicio: -1 })
    .lean();

  const membresia = PortalService.calcularEstadoMembresia(
    suscripciones,
    new Date()
  );

  return {
    membresia: {
      estado: membresia.estado,
      vigente: membresia.vigente,
      fechaInicio: membresia.fechaInicio,
      fechaVencimiento: membresia.fechaVencimiento,
      diasRestantes: membresia.diasRestantes,
      diasVencida: membresia.diasVencida,
      plan: membresia.plan
    },
    suscripciones: suscripciones.map((s) => aplanarSuscripcion(s))
  };
};

// GET /api/clientes/:id/pagos
// Historial de pagos confirmados (= suscripciones registradas).
MembershipService.getPagos = async function (clienteId) {
  const cliente = await obtenerCliente(clienteId);

  const suscripciones = await Subscription.find({ clienteId: cliente._id })
    .populate('planId', 'nombre duracionMeses precio')
    .sort({ fechaPago: -1 })
    .lean();

  return suscripciones.map((s) => aplanarSuscripcion(s));
};

// POST /api/suscripciones y POST /api/suscripciones/renovar
// Registra el pago presencial confirmado y crea la suscripción.
// metodoPago: efectivo | sinpe | transferencia.
// SINPE exige comprobante (se guarda en Cloudinary).
MembershipService.registrarPago = async function (
  datos,
  archivo
) {
  const clienteId = String(datos?.clienteId ?? '').trim();
  const planId = String(datos?.planId ?? '').trim();
  const metodoPago = String(datos?.metodoPago ?? '').trim();

  const cliente = await obtenerCliente(clienteId);

  validarObjectId(planId, 'Selecciona un plan válido');

  if (!METODOS_PAGO.includes(metodoPago)) {
    throw crearError(
      'El método de pago debe ser efectivo, SINPE o transferencia.',
      400
    );
  }

  // El comprobante es obligatorio solo para SINPE
  if (metodoPago === 'sinpe' && !archivo?.buffer?.length) {
    throw crearError(
      'Para pagos por SINPE debes adjuntar el comprobante.',
      400
    );
  }

  const plan = await Plan.findOne({ _id: planId, activo: true }).lean();
  if (!plan) {
    throw crearError('El plan seleccionado no está disponible.', 400);
  }

  const ahora = new Date();
  const suscripciones = await Subscription.find({
    clienteId: cliente._id
  }).lean();

  const { fechaInicio, fechaVencimiento } = calcularPeriodo(
    suscripciones,
    plan.duracionMeses,
    ahora
  );

  // Monto: si el personal lo digita se respeta; si no, es el precio
  // vigente del plan al momento del pago.
  let montoPagado = plan.precio;
  const montoTexto = String(datos?.monto ?? '').trim();
  if (montoTexto) {
    const monto = Number(montoTexto);
    if (!Number.isFinite(monto) || monto < 0.01) {
      throw crearError('El monto debe ser mayor o igual a 0.01.', 400);
    }
    montoPagado = mongoose.Types.Decimal128.fromString(
      monto.toFixed(2)
    );
  }

  // Primero se sube el comprobante; si la suscripción falla se borra
  let identificador = null;
  if (archivo?.buffer?.length) {
    if (!ComprobanteStorage.detectarFormato(archivo.buffer)) {
      throw crearError(
        'El comprobante debe ser una imagen JPG o PNG, o un archivo PDF.',
        400
      );
    }
    identificador = await ComprobanteStorage.subir(
      archivo.buffer,
      cliente._id.toString()
    );
  }

  let suscripcion;
  try {
    suscripcion = await Subscription.create({
      clienteId: cliente._id,
      planId: plan._id,
      fechaInicio,
      fechaVencimiento,
      fechaPago: ahora,
      montoPagado,
      metodoPago,
      estadoPago: 'confirmado',
      comprobanteUrl: identificador,
      observaciones: String(datos?.observaciones ?? '').trim() || undefined
    });
  } catch (error) {
    if (identificador) {
      await ComprobanteStorage.eliminar(identificador);
    }
    throw error;
  }

  // Número interno del comprobante de referencia
  suscripcion.numeroComprobante =
    generarNumeroComprobante(suscripcion);
  await suscripcion.save();

  // Un pago confirmado reactiva al cliente si estaba inactivo
  if (cliente.estado === 'inactivo') {
    await Client.updateOne(
      { _id: cliente._id },
      { $set: { estado: 'activo' } }
    );
  }

  // Recargar con el plan poblado para la respuesta
  const completa = await Subscription.findById(suscripcion._id)
    .populate('planId', 'nombre duracionMeses precio')
    .lean();

  return {
    suscripcion: aplanarSuscripcion(completa)
  };
};

// Expuesta para pruebas unitarias del cálculo de fechas
MembershipService.sumarMesesCalendario = sumarMesesCalendario;
MembershipService.aMedianocheUtc = aMedianocheUtc;

// Reutilizadas por la aprobación de solicitudes en línea (HU-11)
MembershipService.calcularPeriodo = calcularPeriodo;
MembershipService.generarNumeroComprobante = generarNumeroComprobante;

module.exports = MembershipService;
