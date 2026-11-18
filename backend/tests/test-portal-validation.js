const assert = require("node:assert/strict");
const mongoose = require("mongoose");

const PortalService = require("../src/services/portal/portal.service");

const { calcularEstadoMembresia, numeroComprobante } = PortalService;

let fallos = 0;

function prueba(nombre, fn) {
  try {
    fn();
    console.log(`CORRECTO: ${nombre}`);
  } catch (error) {
    fallos++;
    console.error(`ERROR: ${nombre}\n   ${error.message}`);
  }
}

const dia = (texto) => new Date(`${texto}T00:00:00.000Z`);
const plan = { _id: "p1", nombre: "Mensual", duracionMeses: 1 };

function suscripcion(inicio, vencimiento) {
  return {
    fechaInicio: dia(inicio),
    fechaVencimiento: dia(vencimiento),
    planId: plan
  };
}

const ahora = new Date("2026-11-16T15:00:00.000Z");

prueba("sin suscripciones: sin_membresia", () => {
  const r = calcularEstadoMembresia([], ahora);
  assert.equal(r.estado, "sin_membresia");
  assert.equal(r.vigente, false);
  assert.equal(r.fechaVencimiento, null);
});

prueba("membresía vigente con días restantes", () => {
  const r = calcularEstadoMembresia(
    [suscripcion("2026-11-01", "2026-12-01")], ahora
  );
  assert.equal(r.estado, "vigente");
  assert.equal(r.vigente, true);
  assert.equal(r.diasRestantes, 15);
  assert.equal(r.fechaVencimiento.toISOString(), "2026-12-01T00:00:00.000Z");
  assert.equal(r.plan.nombre, "Mensual");
});

prueba("último día de vigencia: sigue vigente con 0 días", () => {
  const r = calcularEstadoMembresia(
    [suscripcion("2026-10-16", "2026-11-16")], ahora
  );
  assert.equal(r.estado, "vigente");
  assert.equal(r.diasRestantes, 0);
});

prueba("último día a las 9:00 p. m. de Costa Rica (ya es otro día en UTC)", () => {
  const noche = new Date("2026-11-17T03:00:00.000Z");
  const r = calcularEstadoMembresia(
    [suscripcion("2026-10-16", "2026-11-16")], noche
  );
  assert.equal(r.estado, "vigente");
  assert.equal(r.diasRestantes, 0);
});

prueba("un día después del vencimiento: vencida", () => {
  const r = calcularEstadoMembresia(
    [suscripcion("2026-10-15", "2026-11-15")], ahora
  );
  assert.equal(r.estado, "vencida");
  assert.equal(r.vigente, false);
  assert.equal(r.diasVencida, 1);
  assert.equal(r.fechaVencimiento.toISOString(), "2026-11-15T00:00:00.000Z");
});

prueba("vencida: toma el vencimiento más reciente", () => {
  const r = calcularEstadoMembresia([
    suscripcion("2026-01-01", "2026-02-01"),
    suscripcion("2026-09-01", "2026-10-01")
  ], ahora);
  assert.equal(r.estado, "vencida");
  assert.equal(r.fechaVencimiento.toISOString(), "2026-10-01T00:00:00.000Z");
  assert.equal(r.diasVencida, 46);
});

prueba("renovación por adelantado: vence al final de la renovación", () => {
  const r = calcularEstadoMembresia([
    suscripcion("2026-11-01", "2026-12-01"),
    suscripcion("2026-12-02", "2027-03-02")
  ], ahora);
  assert.equal(r.estado, "vigente");
  assert.equal(r.fechaVencimiento.toISOString(), "2027-03-02T00:00:00.000Z");
});

prueba("renovación con interrupción: no se suma", () => {
  const r = calcularEstadoMembresia([
    suscripcion("2026-11-01", "2026-12-01"),
    suscripcion("2027-01-15", "2027-02-15")
  ], ahora);
  assert.equal(r.fechaVencimiento.toISOString(), "2026-12-01T00:00:00.000Z");
});

