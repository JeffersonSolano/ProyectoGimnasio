const mongoose = require('mongoose');

const ClassSchedule = require('../../models/class_schedule/class_schedule.model');
const ClassType = require('../../models/class_type/class_type.model');
const User = require('../../models/user/user.model');

const HORA_REGEX = /^([01][0-9]|2[0-3]):[0-5][0-9]$/;
const OBSERVACIONES_MAX = 200;

// Misma regla de orden que el resto del módulo de clases
const COLLATION_ES = { locale: 'es', strength: 2 };

// Datos de las referencias que se devuelven junto al horario
const POPULATE = [
    { path: 'tipoClaseId', select: 'nombre activo' },
    { path: 'entrenadorId', select: 'nombre apellidos' }
];

function crearError(message, statusCode) {
    const error = new Error(message);
    error.statusCode = statusCode;
    return error;
}

function validarId(id, mensaje) {
    if (!mongoose.isObjectIdOrHexString(id)) {
        throw crearError(mensaje, 400);
    }
}

// Día de la semana: 1 = lunes ... 7 = domingo
function validarDia(valor) {
    const dia =
        typeof valor === 'string' && valor.trim() !== '' ? Number(valor) : valor;

    if (!Number.isInteger(dia) || dia < 1 || dia > 7) {
        throw crearError(
            'El día de la semana debe ser un número de 1 (lunes) a 7 (domingo)',
            400
        );
    }

    return dia;
}

// Hora en formato HH:mm (24 horas)
function validarHora(valor, etiqueta) {
    if (typeof valor !== 'string' || !HORA_REGEX.test(valor.trim())) {
        throw crearError(
            `La hora de ${etiqueta} es obligatoria y debe tener el formato HH:mm`,
            400
        );
    }

    return valor.trim();
}

function validarRangoHoras(horaInicio, horaFin) {
    // Con el formato HH:mm la comparación de texto equivale a la de horas
    if (horaFin <= horaInicio) {
        throw crearError(
            'La hora de finalización debe ser posterior a la hora de inicio',
            400
        );
    }
}

function nombreDia(diaSemana) {
    return ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'][diaSemana - 1];
}

// Dos intervalos se superponen si cada uno empieza antes de que termine el otro.
// Los horarios consecutivos no se superponen.
async function validarSuperposicion({
    entrenadorId,
    diaSemana,
    horaInicio,
    horaFin,
    excluirId
}) {
    const filtro = {
        entrenadorId,
        diaSemana,
        activo: true,
        horaInicio: { $lt: horaFin },
        horaFin: { $gt: horaInicio }
    };

    if (excluirId) {
        filtro._id = { $ne: excluirId };
    }

    const conflicto = await ClassSchedule.findOne(filtro)
        .select('horaInicio horaFin tipoClaseId')
        .populate({ path: 'tipoClaseId', select: 'nombre' })
        .lean();

    if (conflicto) {
        throw crearError(
            `El entrenador ya tiene el horario ${conflicto.horaInicio}-${conflicto.horaFin} ` +
            `el ${nombreDia(diaSemana)} y se superpone con ${horaInicio}-${horaFin}.`,
            409
        );
    }
}

// Observaciones: opcionales. Devuelve el texto o undefined si viene vacía.
function validarObservaciones(valor) {
    if (valor === undefined || valor === null) {
        return undefined;
    }

    if (typeof valor !== 'string') {
        throw crearError('Las observaciones deben ser un texto', 400);
    }

    const observaciones = valor.trim();

    if (observaciones.length > OBSERVACIONES_MAX) {
        throw crearError(
            `Las observaciones no pueden superar los ${OBSERVACIONES_MAX} caracteres`,
            400
        );
    }

    return observaciones || undefined;
}

