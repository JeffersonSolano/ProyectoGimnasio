// Prueba de integración de HU-12 (tipos de clase) contra MongoDB Atlas.
// Uso (desde la carpeta backend):  node tests/test-class-type.js
// Crea un tipo de clase de prueba, lo modifica, lo desactiva y al final
// lo elimina para no dejar datos de prueba en la base.

const mongoose = require('mongoose');

const DatabaseConfig = require('../src/config/database');
const ClassType = require('../src/models/class_type/class_type.model');
const ClassTypeService = require('../src/services/class_type/class_type.service');

function verificar(condicion, mensaje) {
  if (!condicion) {
    throw new Error(`Falló: ${mensaje}`);
  }
  console.log(`OK  ${mensaje}`);
}

async function esperarError(promesa, statusCode, mensaje) {
  try {
    await promesa;
  } catch (error) {
    verificar(error.statusCode === statusCode, mensaje);
    return;
  }
  throw new Error(`Falló: ${mensaje} (no lanzó error)`);
}

async function probarTiposClase() {
  let creadoId = null;

  try {
    await DatabaseConfig.connect();

    const nombre = `Prueba HU12 ${Date.now()}`;

    // 1. Registrar
    const creado = await ClassTypeService.crearTipoClase({
      nombre: `  ${nombre}  `,
      descripcion: 'Clase creada por la prueba automática'
    });
    creadoId = creado._id;
    verificar(creado.nombre === nombre, 'se registra y se recorta el nombre');
    verificar(creado.activo === true, 'el tipo de clase nace activo');

    // 2. Validaciones
    await esperarError(
      ClassTypeService.crearTipoClase({ nombre: '   ' }),
      400,
      'rechaza un nombre vacío (400)'
    );
    await esperarError(
      ClassTypeService.crearTipoClase({
        nombre: nombre.toUpperCase(),
        descripcion: 'Descripción válida de prueba'
      }),
      409,
      'rechaza un nombre repetido sin importar mayúsculas (409)'
    );

    // 3. Consultar
    const lista = await ClassTypeService.obtenerTiposClase();
    verificar(
      lista.some((item) => String(item._id) === String(creadoId)),
      'aparece en la consulta'
    );

    // 4. Modificar
    const actualizado = await ClassTypeService.actualizarTipoClase(creadoId, {
      nombre: `${nombre} editado`,
      descripcion: 'Descripción actualizada de prueba'
    });
    verificar(
      actualizado.nombre === `${nombre} editado`,
      'se modifica el nombre'
    );

    // 5. Desactivar y reactivar
    const desactivado = await ClassTypeService.cambiarEstadoTipoClase(
      creadoId,
      false
    );
    verificar(desactivado.activo === false, 'se desactiva');

    const soloActivos = await ClassTypeService.obtenerTiposClase({
      soloActivos: true
    });
    verificar(
      !soloActivos.some((item) => String(item._id) === String(creadoId)),
      'el desactivado no aparece al filtrar solo activos'
    );

    const reactivado = await ClassTypeService.cambiarEstadoTipoClase(
      creadoId,
      true
    );
    verificar(reactivado.activo === true, 'se reactiva');

    console.log('\nPrueba de tipos de clase completada correctamente.');
  } catch (error) {
    console.error('\nError durante la prueba:', error.message);
    process.exitCode = 1;
  } finally {
    // Limpieza: se elimina solo el documento creado por esta prueba
    if (creadoId) {
      await ClassType.deleteOne({ _id: creadoId });
      console.log('Documento de prueba eliminado.');
    }
    await mongoose.disconnect();
  }
}

probarTiposClase();
