const express = require('express');

const MembershipController = require(
  '../../controllers/membership/membership.controller'
);
const AuthMiddleware = require('../../middleware/auth/auth.middleware');
const AuthorizationMiddleware = require(
  '../../middleware/authorization/authorization.middleware'
);
const UploadMiddleware = require('../../middleware/upload/upload.middleware');

const router = express.Router();

// Se monta en /api para compartir espacio con /api/clientes/:id/*.
// El router de clientes no captura estas sub-rutas (tienen un
// segmento extra), así que llegan aquí sin conflicto.
//
// Lectura de membresías/pagos: memberships.manage / payments.manage.
// Registro de pagos presenciales: memberships.manage (recepción y admin).

const autenticado = AuthMiddleware.authenticate;

// Historial de membresías y estado actual del cliente
router.get(
  '/clientes/:clienteId/suscripciones',
  autenticado,
  AuthorizationMiddleware.requirePermission('memberships.manage'),
  MembershipController.getSuscripciones
);

// Historial de pagos confirmados del cliente
router.get(
  '/clientes/:clienteId/pagos',
  autenticado,
  AuthorizationMiddleware.requirePermission('payments.manage'),
  MembershipController.getPagos
);

// Registro presencial de pago y activación de membresía.
// Acepta JSON o multipart/form-data (campo "comprobante" para SINPE).
const registrar = [
  autenticado,
  AuthorizationMiddleware.requirePermission('memberships.manage'),
  UploadMiddleware.comprobante,
  MembershipController.registrarPago
];

router.post('/suscripciones', ...registrar);
router.post('/suscripciones/renovar', ...registrar);

module.exports = router;