// Control de existencia: el tipo de clase debe existir y, al asociarlo
// por primera vez, estar activo.
async function obtenerTipoClase(id, { exigirActivo }) {
    validarId(id, 'El tipo de clase seleccionado no es válido');

    const tipoClase = await ClassType.findById(id).lean();

    if (!tipoClase) {
        throw crearError('El tipo de clase seleccionado no existe', 404);
    }

    if (exigirActivo && tipoClase.activo === false) {
        throw crearError('El tipo de clase seleccionado está desactivado', 400);
    }

    return tipoClase;
}

// Control de existencia: el entrenador debe existir, tener ese rol y
// estar activo.
async function obtenerEntrenador(id) {
    validarId(id, 'El entrenador seleccionado no es válido');

    const entrenador = await User.findOne({ _id: id, rol: 'entrenador' }).lean();

    if (!entrenador) {
        throw crearError('El entrenador seleccionado no existe', 404);
    }

    if (entrenador.activo === false) {
        throw crearError('El entrenador seleccionado está desactivado', 400);
    }

    return entrenador;
}

class ClassScheduleService {

    // Consultar la programación semanal, ordenada por día y hora.
    // dia: filtra un día (1-7). soloActivos: oculta los desactivados.
    static async obtenerHorarios({ dia, soloActivos = false } = {}) {
        const filtro = {};

        if (dia !== undefined && dia !== null && dia !== '') {
            filtro.diaSemana = validarDia(dia);
        }

        if (soloActivos) {
            filtro.activo = true;
        }

        return ClassSchedule.find(filtro)
            .populate(POPULATE)
            .sort({ diaSemana: 1, horaInicio: 1 })
            .lean();
    }

    // Datos para llenar el formulario: tipos de clase activos y, solo para
    // el administrador, la lista de entrenadores activos.
    static async obtenerOpciones(usuario) {
        const esAdministrador = usuario.rol === 'administrador';

        const tiposClase = await ClassType.find({ activo: true })
            .collation(COLLATION_ES)
            .sort({ nombre: 1 })
            .select('nombre')
            .lean();

        const entrenadores = esAdministrador
            ? await User.find({ rol: 'entrenador', activo: true })
                .sort({ nombre: 1, apellidos: 1 })
                .select('nombre apellidos')
                .lean()
            : [];

        return {
            tiposClase,
            entrenadores,
            puedeAsignarEntrenador: esAdministrador
        };
    }

    // Crear un horario semanal recurrente
    static async crearHorario(datos = {}, usuario) {
        const diaSemana = validarDia(datos.diaSemana);
        const horaInicio = validarHora(datos.horaInicio, 'inicio');
        const horaFin = validarHora(datos.horaFin, 'finalización');
        validarRangoHoras(horaInicio, horaFin);
        const observaciones = validarObservaciones(datos.observaciones);

        await obtenerTipoClase(datos.tipoClaseId, { exigirActivo: true });

        // Un entrenador queda asignado a sí mismo; el administrador elige.
        let entrenadorId;

        if (usuario.rol === 'entrenador') {
            entrenadorId = usuario._id;
        } else {
            if (!datos.entrenadorId) {
                throw crearError('Debe seleccionar un entrenador', 400);
            }

            const entrenador = await obtenerEntrenador(datos.entrenadorId);
            entrenadorId = entrenador._id;
        }

        const documento = {
            tipoClaseId: datos.tipoClaseId,
            entrenadorId,
            diaSemana,
            horaInicio,
            horaFin,
            activo: true
        };

        await validarSuperposicion({
            entrenadorId,
            diaSemana,
            horaInicio,
            horaFin
        });

        if (observaciones !== undefined) {
            documento.observaciones = observaciones;
        }

        const horario = await ClassSchedule.create(documento);
        await horario.populate(POPULATE);

        return horario;
    }

