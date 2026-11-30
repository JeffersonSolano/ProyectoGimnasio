const ClassScheduleService = require(
    '../../services/class_schedule/class_schedule.service'
);
const ResponseUtil = require('../../utils/response.util');

class ClassScheduleController {

    // GET /api/horarios  (opcional: ?dia=1 y ?activo=true)
    static async obtenerHorarios(req, res, next) {
        try {
            const horarios = await ClassScheduleService.obtenerHorarios({
                dia: req.query.dia,
                soloActivos: req.query.activo === 'true'
            });

            return ResponseUtil.success(
                res,
                horarios,
                'Horarios consultados correctamente'
            );
        } catch (error) {
            next(error);
        }
    }

    // GET /api/horarios/opciones
    static async obtenerOpciones(req, res, next) {
        try {
            const opciones = await ClassScheduleService.obtenerOpciones(req.user);

            return ResponseUtil.success(
                res,
                opciones,
                'Opciones consultadas correctamente'
            );
        } catch (error) {
            next(error);
        }
    }

    // POST /api/horarios
    static async crearHorario(req, res, next) {
        try {
            const horario = await ClassScheduleService.crearHorario(
                req.body,
                req.user
            );

            return ResponseUtil.success(
                res,
                horario,
                'Horario creado correctamente',
                201
            );
        } catch (error) {
            next(error);
        }
    }

    // PUT /api/horarios/:id
    static async actualizarHorario(req, res, next) {
        try {
            const horario = await ClassScheduleService.actualizarHorario(
                req.params.id,
                req.body,
                req.user
            );

            return ResponseUtil.success(
                res,
                horario,
                'Horario actualizado correctamente'
            );
        } catch (error) {
            next(error);
        }
    }

    // DELETE /api/horarios/:id
    static async eliminarHorario(req, res, next) {
        try {
            await ClassScheduleService.eliminarHorario(req.params.id);
            return ResponseUtil.success(res, null, 'Horario eliminado correctamente');
        } catch (error) {
            next(error);
        }
    }

    // PATCH /api/horarios/:id/estado
    static async cambiarEstadoHorario(req, res, next) {
        try {
            const horario = await ClassScheduleService.cambiarEstadoHorario(
                req.params.id,
                req.body?.activo
            );

            return ResponseUtil.success(
                res,
                horario,
                horario.activo
                    ? 'Horario activado correctamente'
                    : 'Horario desactivado correctamente'
            );
        } catch (error) {
            next(error);
        }
    }

    // PATCH /api/horarios/:id/entrenador
    static async asignarEntrenador(req, res, next) {
        try {
            const horario = await ClassScheduleService.asignarEntrenador(
                req.params.id,
                req.body?.entrenadorId
            );

            return ResponseUtil.success(
                res,
                horario,
                'Entrenador asignado correctamente'
            );
        } catch (error) {
            next(error);
        }
    }
}

module.exports = ClassScheduleController;
