const mongoose = require("mongoose");

const DatabaseConfig = require("../src/config/database");
const User = require("../src/models/user/user.model");
const ClassType = require("../src/models/class_type/class_type.model");
const ClassSchedule = require(
  "../src/models/class_schedule/class_schedule.model"
);

const MARCA = "(demo)";
const COLLATION_ES = { locale: "es", strength: 2 };

const TIPOS = [
  ["Funcional", "Circuitos de fuerza y resistencia"],
  ["Yoga", "Flexibilidad, respiración y equilibrio"],
  ["Spinning", "Ciclismo bajo techo"]
];

// [tipo, día (1 = lunes), inicio, fin, observación, activo]
const HORARIOS = [
  ["Funcional", 1, "06:00", "07:00", "Nivel inicial"],
  ["Yoga", 1, "18:00", "19:00", "Traer mat"],
  ["Spinning", 2, "07:00", "08:00", ""],
  ["Funcional", 3, "06:00", "07:00", "Nivel inicial"],
  ["Spinning", 3, "19:00", "20:00", ""],
  ["Yoga", 4, "18:00", "19:00", "Traer mat"],
  ["Funcional", 5, "17:00", "18:00", "Nivel avanzado"],
  ["Yoga", 6, "09:00", "10:30", "Clase extendida"],
  // Desactivado: el cliente no debe verlo
  ["Spinning", 7, "09:00", "10:00", "Suspendida", false]
];

async function obtenerTipo(nombre, descripcion) {
  const existente = await ClassType.findOne({ nombre })
    .collation(COLLATION_ES);
  if (existente) return existente;
  return ClassType.create({ nombre, descripcion, activo: true });
}

async function sembrar() {
  try {
    await DatabaseConfig.connect();

    if (mongoose.connection.name === "gimnasio_integracion") {
      throw new Error(
        "No se deben crear datos simulados en gimnasio_integracion"
      );
    }

    const entrenador = await User.findOne({
      correo: "entrenador.demo@gimnasio.local"
    });
    if (!entrenador) {
      throw new Error(
        "Falta el entrenador demo: ejecuta primero " +
        "node tests/seed-physical-progress-demo.js"
      );
    }

    const tipos = {};
    for (const [nombre, descripcion] of TIPOS) {
      tipos[nombre] = await obtenerTipo(nombre, descripcion);
    }

    await ClassSchedule.deleteMany({
      observaciones: { $regex: `\\(demo\\)$` }
    });

    await ClassSchedule.insertMany(
      HORARIOS.map(([tipo, diaSemana, horaInicio, horaFin, nota, activo = true]) => ({
        tipoClaseId: tipos[tipo]._id,
        entrenadorId: entrenador._id,
        diaSemana,
        horaInicio,
        horaFin,
        activo,
        observaciones: `${nota} ${MARCA}`.trim()
      }))
    );

    console.log("\nHorarios de demostración listos:");
    console.log(`  ${HORARIOS.length - 1} activos y 1 desactivado (domingo)`);
    console.log(`  Tipos de clase: ${TIPOS.map(([n]) => n).join(", ")}`);
    console.log("\nInicia sesión como cliente y abre \"Mis horarios\":");
    console.log("  cliente.demo@gimnasio.local / Demo1234");

  } catch (error) {
    console.error("Error al crear los horarios demo:", error.message);
    process.exitCode = 1;

  } finally {
    await mongoose.disconnect();
  }
}

sembrar();