    // Modificar un horario existente
    static async actualizarHorario(id, datos = {}, usuario) {
        validarId(id, 'El identificador del horario no es válido');

        const horario = await ClassSchedule.findById(id);

        if (!horario) {
            throw crearError('El horario no existe', 404);
        }

        // Se calculan los valores finales para validar el rango completo
        const diaSemana =
            datos.diaSemana !== undefined
                ? validarDia(datos.diaSemana)
                : horario.diaSemana;
        const horaInicio =
            datos.horaInicio !== undefined
                ? validarHora(datos.horaInicio, 'inicio')
                : horario.horaInicio;
        const horaFin =
            datos.horaFin !== undefined
                ? validarHora(datos.horaFin, 'finalización')
                : horario.horaFin;

        validarRangoHoras(horaInicio, horaFin);

        if (datos.tipoClaseId !== undefined) {
            const cambia = String(datos.tipoClaseId) !== String(horario.tipoClaseId);

            // Si conserva el mismo tipo de clase no se exige que siga activo
            await obtenerTipoClase(datos.tipoClaseId, { exigirActivo: cambia });
            horario.tipoClaseId = datos.tipoClaseId;
        }

        // Solo el administrador puede reasignar el entrenador
        if (datos.entrenadorId !== undefined && usuario.rol === 'administrador') {
            const cambia =
                String(datos.entrenadorId) !== String(horario.entrenadorId);

            if (cambia) {
                const entrenador = await obtenerEntrenador(datos.entrenadorId);
                horario.entrenadorId = entrenador._id;
            }
        }

        if (datos.observaciones !== undefined) {
            // undefined elimina el campo (observaciones vacías)
            horario.observaciones = validarObservaciones(datos.observaciones);
        }

        horario.diaSemana = diaSemana;
        horario.horaInicio = horaInicio;
        horario.horaFin = horaFin;

        if (horario.activo) {
            await validarSuperposicion({
                entrenadorId: horario.entrenadorId,
                diaSemana,
                horaInicio,
                horaFin,
                excluirId: horario._id
            });
        }

        await horario.save();
        await horario.populate(POPULATE);

        return horario;
    }

    static async eliminarHorario(id) {
        validarId(id, 'El identificador del horario no es válido');
        await ClassSchedule.deleteOne({ _id: id });
    }

    // Activar o desactivar un horario
    static async cambiarEstadoHorario(id, activo) {
        validarId(id, 'El identificador del horario no es válido');

        if (typeof activo !== 'boolean') {
            throw crearError('El estado debe ser true o false', 400);
        }

        const horario = await ClassSchedule.findById(id);

        if (!horario) {
            throw crearError('El horario no existe', 404);
        }

        // No se puede publicar un horario cuyo tipo de clase está desactivado
        if (activo) {
            const tipoClase = await obtenerTipoClase(horario.tipoClaseId, {
                exigirActivo: false
            });

            if (tipoClase.activo === false) {
                throw crearError(
                    'No se puede activar el horario: su tipo de clase está desactivado',
                    400
                );
            }

            await validarSuperposicion({
                entrenadorId: horario.entrenadorId,
                diaSemana: horario.diaSemana,
                horaInicio: horario.horaInicio,
                horaFin: horario.horaFin,
                excluirId: horario._id
            });
        }

        horario.activo = activo;
        await horario.save();
        await horario.populate(POPULATE);

        return horario;
    }

    // HU-14: reasignación exclusiva del administrador.
    static async asignarEntrenador(id, entrenadorId) {
        validarId(id, 'El identificador del horario no es válido');

        if (!entrenadorId) {
            throw crearError('Debe seleccionar un entrenador', 400);
        }

        const entrenador = await obtenerEntrenador(entrenadorId);
        const horario = await ClassSchedule.findById(id);

        if (!horario) {
            throw crearError('El horario no existe', 404);
        }

        if (horario.activo) {
            await validarSuperposicion({
                entrenadorId: entrenador._id,
                diaSemana: horario.diaSemana,
                horaInicio: horario.horaInicio,
                horaFin: horario.horaFin,
                excluirId: horario._id
            });
        }

        horario.entrenadorId = entrenador._id;
        await horario.save();
        await horario.populate(POPULATE);

        return horario;
    }
}

module.exports = ClassScheduleService;
