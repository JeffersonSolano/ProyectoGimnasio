
const mongoose = require('mongoose');
const DatabaseConfig = require('../src/config/database');
const Plan = require('../src/models/plan/plan.model');

async function probarIntegracion() {
  let planPrueba = null;

  try {
    await DatabaseConfig.connect();

    // Evitar ejecutar la prueba en otra base
    if (mongoose.connection.name !== 'gimnasio_modulo4') {
      throw new Error('Esta prueba solo puede ejecutarse en gimnasio_modulo4.');
    }

    // Crear un documento de prueba
    planPrueba = new Plan({
      nombre: 'PRUEBA_INTEGRACION_TEMPORAL',
      duracionMeses: 1,
      precio: '15000.00',
      activo: false
    });

    await planPrueba.save();

    console.log('CORRECTO: Atlas aceptó el documento.');

    // Verificar que realmente exista
    const encontrado = await Plan.findById(planPrueba._id);

    if (!encontrado) {
      throw new Error('No se encontró el documento insertado.');
    }

    console.log('CORRECTO: documento encontrado.');
    console.log('Precio:', encontrado.precio.toString());

  } catch (error) {
    console.error('ERROR:', error.message);
    process.exitCode = 1;

  } finally {
    // Eliminar solamente el documento de esta prueba
    if (planPrueba && mongoose.connection.readyState === 1) {
      try {
        await Plan.deleteOne({ _id: planPrueba._id });
        console.log('Limpieza de prueba ejecutada.');
      } catch (error) {
        console.error('ERROR al limpiar:', error.message);
        process.exitCode = 1;
      }
    }

    await mongoose.disconnect();
  }
}

probarIntegracion();
