const express = require("express");

const PhysicalProgressController = require(
  "../../controllers/physical_progress/physical_progress.controller"
);

const ProgressAuthMiddleware = require(
  "../../middleware/physical_progress/progress_auth.middleware"
);

const router = express.Router();

const identificar = ProgressAuthMiddleware.identificarUsuario;

const soloPersonal = ProgressAuthMiddleware.permitirRoles(
  "entrenador",
  "administrador"
);

const lectura = ProgressAuthMiddleware.permitirRoles(
  "entrenador",
  "administrador",
  "cliente"
);

// Búsqueda de clientes para el personal. Deben ir ANTES de
// "/progreso/:id" para que "clientes" no se tome como un id.
router.get(
  "/progreso/clientes",
  identificar,
  soloPersonal,
  PhysicalProgressController.buscarClientes
);

router.get(
  "/progreso/clientes/recientes",
  identificar,
  soloPersonal,
  PhysicalProgressController.clientesRecientes
);

router.get(
  "/clientes/:clienteId/progreso",
  identificar,
  lectura,
  PhysicalProgressController.obtenerHistorial
);

router.get(
  "/clientes/:clienteId/progreso/grafica",
  identificar,
  lectura,
  PhysicalProgressController.obtenerGrafica
);

router.post(
  "/clientes/:clienteId/progreso",
  identificar,
  soloPersonal,
  PhysicalProgressController.crearRevision
);

router.get(
  "/progreso/:id",
  identificar,
  lectura,
  PhysicalProgressController.obtenerRevision
);

router.put(
  "/progreso/:id",
  identificar,
  soloPersonal,
  PhysicalProgressController.actualizarRevision
);

router.delete(
  "/progreso/:id",
  identificar,
  soloPersonal,
  PhysicalProgressController.eliminarRevision
);

module.exports = router;
