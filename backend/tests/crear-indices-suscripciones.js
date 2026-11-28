// Crea en Atlas los índices únicos de suscripciones (HU-08 y HU-11).
// autoIndex está desactivado, así que se crean con este script.
// Se puede ejecutar varias veces: si ya existen, no cambia nada.
//   node tests/crear-indices-suscripciones.js
const mongoose = require("mongoose");

const DatabaseConfig = require("../src/config/database");
const Subscription = require("../src/models/membership/membership.model");

const NOMBRES = ["comprobante_unico", "un_pago_por_solicitud"];

async function ejecutar() {
  await DatabaseConfig.connect();
  const coleccion = Subscription.collection;

  // Antes de crear, se revisa que no haya datos que lo impidan
  for (const campo of ["numeroComprobante", "solicitudPagoId"]) {
    const repetidos = await coleccion.aggregate([
      { $match: { [campo]: { $exists: true, $ne: null } } },
      { $group: { _id: `$${campo}`, total: { $sum: 1 } } },
      { $match: { total: { $gt: 1 } } }
    ]).toArray();
    if (repetidos.length > 0) {
      throw new Error(`Hay valores repetidos en ${campo}: ${repetidos.length}`);
    }
  }

  const existentes = (await coleccion.indexes()).map((i) => i.name);

  for (const [clave, opciones] of Subscription.schema.indexes()) {
    if (!NOMBRES.includes(opciones.name)) continue;

    if (existentes.includes(opciones.name)) {
      console.log(`Ya existe: ${opciones.name}`);
    } else {
      await coleccion.createIndex(clave, opciones);
      console.log(`Creado: ${opciones.name}`);
    }
  }

  console.log(
    "Índices de suscripciones:",
    (await coleccion.indexes()).map((i) => i.name).join(", ")
  );
}

ejecutar()
  .catch((error) => {
    console.error("No se pudieron crear los índices:", error.message);
    process.exitCode = 1;
  })
  .finally(() => mongoose.disconnect());
