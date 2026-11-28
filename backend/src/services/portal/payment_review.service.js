const mongoose = require("mongoose");

const Client = require("../../models/client/client.model");
const Plan = require("../../models/plan/plan.model");
const Subscription = require("../../models/membership/membership.model");
const PaymentRequest = require(
  "../../models/renewal_request/renewal_request.model"
);

const PortalService = require("./portal.service");
const MembershipService = require("../membership/membership.service");

const { crearError, resumenPlan, texto, tipoSolicitud } =
  PortalService.utilidades;

const ESTADOS = ["pendiente", "aprobada", "rechazada"];
const MOTIVO_MIN = 5;
const MOTIVO_MAX = 300;
const LIMITE = 200;

const formatoFecha = new Intl.DateTimeFormat("es-CR", {
  timeZone: "America/Costa_Rica",
  day: "2-digit",
  month: "2-digit",
  year: "numeric"
});

function validarId(id) {
  if (!mongoose.isObjectIdOrHexString(id)) {
    throw crearError("El identificador de la solicitud no es válido", 400);
  }
}

function nombreUsuario(usuario) {
  if (!usuario || typeof usuario !== "object") return null;
  return {
    nombre: usuario.nombre ?? "",
    apellidos: usuario.apellidos ?? ""
  };
}

// 404 si no existe; 409 si ya fue revisada
async function errorNoPendiente(id, session) {
  const actual = await PaymentRequest.findById(id)
    .select("estado fechaRevision")
    .session(session)
    .lean();

  if (!actual) return crearError("La solicitud no existe", 404);

  const cuando = actual.fechaRevision
    ? ` el ${formatoFecha.format(actual.fechaRevision)}`
    : "";
  const accion = actual.estado === "aprobada" ? "aprobada" : "rechazada";
  return crearError(
    `Esta solicitud ya fue ${accion}${cuando}. No se puede volver a revisar.`,
    409
  );
}

// Datos que necesita el personal para revisar una solicitud
function aItem(s, suscripcionesCliente, ahora) {
  const cliente = s.clienteId && typeof s.clienteId === "object"
    ? s.clienteId
    : null;
  const propias = suscripcionesCliente ?? [];
  const aprobacion = propias.find(
    (p) => String(p.solicitudPagoId ?? "") === String(s._id)
  );
  const membresia = PortalService.calcularEstadoMembresia(propias, ahora);

  return {
    _id: s._id,
    tipo: tipoSolicitud(s, propias),
    estado: s.estado,
    fechaSolicitud: s.fechaSolicitud,
    cliente: cliente
      ? {
          _id: cliente._id,
          codigoCliente: cliente.codigoCliente ?? null,
          nombre: cliente.usuarioId?.nombre ?? "",
          apellidos: cliente.usuarioId?.apellidos ?? "",
          estado: cliente.estado
        }
      : null,
    plan: resumenPlan(s.planId),
    monto: texto(s.monto),
    metodoPago: s.metodoPago,
    membresiaActual: {
      estado: membresia.estado,
      fechaVencimiento: membresia.fechaVencimiento
    },
    revisadoPor: nombreUsuario(s.revisadoPor),
    fechaRevision: s.fechaRevision ?? null,
    motivoRechazo: s.motivoRechazo ?? null,
    aprobacion: aprobacion
      ? {
          numeroComprobante:
            aprobacion.numeroComprobante ??
            PortalService.numeroComprobante(aprobacion),
          fechaInicio: aprobacion.fechaInicio,
          fechaVencimiento: aprobacion.fechaVencimiento
        }
      : null,
    tieneComprobante: true
  };
}

async function cargarItems(filtro, orden, ahora) {
  const solicitudes = await PaymentRequest.find(filtro)
    .select("-comprobanteUrl")
    .populate({
      path: "clienteId",
      select: "codigoCliente estado usuarioId",
      populate: { path: "usuarioId", select: "nombre apellidos" }
    })
    .populate("planId", "nombre duracionMeses")
    .populate("revisadoPor", "nombre apellidos")
    .sort(orden)
    .limit(LIMITE)
    .lean();

  const ids = [
    ...new Set(
      solicitudes
        .map((s) => s.clienteId?._id ?? s.clienteId)
        .filter(Boolean)
        .map(String)
    )
  ];

  const suscripciones = await Subscription.find({ clienteId: { $in: ids } })
    .select(
      "clienteId planId fechaInicio fechaVencimiento fechaPago " +
      "solicitudPagoId numeroComprobante"
    )
    .populate("planId", "nombre duracionMeses")
    .lean();

  const porCliente = new Map();
  for (const sub of suscripciones) {
    const clave = String(sub.clienteId);
    if (!porCliente.has(clave)) porCliente.set(clave, []);
    porCliente.get(clave).push(sub);
  }

  return solicitudes.map((s) =>
    aItem(s, porCliente.get(String(s.clienteId?._id ?? s.clienteId)), ahora)
  );
}

class PaymentReviewService {}

// GET /api/solicitudes?estado=pendiente|aprobada|rechazada|todas
// Pendientes: la más antigua primero (orden de llegada).
PaymentReviewService.listar = async function (estado, ahora = new Date()) {
  const valor = String(estado ?? "pendiente").trim() || "pendiente";

  if (valor !== "todas" && !ESTADOS.includes(valor)) {
    throw crearError(
      "El estado debe ser pendiente, aprobada, rechazada o todas",
      400
    );
  }

  const filtro = valor === "todas" ? {} : { estado: valor };
  const orden = valor === "pendiente"
    ? { fechaSolicitud: 1, _id: 1 }
    : { fechaRevision: -1, fechaSolicitud: -1, _id: -1 };

  const [conteos, solicitudes] = await Promise.all([
    PaymentRequest.aggregate([
      { $group: { _id: "$estado", total: { $sum: 1 } } }
    ]),
    cargarItems(filtro, orden, ahora)
  ]);

  const conteo = { pendiente: 0, aprobada: 0, rechazada: 0 };
  for (const c of conteos) {
    if (c._id in conteo) conteo[c._id] = c.total;
  }

  return { estado: valor, conteo, solicitudes };
};

