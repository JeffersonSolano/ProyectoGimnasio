const mongoose = require('mongoose');

const ClassType = require('../../models/class_type/class_type.model');
const ClassSchedule = require('../../models/class_schedule/class_schedule.model');

// Reglas de longitud (coinciden con el formulario de Flutter)
const NOMBRE_MIN = 3;
const NOMBRE_MAX = 100;
const DESCRIPCION_MIN = 10;
const DESCRIPCION_MAX = 300;

// Misma regla de comparación que el índice único de MongoDB Atlas:
// español, sin distinguir mayúsculas ni tildes.
const COLLATION_ES = { locale: 'es', strength: 2 };

function crearError(message, statusCode) {
  const error = new Error(message);
  error.statusCode = statusCode;
  return error;
}

function validarId(id) {
  if (!mongoose.isObjectIdOrHexString(id)) {
    throw crearError('El identificador del tipo de clase no es válido', 400);
  }
}

// Valida y normaliza el nombre. Devuelve el nombre sin espacios sobrantes.
function validarNombre(valor) {
  if (typeof valor !== 'string' || !valor.trim()) {
    throw crearError('El nombre del tipo de clase es obligatorio', 400);
  }

  const nombre = valor.trim();

  if (nombre.length < NOMBRE_MIN) {
    throw crearError(
      `El nombre debe tener al menos ${NOMBRE_MIN} caracteres`,
      400
    );
  }

  if (nombre.length > NOMBRE_MAX) {
    throw crearError(
      `El nombre no puede superar los ${NOMBRE_MAX} caracteres`,
      400
    );
  }

  // Debe contener letras (evita nombres como "123" o "---")
  if (!/\p{L}/u.test(nombre)) {
    throw crearError('El nombre debe incluir letras', 400);
  }

  return nombre;
}

// Valida y normaliza la descripción (obligatoria).
function validarDescripcion(valor) {
  if (typeof valor !== 'string' || !valor.trim()) {
    throw crearError('La descripción del tipo de clase es obligatoria', 400);
  }

  const descripcion = valor.trim();

  if (descripcion.length < DESCRIPCION_MIN) {
    throw crearError(
      `La descripción debe tener al menos ${DESCRIPCION_MIN} caracteres`,
      400
    );
  }

  if (descripcion.length > DESCRIPCION_MAX) {
    throw crearError(
      `La descripción no puede superar los ${DESCRIPCION_MAX} caracteres`,
      400
    );
  }

  return descripcion;
}

// Convierte el error de índice único de MongoDB (código 11000) en un 409.
// Cubre el caso de dos peticiones simultáneas con el mismo nombre.
function traducirErrorDuplicado(error) {
  if (error && error.code === 11000) {
    return crearError('Ya existe un tipo de clase con ese nombre', 409);
  }

  return error;
}

class ClassTypeService {

  // Consultar los tipos de clase.
  // soloActivos = true devuelve únicamente los activos (útil para horarios).
  static async obtenerTiposClase({ soloActivos = false } = {}) {
    const filtro = soloActivos ? { activo: true } : {};

    return ClassType.find(filtro)
      .collation(COLLATION_ES)
      .sort({ nombre: 1 })
      .lean();
  }

  // Registrar un tipo de clase nuevo (siempre nace activo)
  static async crearTipoClase(datos = {}) {
    const nombre = validarNombre(datos.nombre);
    const descripcion = validarDescripcion(datos.descripcion);

    const existente = await ClassType.findOne({ nombre })
      .collation(COLLATION_ES)
      .lean();

    if (existente) {
      throw crearError('Ya existe un tipo de clase con ese nombre', 409);
    }

    try {
      return await ClassType.create({ nombre, descripcion, activo: true });
    } catch (error) {
      throw traducirErrorDuplicado(error);
    }
  }

  // Modificar nombre y/o descripción de un tipo de clase
  static async actualizarTipoClase(id, datos = {}) {
    validarId(id);

    const tipoClase = await ClassType.findById(id);

    if (!tipoClase) {
      throw crearError('El tipo de clase no existe', 404);
    }

    if (datos.nombre !== undefined) {
      const nombre = validarNombre(datos.nombre);

      const existente = await ClassType.findOne({
        nombre,
        _id: { $ne: tipoClase._id }
      })
        .collation(COLLATION_ES)
        .lean();

      if (existente) {
        throw crearError('Ya existe otro tipo de clase con ese nombre', 409);
      }

      tipoClase.nombre = nombre;
    }

    if (datos.descripcion !== undefined) {
      tipoClase.descripcion = validarDescripcion(datos.descripcion);
    }

    try {
      await tipoClase.save();
    } catch (error) {
      throw traducirErrorDuplicado(error);
    }

    return tipoClase;
  }

  // Activar o desactivar un tipo de clase (nunca se elimina)
  static async cambiarEstadoTipoClase(id, activo) {
    validarId(id);

    if (typeof activo !== 'boolean') {
      throw crearError('El estado debe ser true o false', 400);
    }

    const tipoClase = await ClassType.findById(id);

    if (!tipoClase) {
      throw crearError('El tipo de clase no existe', 404);
    }

    tipoClase.activo = activo;
    await tipoClase.save();

    // Al desactivar un tipo de clase, sus horarios dejan de publicar.
    if (activo === false) {
      await ClassSchedule.updateMany(
        { tipoClaseId: tipoClase._id },
        { $set: { activo: false } }
      );
    }

    return tipoClase;
  }

  // Eliminar solo si no existen horarios asociados al tipo de clase.
  static async eliminarTipoClase(id) {
    validarId(id);

    const tipoClase = await ClassType.findById(id);

    if (!tipoClase) {
      throw crearError('El tipo de clase no existe', 404);
    }

    const tieneHorarios = await ClassSchedule.exists({
      tipoClaseId: tipoClase._id
    });

    if (tieneHorarios) {
      throw crearError(
        'No se puede eliminar el tipo de clase. Primero elimina todos sus horarios asociados.',
        409
      );
    }

    await ClassType.deleteOne({ _id: tipoClase._id });
    return tipoClase;
  }
}

module.exports = ClassTypeService;
