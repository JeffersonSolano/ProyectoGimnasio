// Prepara gimnasio_modulo3 para la presentación (módulo 3).
// Solo toca las cuentas demo (@gimnasio.local). Correrlo el mismo día
// de la presentación: las fechas se calculan desde hoy.
//   node tests/seed-presentacion-demo.js
const path = require("node:path");
const { execFileSync } = require("node:child_process");
const mongoose = require("mongoose");
const cloudinary = require("cloudinary").v2;

const DatabaseConfig = require("../src/config/database");
const User = require("../src/models/user/user.model");
const Client = require("../src/models/client/client.model");
const Plan = require("../src/models/plan/plan.model");
const ClassType = require("../src/models/class_type/class_type.model");
const ProgressReview = require(
  "../src/models/physical_review/physical_review.model"
);
const PaymentRequest = require(
  "../src/models/renewal_request/renewal_request.model"
);
const ComprobantesDemo = require("./comprobantes-demo");

const { Decimal128 } = mongoose.Types;
const DIA = 24 * 60 * 60 * 1000;

// Mediodía en Costa Rica de hace N días
function haceDias(dias) {
  const hoy = new Intl.DateTimeFormat("en-CA", {
    timeZone: "America/Costa_Rica"
  }).format(new Date());
  return new Date(new Date(`${hoy}T12:00:00-06:00`).getTime() - dias * DIA);
}

// Evolución de Cliente Demo: una revisión al mes
const SERIE_DEMO = [
  [150, 82.0, 26.0, 92.0, 104.0, 31.0, "Evaluación inicial. Objetivo: reducir grasa corporal."],
  [120, 80.6, 25.0, 90.0, 103.0, 31.2, "Buena adherencia al plan de cardio."],
  [90, 79.4, 24.1, 88.5, 102.0, 31.5, "Se agrega trabajo de fuerza 3 veces por semana."],
  [60, 78.1, 23.0, 87.0, 101.0, 31.8, null],
  [30, 77.0, 22.0, 85.5, 100.5, 32.0, "Mejora en resistencia. Mantener rutina."],
  [3, 76.0, 21.0, 84.0, 100.0, 32.3, "Meta de grasa cercana. Se ajusta la dieta con nutricionista."]
];

async function preparar() {
  // 1) Membresías, solicitudes y comprobantes de los 3 clientes demo
  execFileSync(process.execPath, [path.join(__dirname, "seed-portal-demo.js")], {
    stdio: "inherit"
  });

  await DatabaseConfig.connect();
  if (mongoose.connection.name === "gimnasio_integracion") {
    throw new Error("No se deben crear datos simulados en gimnasio_integracion");
  }

  const entrenador = await User.findOne({ correo: "entrenador.demo@gimnasio.local" });
  const usuarioDemo = await User.findOne({ correo: "cliente.demo@gimnasio.local" });
  const usuarioVencida = await User.findOne({ correo: "cliente.vencida@gimnasio.local" });
  if (!entrenador || !usuarioDemo || !usuarioVencida) {
    throw new Error("Faltan cuentas demo (corre antes seed-physical-progress-demo.js)");
  }
  const clienteDemo = await Client.findOne({ usuarioId: usuarioDemo._id });
  const clienteVencida = await Client.findOne({ usuarioId: usuarioVencida._id });

  // 2) Solicitud pendiente de Cliente Vencida (para aprobarla en vivo)
  if (!ComprobantesDemo.configurado()) {
    throw new Error("Faltan las variables de Cloudinary en backend/.env");
  }
  const trimestral = await Plan.findOne({ nombre: "Plan Trimestral" });
  const archivo = await ComprobantesDemo.subir(clienteVencida._id, "pdf", {
    titulo: "Transferencia bancaria",
    monto: "CRC 55 000,00",
    fecha: new Date().toLocaleDateString("es-CR", { timeZone: "America/Costa_Rica" }),
    metodo: "Transferencia",
    referencia: "TRF-204518"
  });
  await PaymentRequest.create({
    clienteId: clienteVencida._id,
    planId: trimestral._id,
    monto: trimestral.precio,
    metodoPago: "transferencia",
    comprobanteUrl: archivo,
    estado: "pendiente",
    fechaSolicitud: new Date(Date.now() - 2 * 60 * 60 * 1000)
  });

  // 3) Revisiones físicas coherentes
  await ProgressReview.deleteMany({
    clienteId: { $in: [clienteDemo._id, clienteVencida._id] }
  });
  await ProgressReview.insertMany([
    ...SERIE_DEMO.map(([dias, peso, grasa, cintura, cadera, brazo, obs]) => ({
      clienteId: clienteDemo._id,
      entrenadorId: entrenador._id,
      fechaRevision: haceDias(dias),
      peso,
      altura: 168,
      grasaCorporal: grasa,
      medidasCorporales: { cintura, cadera, brazo },
      ...(obs ? { observaciones: obs } : {})
    })),
    {
      clienteId: clienteVencida._id,
      entrenadorId: entrenador._id,
      fechaRevision: haceDias(20),
      peso: 68.5,
      altura: 172,
      grasaCorporal: 15.5,
      medidasCorporales: { pecho: 98, brazo: 34 },
      observaciones: "Evaluación inicial. Objetivo: ganar masa muscular."
    }
  ]);

  // 4) Yoga activo para que se vean sus horarios
  await ClassType.updateOne({ nombre: "Yoga" }, { $set: { activo: true } });

  // 5) Carpetas vacías de los clientes demo (quedan tras ensayar).
  // Cloudinary rechaza borrar una carpeta con archivos.
  const usuarioUltimo = await User.findOne({ correo: "cliente.ultimodia@gimnasio.local" });
  const clienteUltimo = usuarioUltimo &&
    await Client.findOne({ usuarioId: usuarioUltimo._id });
  const base = (process.env.CLOUDINARY_FOLDER || "gimnasio").replace(/\/+$/, "");
  for (const cliente of [clienteDemo, clienteVencida, clienteUltimo]) {
    if (!cliente) continue;
    const carpeta = `${base}/comprobantes/${cliente._id}`;
    const { resources } = await cloudinary.api.resources({
      type: "authenticated",
      prefix: `${carpeta}/`,
      max_results: 1
    });
    if (resources.length === 0) {
      await cloudinary.api.delete_folder(carpeta).catch(() => {});
    }
  }

  console.log("\nPresentación lista:");
  console.log("  + Solicitud pendiente de Cliente Vencida (PDF)");
  console.log("  + 6 revisiones de Cliente Demo y 1 de Cliente Vencida");
  console.log("  + Yoga activo");
}

preparar()
  .catch((error) => {
    console.error("No se pudo preparar la presentación:", error.message);
    process.exitCode = 1;
  })
  .finally(() => mongoose.disconnect());
