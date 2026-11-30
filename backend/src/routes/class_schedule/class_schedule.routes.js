const express = require('express');

const ClassScheduleController = require(
  '../../controllers/class_schedule/class_schedule.controller'
);
const AuthMiddleware = require('../../middleware/auth/auth.middleware');
const AuthorizationMiddleware = require(
  '../../middleware/authorization/authorization.middleware'
);

const router = express.Router();

// Todas las operaciones requieren sesión iniciada y el permiso
// schedules.manage (entrenador y administrador). Lo verifica el servidor.
router.use(AuthMiddleware.authenticate);
router.use(AuthorizationMiddleware.requirePermission('schedules.manage'));

// GET: Datos para el formulario (tipos de clase activos y entrenadores)
router.get('/opciones', ClassScheduleController.obtenerOpciones);

// GET: Consultar la programación semanal
router.get('/', ClassScheduleController.obtenerHorarios);

// POST: Crear un horario semanal
router.post('/', ClassScheduleController.crearHorario);

// PUT: Modificar un horario
router.put('/:id', ClassScheduleController.actualizarHorario);

// PATCH: Activar o desactivar un horario
router.patch('/:id/estado', ClassScheduleController.cambiarEstadoHorario);

router.delete(
  '/:id',
  AuthorizationMiddleware.requireRole('administrador'),
  ClassScheduleController.eliminarHorario
);

// HU-14: asignar o cambiar el entrenador sin superposiciones.
// Solo el administrador puede usar este contrato dedicado.
router.patch(
  '/:id/entrenador',
  AuthorizationMiddleware.requireRole('administrador'),
  ClassScheduleController.asignarEntrenador
);

module.exports = router;
