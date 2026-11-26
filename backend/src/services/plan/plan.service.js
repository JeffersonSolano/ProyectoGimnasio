const mongoose = require('mongoose');

const Plan = require('../../models/plan/plan.model');

function crearError(mensaje, statusCode) {
  const error = new Error(mensaje);
  error.statusCode = statusCode;
  return error;
}

function texto(decimal) {
  return decimal == null ? null : decimal.toString();
}

// Respuesta plana para la API: Decimal128 viaja como string
function aplanarPlan(plan) {
  const objeto = plan.toObject ? plan.toObject() : plan;
  return {
    id: objeto._id ? objeto._id.toString() : objeto.id,
    _id: objeto._id,
    nombre: objeto.nombre,
    descripcion: objeto.descripcion ?? '',
    duracionMeses: objeto.duracionMeses,
    precio: texto(objeto.precio),
    activo: objeto.activo
  };
}

function validarPrecio(precio) {
  if (precio === undefined || precio === null || precio === '') return null;

  const valor = Number(precio);
  if (!Number.isFinite(valor) || valor < 0.01) {
    throw crearError('El precio debe ser un número mayor o igual a 0.01.', 400);
  }

  // Se guarda como Decimal128 para no perder precisión monetaria
  return mongoose.Types.Decimal128.fromString(valor.toFixed(2));
}

function validarDuracion(duracion) {
  const valor = Number(duracion);
  if (!Number.isInteger(valor) || valor < 1) {
    throw crearError(
      'La duración debe ser un número entero de meses (1, 3, 6, 12...).',
      400
    );
  }
  return valor;
}

class PlanService {}

// GET /api/planes — lista todos los planes (admin ve también los inactivos)
PlanService.listPlans = async function (incluirInactivos = true) {
  const filtro = incluirInactivos ? {} : { activo: true };
  const planes = await Plan.find(filtro)
    .sort({ duracionMeses: 1, precio: 1 })
    .lean();

  return planes.map(aplanarPlan);
};

// POST /api/planes — crear plan (solo administrador)
PlanService.createPlan = async function (datos) {
  const nombre = String(datos?.nombre ?? '').trim();
  if (!nombre) {
    throw crearError('El nombre del plan es obligatorio.', 400);
  }

  const duracionMeses = validarDuracion(datos?.duracionMeses);
  const precio = validarPrecio(datos?.precio);
  if (precio === null) {
    throw crearError('El precio del plan es obligatorio.', 400);
  }

  const descripcion = String(datos?.descripcion ?? '').trim();

  try {
    const plan = await Plan.create({
      nombre,
      descripcion,
      duracionMeses,
      precio,
      activo: datos?.activo !== false
    });

    return aplanarPlan(plan);
  } catch (error) {
    if (error?.code === 11000) {
      throw crearError('Ya existe un plan con ese nombre.', 409);
    }
    throw error;
  }
};

// PUT /api/planes/:id — actualizar plan (solo administrador).
// Cambiar precio o estado no afecta las membresías ya registradas:
// cada suscripción guarda el montoPagado vigente al momento del pago.
PlanService.updatePlan = async function (id, datos) {
  if (!mongoose.isObjectIdOrHexString(id)) {
    throw crearError('El identificador del plan no es válido.', 400);
  }

  const plan = await Plan.findById(id);
  if (!plan) {
    throw crearError('Plan no encontrado.', 404);
  }

  if (datos?.nombre !== undefined) {
    const nombre = String(datos.nombre).trim();
    if (!nombre) {
      throw crearError('El nombre del plan no puede estar vacío.', 400);
    }
    plan.nombre = nombre;
  }

  if (datos?.descripcion !== undefined) {
    plan.descripcion = String(datos.descripcion).trim();
  }

  if (datos?.duracionMeses !== undefined) {
    plan.duracionMeses = validarDuracion(datos.duracionMeses);
  }

  if (datos?.precio !== undefined) {
    const precio = validarPrecio(datos.precio);
    if (precio === null) {
      throw crearError('El precio debe ser mayor o igual a 0.01.', 400);
    }
    plan.precio = precio;
  }

  if (datos?.activo !== undefined) {
    plan.activo = datos.activo === true || datos.activo === 'true';
  }

  try {
    await plan.save();
  } catch (error) {
    if (error?.code === 11000) {
      throw crearError('Ya existe un plan con ese nombre.', 409);
    }
    throw error;
  }

  return aplanarPlan(plan);
};

module.exports = PlanService;
