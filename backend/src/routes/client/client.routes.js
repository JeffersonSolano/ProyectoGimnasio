const express = require('express');
const ClientController = require('../../controllers/client/client.controller');
const AuthMiddleware = require('../../middleware/auth/auth.middleware');
const AuthorizationMiddleware = require('../../middleware/authorization/authorization.middleware');

const router = express.Router();

// Todas las operaciones de clientes requieren el permiso
// clients.manage (administrador y recepcionista).
//
// El middleware se aplica por ruta (no con router.use) para que
// las sub-rutas de otros módulos bajo /api/clientes/:id/*
// (por ejemplo /progreso del módulo de progreso físico)
// puedan continuar hacia su propio router.
const proteger = [
  AuthMiddleware.authenticate,
  AuthorizationMiddleware.requirePermission('clients.manage')
];

router.get('/', ...proteger, ClientController.listClients);
router.get('/:id', ...proteger, ClientController.getClient);
router.post('/', ...proteger, ClientController.createClient);
router.put('/:id', ...proteger, ClientController.updateClient);

// La eliminación definitiva es solo para administrador
// (los recepcionistas tienen clients.manage pero no pueden borrar).
router.delete(
  '/:id',
  AuthMiddleware.authenticate,
  AuthorizationMiddleware.requireRole('administrador'),
  ClientController.deleteClient
);

module.exports = router;
