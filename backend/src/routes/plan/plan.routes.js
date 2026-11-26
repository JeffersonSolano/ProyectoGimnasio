const express = require('express');

const PlanController = require('../../controllers/plan/plan.controller');
const AuthMiddleware = require('../../middleware/auth/auth.middleware');
const AuthorizationMiddleware = require(
  '../../middleware/authorization/authorization.middleware'
);

const router = express.Router();

// Lectura: administrador y recepcionista (plans.view).
// Escritura: solo administrador (plans.manage).
const leer = [
  AuthMiddleware.authenticate,
  AuthorizationMiddleware.requirePermission('plans.view')
];
const escribir = [
  AuthMiddleware.authenticate,
  AuthorizationMiddleware.requirePermission('plans.manage')
];

router.get('/', ...leer, PlanController.listPlans);
router.post('/', ...escribir, PlanController.createPlan);
router.put('/:id', ...escribir, PlanController.updatePlan);

module.exports = router;
