const express = require("express");

const PortalController = require(
  "../../controllers/portal/portal.controller"
);

const ProgressAuthMiddleware = require(
  "../../middleware/physical_progress/progress_auth.middleware"
);

const UploadMiddleware = require("../../middleware/upload/upload.middleware");

const router = express.Router();

const identificar = ProgressAuthMiddleware.identificarUsuario;

const lectura = ProgressAuthMiddleware.permitirRoles(
  "cliente",
  "administrador",
  "recepcionista"
);

const soloCliente = ProgressAuthMiddleware.permitirRoles("cliente");

router.get(
  "/portal/mi-cliente",
  identificar,
  PortalController.obtenerMiCliente
);

router.get(
  "/clientes/:clienteId",
  identificar,
  lectura,
  PortalController.obtenerPerfil
);

router.get(
  "/clientes/:clienteId/suscripciones",
  identificar,
  lectura,
  PortalController.obtenerSuscripciones
);

router.get(
  "/clientes/:clienteId/pagos",
  identificar,
  lectura,
  PortalController.obtenerPagos
);

router.get(
  "/clientes/:clienteId/solicitudes",
  identificar,
  lectura,
  PortalController.obtenerSolicitudes
);

router.get(
  "/clientes/:clienteId/solicitudes/opciones",
  identificar,
  soloCliente,
  PortalController.obtenerOpcionesSolicitud
);

router.post(
  "/clientes/:clienteId/solicitudes",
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