prueba("solo una suscripción futura: programada", () => {
  const r = calcularEstadoMembresia(
    [suscripcion("2026-11-20", "2026-12-20")], ahora
  );
  assert.equal(r.estado, "programada");
  assert.equal(r.vigente, false);
});

prueba("vencida con una renovación futura: sigue vencida hasta que inicie", () => {
  const r = calcularEstadoMembresia([
    suscripcion("2026-10-01", "2026-11-01"),
    suscripcion("2026-11-20", "2026-12-20")
  ], ahora);
  assert.equal(r.estado, "vencida");
});

prueba("el primer día de la suscripción ya es vigente", () => {
  const r = calcularEstadoMembresia(
    [suscripcion("2026-11-16", "2026-12-16")], ahora
  );
  assert.equal(r.estado, "vigente");
  assert.equal(r.diasRestantes, 30);
});

prueba("número de comprobante interno", () => {
  const id = new mongoose.Types.ObjectId("6af8a895863eec592ef0abcd");
  const n = numeroComprobante({
    _id: id,
    fechaPago: new Date("2026-11-03T16:20:00.000Z")
  });
  assert.equal(n, "CI-20261103-F0ABCD");
});

// --- Solicitudes de pago y comprobantes (Cloudinary) ---

const ComprobanteStorage = require(
  "../src/services/portal/comprobante.storage"
);
const { tipoSolicitud } = PortalService.utilidades;

prueba("tipo de solicitud: inicio o renovación", () => {
  const solicitud = {
    _id: "s1",
    fechaSolicitud: new Date("2026-11-10T16:00:00.000Z")
  };
  assert.equal(tipoSolicitud(solicitud, []), "inicio");
  // La suscripción creada por esta misma solicitud no la vuelve renovación
  assert.equal(tipoSolicitud(solicitud, [
    { solicitudPagoId: "s1", fechaPago: new Date("2026-11-10T16:00:00.000Z") }
  ]), "inicio");
  assert.equal(tipoSolicitud(solicitud, [
    { fechaPago: new Date("2026-10-01T16:00:00.000Z") }
  ]), "renovacion");
  // Pagos posteriores a la solicitud no cuentan
  assert.equal(tipoSolicitud(solicitud, [
    { fechaPago: new Date("2026-11-12T16:00:00.000Z") }
  ]), "inicio");
});

prueba("formato del archivo según su contenido, no su nombre", () => {
  const { detectarFormato } = ComprobanteStorage;
  assert.equal(detectarFormato(Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0])), "jpg");
  assert.equal(
    detectarFormato(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a])), "png"
  );
  assert.equal(detectarFormato(Buffer.from("%PDF-1.4\n")), "pdf");
  assert.equal(detectarFormato(Buffer.from("MZ\x90\x00\x03")), null);
  assert.equal(detectarFormato(Buffer.from("<svg></svg>")), null);
  assert.equal(detectarFormato(Buffer.alloc(0)), null);
  assert.equal(detectarFormato(null), null);
});

prueba("identificador guardado en comprobanteUrl", () => {
  const carpeta = (process.env.CLOUDINARY_FOLDER || "gimnasio")
    .replace(/\/+$/, "");
  const { leerIdentificador } = ComprobanteStorage;
  assert.deepEqual(
    leerIdentificador(`${carpeta}/comprobantes/abc123/archivo-1.png`),
    { publicId: `${carpeta}/comprobantes/abc123/archivo-1`, formato: "png" }
  );
  // Valores antiguos o externos no se tratan como archivos de Cloudinary
  assert.equal(leerIdentificador("privado://comprobantes/demo.jpg"), null);
  assert.equal(leerIdentificador("https://otro.sitio/archivo.png"), null);
  assert.equal(leerIdentificador("otra-carpeta/archivo.png"), null);
  assert.equal(leerIdentificador(`${carpeta}/archivo.exe`), null);
  assert.equal(leerIdentificador(null), null);
});

console.log(`\nPruebas con errores: ${fallos}`);
if (fallos > 0) process.exitCode = 1;
