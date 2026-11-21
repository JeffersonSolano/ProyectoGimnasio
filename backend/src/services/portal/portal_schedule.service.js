const ClassScheduleService = require(
  "../class_schedule/class_schedule.service"
);
const Client = require("../../models/client/client.model");
const Subscription = require("../../models/membership/membership.model");
const PortalService = require("./portal.service");

const { crearError } = PortalService.utilidades;

function nombreEntrenador(entrenador) {
  if (!entrenador || typeof entrenador !== "object") return null;
  return {
    nombre: entrenador.nombre ?? "",
    apellidos: entrenador.apellidos ?? ""
  };
}

function fechaTexto(fecha) {
  const f = new Date(fecha);
  const dos = (n) => String(n).padStart(2, "0");
  return `${dos(f.getUTCDate())}/${dos(f.getUTCMonth() + 1)}/${f.getUTCFullYear()}`;
}

// El cliente solo ve los horarios con la membresía vigente
async function verificarMembresiaVigente(usuario, ahora) {
  const cliente = await Client.findOne({ usuarioId: usuario.id })
    .select("_id")
    .lean();

  if (!cliente) {
    throw crearError(
      "Tu cuenta no tiene un perfil de cliente asociado. " +
      "Comunícate con recepción.",
      404
    );
  }

  const suscripciones = await Subscription.find({ clienteId: cliente._id })
    .select("fechaInicio fechaVencimiento")
    .lean();

  const membresia = PortalService.calcularEstadoMembresia(suscripciones, ahora);

  switch (membresia.estado) {
    case "vigente":
      return;
    case "vencida":
      throw crearError(
        `Tu membresía venció el ${fechaTexto(membresia.fechaVencimiento)}. ` +
        "Renuévala para consultar los horarios de clases.",
        403
      );
    case "programada":
      throw crearError(
        `Tu membresía empieza el ${fechaTexto(membresia.fechaInicio)}. ` +
        "Desde ese día podrás consultar los horarios de clases.",
        403
      );
    default:
      throw crearError(
        "Necesitas una membresía vigente para consultar los horarios de clases.",
        403
      );
  }
}

class PortalScheduleService {}

// GET /api/portal/horarios (opcional ?dia=1..7)
PortalScheduleService.obtenerHorarios = async function (
  dia,
  usuario,
  ahora = new Date()
) {
  if (usuario.rol === "cliente") {
    await verificarMembresiaVigente(usuario, ahora);
  }

  const horarios = await ClassScheduleService.obtenerHorarios({
    dia,
    soloActivos: true
  });

  return horarios
    .filter((h) => h.tipoClaseId && h.tipoClaseId.activo !== false)
    .map((h) => ({
      _id: h._id,
      diaSemana: h.diaSemana,
      horaInicio: h.horaInicio,
      horaFin: h.horaFin,
      tipoClaseId: { _id: h.tipoClaseId._id, nombre: h.tipoClaseId.nombre },
      entrenadorId: nombreEntrenador(h.entrenadorId),
      observaciones: h.observaciones ?? "",
      activo: true
    }));
};

module.exports = PortalScheduleService;
