const express = require('express');

const ClassTypeController = require(
  '../../controllers/class_type/class_type.controller'
);
const AuthMiddleware = require('../../middleware/auth/auth.middleware');
const AuthorizationMiddleware = require(
  '../../middleware/authorization/authorization.middleware'
);

const router = express.Router();

// Todas las operaciones requieren sesión iniciada y el permiso
// class-types.manage (entrenador y administrador).
// La verificación se hace en el servidor, no solo ocultando botones.
router.use(AuthMiddleware.authenticate);
router.use(AuthorizationMiddleware.requirePermission('class-types.manage'));

// GET: Consultar los tipos de clase
router.get('/', ClassTypeController.obtenerTiposClase);

// POST: Registrar un tipo de clase
router.post('/', ClassTypeController.crearTipoClase);

// PUT: Modificar un tipo de clase
router.put('/:id', ClassTypeController.actualizarTipoClase);

// PATCH: Activar o desactivar un tipo de clase
router.patch('/:id/estado', ClassTypeController.cambiarEstadoTipoClase);

// DELETE: Eliminar un tipo de clase sin horarios asociados
router.delete('/:id', ClassTypeController.eliminarTipoClase);

module.exports = router;