// POST /api/solicitudes/:id/aprobar  { pagoVerificado: true }
// En una transacción: marca la solicitud, crea la suscripción con el
// pago confirmado y su comprobante interno, y reactiva al cliente.
PaymentReviewService.aprobar = async function (
  id,
  datos,
  usuario,
  ahora = new Date()
) {
  validarId(id);

  if (datos?.pagoVerificado !== true) {
    throw crearError(
      "Confirma que verificaste el ingreso del pago antes de aprobar.",
      400
    );
  }

  const session = await mongoose.startSession();
  let suscripcionId;

  try {
    await session.withTransaction(async () => {
      // Solo una aprobación gana: la condición estado=pendiente es atómica
      const solicitud = await PaymentRequest.findOneAndUpdate(
        { _id: id, estado: "pendiente" },
        {
          $set: {
            estado: "aprobada",
            revisadoPor: usuario.id,
            fechaRevision: ahora
          }
        },
        { returnDocument: "after", session }
      ).lean();

      if (!solicitud) throw await errorNoPendiente(id, session);

      const yaRegistrada = await Subscription.exists({
        solicitudPagoId: solicitud._id
      }).session(session);
      if (yaRegistrada) {
        throw crearError("El pago de esta solicitud ya fue registrado.", 409);
      }

      const [cliente, plan] = await Promise.all([
        Client.findById(solicitud.clienteId).session(session).lean(),
        Plan.findById(solicitud.planId).session(session).lean()
      ]);
      if (!cliente) throw crearError("El cliente de la solicitud ya no existe.", 409);
      if (!plan) throw crearError("El plan de la solicitud ya no existe.", 409);

      const suscripciones = await Subscription.find({ clienteId: cliente._id })
        .session(session)
        .lean();

      const { fechaInicio, fechaVencimiento } =
        MembershipService.calcularPeriodo(
          suscripciones,
          plan.duracionMeses,
          ahora
        );

      const nuevoId = new mongoose.Types.ObjectId();
      await Subscription.create(
        [
          {
            _id: nuevoId,
            clienteId: cliente._id,
            planId: plan._id,
            fechaInicio,
            fechaVencimiento,
            fechaPago: ahora,
            montoPagado: solicitud.monto,
            metodoPago: solicitud.metodoPago,
            estadoPago: "confirmado",
            solicitudPagoId: solicitud._id,
            comprobanteUrl: solicitud.comprobanteUrl,
            numeroComprobante: MembershipService.generarNumeroComprobante({
              _id: nuevoId,
              fechaPago: ahora
            }),
            observaciones: "Aprobada desde una solicitud en línea"
          }
        ],
        { session }
      );

      if (cliente.estado === "inactivo") {
        await Client.updateOne(
          { _id: cliente._id },
          { $set: { estado: "activo" } },
          { session }
        );
      }

      suscripcionId = nuevoId;
    });
  } catch (error) {
    // El índice único un_pago_por_solicitud también lo impide
    if (error?.code === 11000) {
      throw crearError("El pago de esta solicitud ya fue registrado.", 409);
    }
    throw error;
  } finally {
    await session.endSession();
  }

  const suscripcion = await Subscription.findById(suscripcionId).lean();
  const [item] = await cargarItems({ _id: id }, { _id: 1 }, ahora);

  return {
    solicitud: item,
    suscripcion: {
      _id: suscripcion._id,
      numeroComprobante: suscripcion.numeroComprobante,
      fechaInicio: suscripcion.fechaInicio,
      fechaVencimiento: suscripcion.fechaVencimiento,
      montoPagado: texto(suscripcion.montoPagado)
    }
  };
};

// POST /api/solicitudes/:id/rechazar  { motivo }
// La membresía no cambia; el cliente ve el motivo.
PaymentReviewService.rechazar = async function (
  id,
  datos,
  usuario,
  ahora = new Date()
) {
  validarId(id);

  const motivo = String(datos?.motivo ?? "").trim().replace(/\s+/g, " ");
  if (motivo.length < MOTIVO_MIN) {
    throw crearError(
      `Escribe el motivo del rechazo (mínimo ${MOTIVO_MIN} caracteres).`,
      400
    );
  }
  if (motivo.length > MOTIVO_MAX) {
    throw crearError(
      `El motivo no puede superar ${MOTIVO_MAX} caracteres.`,
      400
    );
  }

  const solicitud = await PaymentRequest.findOneAndUpdate(
    { _id: id, estado: "pendiente" },
    {
      $set: {
        estado: "rechazada",
        revisadoPor: usuario.id,
        fechaRevision: ahora,
        motivoRechazo: motivo
      }
    },
    { returnDocument: "after" }
  ).lean();

  if (!solicitud) throw await errorNoPendiente(id, null);

  const [item] = await cargarItems({ _id: id }, { _id: 1 }, ahora);
  return { solicitud: item };
};

PaymentReviewService.limites = { MOTIVO_MIN, MOTIVO_MAX };

module.exports = PaymentReviewService;
