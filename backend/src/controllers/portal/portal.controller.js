const PortalService = require("../../services/portal/portal.service");
const PaymentRequestService = require(
  "../../services/portal/payment_request.service"
);
const PortalScheduleService = require(
  "../../services/portal/portal_schedule.service"
);

// Responder { success, data } con el resultado del servicio
function responder(accion, status = 200) {
  return async (req, res, next) => {
    try {
      const data = await accion(req);

      return res.status(status).json({
        success: true,
        data
      });

    } catch (error) {
      next(error);
    }
  };
}

class PortalController {

  // GET /api/portal/horarios?dia=
  static obtenerHorarios = responder((req) =>
    PortalScheduleService.obtenerHorarios(req.query.dia, req.usuario)
  );

  // GET /api/portal/mi-cliente
  static obtenerMiCliente = responder((req) =>
    PortalService.obtenerMiCliente(req.usuario)
  );

  // GET /api/clientes/:clienteId
  static obtenerPerfil = responder((req) =>
    PortalService.obtenerPerfil(req.params.clienteId, req.usuario)
  );

  // GET /api/clientes/:clienteId/suscripciones
  static obtenerSuscripciones = responder((req) =>
    PortalService.obtenerSuscripciones(req.params.clienteId, req.usuario)
  );

  // GET /api/clientes/:clienteId/pagos
  static obtenerPagos = responder((req) =>
    PortalService.obtenerPagos(req.params.clienteId, req.usuario)
  );

  // GET /api/clientes/:clienteId/solicitudes
  static obtenerSolicitudes = responder((req) =>
    PortalService.obtenerSolicitudes(req.params.clienteId, req.usuario)
  );

  // GET /api/solicitudes/:id/comprobante
  static obtenerComprobanteSolicitud = responder((req) =>
    PortalService.obtenerComprobanteSolicitud(req.params.id, req.usuario)
  );

  // GET /api/clientes/:clienteId/solicitudes/opciones
  static obtenerOpcionesSolicitud = responder((req) =>
    PaymentRequestService.obtenerOpciones(req.params.clienteId, req.usuario)
  );

  // POST /api/clientes/:clienteId/solicitudes
  static crearSolicitud = responder((req) =>
    PaymentRequestService.crear(
      req.params.clienteId,
      req.usuario,
      req.body,
      req.file
    ), 201);
}

module.exports = PortalController;
