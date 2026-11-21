const express = require("express");

const PortalController = require(
  "../../controllers/portal/portal.controller"
);

const ProgressAuthMiddleware = require(
  "../../middleware/physical_progress/progress_auth.middleware"
);

const UploadMiddleware = require("../../middleware/upload/upload.middleware");

const AuthorizationMiddleware = require(
  "../../middleware/authorization/authorization.middleware"
);

const router = express.Router();

const identificar = ProgressAuthMiddleware.identificarUsuario;

const lectura = ProgressAuthMiddleware.permitirRoles(
  "cliente",
  "administrador",
  "recepcionista"
);

const soloCliente = ProgressAuthMiddleware.permitirRoles("cliente");

const verHorarios = AuthorizationMiddleware.requirePermission("schedule.view");

router.get(
  "/portal/horarios",
  identificar,
  verHorarios,
  PortalController.obtenerHorarios
);

router.get(
  "/portal/mi-cliente",
  identificar,
  PortalController.obtenerMiCliente
);

router.get(
  "/portal/clientes/:clienteId",
  identificar,
  lectura,
  PortalController.obtenerPerfil
);

router.get(
  "/portal/clientes/:clienteId/suscripciones",
  identificar,
  lectura,
  PortalController.obtenerSuscripciones
);

router.get(
  "/portal/clientes/:clienteId/pagos",
  identificar,
  lectura,
  PortalController.obtenerPagos
);

router.get(
  "/portal/clientes/:clienteId/solicitudes",
  identificar,
  lectura,
  PortalController.obtenerSolicitudes
);

router.get(
  "/portal/clientes/:clienteId/solicitudes/opciones",
  identificar,
  soloCliente,
  PortalController.obtenerOpcionesSolicitud
);

router.post(
  "/portal/clientes/:clienteId/solicitudes",
  identificar,
  soloCliente,
  UploadMiddleware.comprobante,
  PortalController.crearSolicitud
);

router.get(
  "/solicitudes/:id/comprobante",
  identificar,
  lectura,
  PortalController.obtenerComprobanteSolicitud
);

module.exports = router;
