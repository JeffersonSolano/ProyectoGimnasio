
const express = require('express');

const SaleController = require(
  '../../controllers/inventory/sale.controller'
);

const AuthMiddleware = require(
  '../../middleware/auth/auth.middleware'
);

const AuthorizationMiddleware = require(
  '../../middleware/authorization/authorization.middleware'
);

const router = express.Router();

// ==========================================
// AUTENTICACIÓN Y AUTORIZACIÓN
// ==========================================

// Verificar que el usuario tenga un JWT válido
router.use(AuthMiddleware.authenticate);

// Verificar que pueda gestionar ventas
router.use(
  AuthorizationMiddleware.requirePermission('sales.manage')
);

// ==========================================
// RUTAS DE VENTAS
// ==========================================


// GET: Consultar historial de ventas
router.get(
  '/',
  SaleController.obtenerVentas
);


// GET: Consultar reporte diario de ventas
router.get(
  '/reporte-diario',
  SaleController.obtenerReporteDiario
);
 
// ==========================================
// REPORTE DE VENTAS POR PERIODO
// ==========================================

// GET: Consultar ventas entre dos fechas
router.get(
  '/reporte-periodo',
  SaleController.obtenerReportePeriodo
);

// POST: Registrar una venta y descontar existencias
router.post(
  '/',
  SaleController.registrarVenta
);

module.exports = router;
