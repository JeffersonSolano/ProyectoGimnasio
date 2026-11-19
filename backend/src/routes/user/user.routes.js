const express = require('express');
const UserController = require('../../controllers/user/user.controller');
const AuthMiddleware = require('../../middleware/auth/auth.middleware');
const AuthorizationMiddleware = require('../../middleware/authorization/authorization.middleware');
const ValidationMiddleware = require('../../middleware/validation/validation.middleware');

const router = express.Router();

// Todas las operaciones de administración de usuarios
// requieren el permiso users.manage (solo administrador).
router.use(AuthMiddleware.authenticate);
router.use(AuthorizationMiddleware.requirePermission('users.manage'));

router.get('/', UserController.listEmployees);
router.post('/', ValidationMiddleware.validateEmployee, UserController.createEmployee);
router.patch('/:id/estado', UserController.updateUserStatus);
router.post('/:id/restablecer-password', UserController.resetUserPassword);

module.exports = router;
