const assert = require("node:assert/strict");
const mongoose = require("mongoose");

const DatabaseConfig = require("../src/config/database");
const app = require("../src/app");
const jwt = require("jsonwebtoken");
const EnvironmentConfig = require("../src/config/environment");

// Token JWT igual al que entrega POST /api/auth/login (módulo 1)
function tokenDe(usuario) {
  return jwt.sign(
    {
      sub: usuario._id.toString(),
      correo: usuario.correo,
      rol: usuario.rol
    },
    EnvironmentConfig.jwtSecret,
    { expiresIn: "1h" }
  );
}

const User = require("../src/models/user/user.model");
const Client = require("../src/models/client/client.model");
const Plan = require("../src/models/plan/plan.model");
const Subscription = require("../src/models/membership/membership.model");
const PaymentRequest = require(
  "../src/models/renewal_request/renewal_request.model"
);

const { Decimal128 } = mongoose.Types;

const marca = Date.now();
let contador = 0;
const creados = { usuarios: [], clientes: [], planes: [] };

let servidor;
let baseUrl;
let fallos = 0;

const [anioHoy, mesHoy, diaHoy] = new Intl.DateTimeFormat("en-CA", {
  timeZone: "America/Costa_Rica"
}).format(new Date()).split("-").map(Number);

const diaRelativo = (dias) =>
  new Date(Date.UTC(anioHoy, mesHoy - 1, diaHoy + dias));

async function crearUsuario(rol) {
  const usuario = await User.create({
    nombre: `Prueba ${rol}`,
    apellidos: "HU18",
    correo: `hu18.${rol}.${marca}.${++contador}@prueba.local`,
    rol,
    activo: true,
    passwordHash: "no-debe-exponerse"
  });

  creados.usuarios.push(usuario._id);
  return usuario;
}

async function crearCliente(usuario) {
  const cliente = await Client.create({
    usuarioId: usuario._id,
    codigoCliente: String(90000000 + Math.floor(Math.random() * 9999999)),
    fechaNacimiento: new Date("1995-05-10"),
    estado: "activo",
    telefono: "8888-0000",
    lesionesAfecciones: "Dato de salud privado"
  });

  creados.clientes.push(cliente._id);
  return cliente;
}

async function crearSuscripcion(cliente, plan, inicio, vencimiento, extra = {}) {
  return Subscription.create({
    clienteId: cliente._id,
    planId: plan._id,
    fechaInicio: diaRelativo(inicio),
    fechaVencimiento: diaRelativo(vencimiento),
    fechaPago: diaRelativo(inicio),
    montoPagado: Decimal128.fromString("20000.00"),
    metodoPago: "sinpe",
    estadoPago: "confirmado",
    ...extra
  });
}

async function crearSolicitud(cliente, plan, estado, extra = {}) {
  return PaymentRequest.create({
    clienteId: cliente._id,
    planId: plan._id,
    monto: Decimal128.fromString("20000.00"),
    metodoPago: "transferencia",
    comprobanteUrl: `privado://comprobantes/hu18-${marca}-${++contador}.jpg`,
    estado,
    ...extra
  });
}

async function peticion(ruta, usuario) {
  const headers = {};
  if (usuario) headers.Authorization = `Bearer ${tokenDe(usuario)}`;

  const respuesta = await fetch(`${baseUrl}${ruta}`, { headers });

  return { status: respuesta.status, body: await respuesta.json() };
}

async function prueba(nombre, fn) {
  try {
    await fn();
    console.log(`CORRECTO: ${nombre}`);
  } catch (error) {
    fallos++;
    console.error(`ERROR: ${nombre}\n   ${error.message}`);
  }
}

const SUFIJOS = ["", "/suscripciones", "/pagos", "/solicitudes"];

async function ejecutar() {
  await DatabaseConfig.connect();

  servidor = app.listen(0);
  await new Promise((resolver) => servidor.once("listening", resolver));
  baseUrl = `http://127.0.0.1:${servidor.address().port}/api`;

  const administrador = await crearUsuario("administrador");
  const recepcionista = await crearUsuario("recepcionista");
  const entrenador = await crearUsuario("entrenador");

  const usuarioVigente = await crearUsuario("cliente");
  const usuarioVencida = await crearUsuario("cliente");
  const usuarioUltimoDia = await crearUsuario("cliente");
  const usuarioSinMembresia = await crearUsuario("cliente");

  const clienteVigente = await crearCliente(usuarioVigente);
  const clienteVencida = await crearCliente(usuarioVencida);
  const clienteUltimoDia = await crearCliente(usuarioUltimoDia);
  const clienteSinMembresia = await crearCliente(usuarioSinMembresia);

  const plan = await Plan.create({
    nombre: `Plan prueba HU18 ${marca}`,
    duracionMeses: 1,
    precio: Decimal128.fromString("20000.00"),
    activo: true
  });
  creados.planes.push(plan._id);

  const aprobada = await crearSolicitud(clienteVigente, plan, "aprobada", {
    fechaSolicitud: diaRelativo(-12),
    fechaRevision: diaRelativo(-11),
    revisadoPor: recepcionista._id
  });
  const rechazada = await crearSolicitud(clienteVigente, plan, "rechazada", {
    fechaSolicitud: diaRelativo(-14),
    fechaRevision: diaRelativo(-13),
    motivoRechazo: "El comprobante no es legible"
  });
  const pendiente = await crearSolicitud(clienteVigente, plan, "pendiente", {
    fechaSolicitud: diaRelativo(-1)
  });

  await crearSuscripcion(clienteVigente, plan, -100, -70);
  const actual = await crearSuscripcion(clienteVigente, plan, -10, 20, {
    solicitudPagoId: aprobada._id
  });

  await crearSuscripcion(clienteVencida, plan, -35, -5);
  await crearSuscripcion(clienteUltimoDia, plan, -30, 0);

  const ruta = (cliente, sufijo = "") => `/portal/clientes/${cliente._id}${sufijo}`;

  await prueba("membresía vigente con fecha de vencimiento", async () => {
    const r = await peticion(
      ruta(clienteVigente, "/suscripciones"), usuarioVigente
    );
    assert.equal(r.status, 200, r.body.message);
    const m = r.body.data.membresia;
    assert.equal(m.estado, "vigente");
    assert.equal(m.vigente, true);
    assert.equal(m.diasRestantes, 20);
    assert.equal(
      new Date(m.fechaVencimiento).toISOString(),
      diaRelativo(20).toISOString()
    );
    assert.equal(m.plan.nombre, plan.nombre);
    assert.equal(r.body.data.suscripciones.length, 2);
    assert.equal(r.body.data.suscripciones[0]._id, actual._id.toString());
    assert.equal(r.body.data.suscripciones[0].montoPagado, "20000.00");
  });

  await prueba("membresía vencida", async () => {
    const r = await peticion(
      ruta(clienteVencida, "/suscripciones"), usuarioVencida
    );
    assert.equal(r.status, 200, r.body.message);
    assert.equal(r.body.data.membresia.estado, "vencida");
    assert.equal(r.body.data.membresia.diasVencida, 5);
  });

  await prueba("membresía en su último día: vigente con 0 días", async () => {
    const r = await peticion(
      ruta(clienteUltimoDia, "/suscripciones"), usuarioUltimoDia
    );
    assert.equal(r.status, 200, r.body.message);
    assert.equal(r.body.data.membresia.estado, "vigente");
    assert.equal(r.body.data.membresia.diasRestantes, 0);
  });

  await prueba("cliente sin membresía", async () => {
    const r = await peticion(
      ruta(clienteSinMembresia, "/suscripciones"), usuarioSinMembresia
    );
    assert.equal(r.status, 200, r.body.message);
    assert.equal(r.body.data.membresia.estado, "sin_membresia");
    assert.equal(r.body.data.suscripciones.length, 0);
  });

  await prueba("membresía vencida no desactiva la cuenta", async () => {
    const perfil = await peticion(ruta(clienteVencida), usuarioVencida);
    assert.equal(perfil.status, 200, perfil.body.message);
    assert.equal(perfil.body.data.estado, "activo");

    const pagos = await peticion(ruta(clienteVencida, "/pagos"), usuarioVencida);
    assert.equal(pagos.status, 200);

    // El progreso físico sigue en /clientes/:id/progreso
    const progreso = await peticion(
      `/clientes/${clienteVencida._id}/progreso`, usuarioVencida
    );
    assert.equal(progreso.status, 200, progreso.body.message);

    const usuario = await User.findById(usuarioVencida._id).lean();
    assert.equal(usuario.activo, true);
  });

  await prueba("perfil propio sin datos sensibles de la cuenta", async () => {
    const r = await peticion(ruta(clienteVigente), usuarioVigente);
    assert.equal(r.status, 200, r.body.message);
    assert.equal(r.body.data.nombre, "Prueba cliente");
    assert.equal(r.body.data.codigoCliente, clienteVigente.codigoCliente);
    assert.equal(r.body.data.telefono, "8888-0000");
    assert.equal(JSON.stringify(r.body).includes("no-debe-exponerse"), false);
    assert.equal(r.body.data.passwordHash, undefined);
  });

  await prueba("solicitudes con sus estados y sin el comprobante", async () => {
    const r = await peticion(
      ruta(clienteVigente, "/solicitudes"), usuarioVigente
    );
    assert.equal(r.status, 200, r.body.message);

    const lista = r.body.data.solicitudes;
    assert.deepEqual(
      lista.map((s) => s.estado), ["pendiente", "aprobada", "rechazada"]
    );
    assert.equal(lista[2].motivoRechazo, "El comprobante no es legible");
    assert.equal(lista[0].tieneComprobante, true);
    assert.equal(JSON.stringify(r.body).includes("privado://"), false);
    assert.equal(lista[1].revisadoPor, undefined);
  });

  // Estas solicitudes no tienen archivo en Cloudinary: el dueño y el
  // personal pasan la autorización, pero el valor guardado nunca se entrega.
  // (El enlace temporal se prueba en test-payment-requests-integration.js)
  await prueba("comprobante sin archivo: el dueño recibe 404 sin el valor guardado", async () => {
    const r = await peticion(
      `/solicitudes/${pendiente._id}/comprobante`, usuarioVigente
    );
    assert.equal(r.status, 404, r.body.message);
    assert.match(r.body.message, /no está disponible/);
    assert.equal(JSON.stringify(r.body).includes("privado://"), false);
  });

  await prueba("comprobante sin archivo: el personal autorizado también (404)", async () => {
    for (const u of [administrador, recepcionista]) {
      const r = await peticion(`/solicitudes/${rechazada._id}/comprobante`, u);
      assert.equal(r.status, 404, r.body.message);
    }
  });

  await prueba("comprobante: otros usuarios no pueden verlo", async () => {
    const otro = await peticion(
      `/solicitudes/${pendiente._id}/comprobante`, usuarioVencida
    );
    assert.equal(otro.status, 403);
    assert.equal(JSON.stringify(otro.body).includes("privado://"), false);

    const ent = await peticion(
      `/solicitudes/${pendiente._id}/comprobante`, entrenador
    );
    assert.equal(ent.status, 403);

    const anon = await peticion(
      `/solicitudes/${pendiente._id}/comprobante`, null
    );
    assert.equal(anon.status, 401);
  });

  await prueba("comprobante: identificador inválido o inexistente", async () => {
    assert.equal(
      (await peticion("/solicitudes/abc/comprobante", usuarioVigente)).status,
      400
    );
    const inexistente = new mongoose.Types.ObjectId();
    assert.equal(
      (await peticion(`/solicitudes/${inexistente}/comprobante`, administrador))
        .status,
      404
    );
  });

  await prueba("pagos confirmados con comprobante interno", async () => {
    const r = await peticion(ruta(clienteVigente, "/pagos"), usuarioVigente);
    assert.equal(r.status, 200, r.body.message);

    const pagos = r.body.data.pagos;
    assert.equal(pagos.length, 2);
    assert.match(pagos[0].numeroComprobante, /^CI-\d{8}-[0-9A-F]{6}$/);
    assert.equal(pagos[0].monto, "20000.00");
    assert.equal(pagos[0].estadoPago, "confirmado");
    assert.equal(pagos[0].plan.nombre, plan.nombre);
    assert.equal(pagos[0].solicitudPagoId, aprobada._id.toString());
    assert.equal(r.body.data.cliente.nombre, "Prueba cliente");
    assert.equal(r.body.data.cliente.lesionesAfecciones, undefined);
  });

  await prueba("un cliente no puede ver datos de otro cliente (403)", async () => {
    for (const sufijo of SUFIJOS) {
      const r = await peticion(ruta(clienteVigente, sufijo), usuarioVencida);
      assert.equal(r.status, 403, `ruta ${sufijo || "/"}`);
      assert.equal(r.body.data, undefined);
    }
  });

  await prueba("sin sesión: 401", async () => {
    for (const sufijo of SUFIJOS) {
      const r = await peticion(ruta(clienteVigente, sufijo), null);
      assert.equal(r.status, 401, `ruta ${sufijo || "/"}`);
    }
  });

  await prueba("entrenador no consulta membresías ni pagos (403)", async () => {
    for (const sufijo of SUFIJOS) {
      const r = await peticion(ruta(clienteVigente, sufijo), entrenador);
      assert.equal(r.status, 403, `ruta ${sufijo || "/"}`);
    }
  });

  await prueba("administrador y recepcionista sí pueden consultar", async () => {
    for (const u of [administrador, recepcionista]) {
      for (const sufijo of SUFIJOS) {
        const r = await peticion(ruta(clienteVigente, sufijo), u);
        assert.equal(r.status, 200, r.body.message);
      }
    }
  });

  await prueba("cliente inexistente (404) e identificador inválido (400)", async () => {
    const inexistente = new mongoose.Types.ObjectId();
    assert.equal(
      (await peticion(`/portal/clientes/${inexistente}/pagos`, administrador)).status,
      404
    );
    assert.equal(
      (await peticion("/portal/clientes/no-valido/pagos", administrador)).status,
      400
    );
  });

  await prueba("usuario inactivo no puede consultar (401)", async () => {
    await User.updateOne({ _id: usuarioSinMembresia._id }, { activo: false });
    const r = await peticion(ruta(clienteSinMembresia), usuarioSinMembresia);
    assert.equal(r.status, 401);
  });

  // ------------------- Integración con el login -------------------

  await prueba("mi-cliente: el cliente obtiene su clienteId", async () => {
    const r = await peticion("/portal/mi-cliente", usuarioVigente);
    assert.equal(r.status, 200, r.body.message);
    assert.equal(r.body.data._id, clienteVigente._id.toString());
    assert.equal(r.body.data.nombre, "Prueba cliente");
    assert.equal(r.body.data.lesionesAfecciones, undefined);
  });

  await prueba("mi-cliente: solo para clientes (403)", async () => {
    const r = await peticion("/portal/mi-cliente", recepcionista);
    assert.equal(r.status, 403);
  });

  await prueba("mi-cliente: cuenta sin perfil de cliente (404)", async () => {
    const sinPerfil = await crearUsuario("cliente");
    const r = await peticion("/portal/mi-cliente", sinPerfil);
    assert.equal(r.status, 404);
  });

  await prueba("token inválido o ausente (401)", async () => {
    const r = await fetch(`${baseUrl}/portal/mi-cliente`, {
      headers: { Authorization: "Bearer token.inventado.xyz" }
    });
    assert.equal(r.status, 401);

    const r2 = await fetch(`${baseUrl}/portal/clientes/${clienteVigente._id}`, {
      headers: { "X-Usuario-Id": usuarioVigente._id.toString() }
    });
    assert.equal(r2.status, 401, "el encabezado temporal ya no se acepta");
  });

  // /api/clientes/:id ahora es del módulo de clientes (HU-05):
  // el portal usa /api/portal/clientes/:id y el cliente no entra por ahí
  await prueba("la ruta /clientes/:id es del módulo de clientes", async () => {
    const r = await peticion(`/clientes/${clienteVigente._id}`, usuarioVigente);
    assert.equal(r.status, 403);
    assert.equal(r.body.data, undefined);

    const portal = await peticion(
      `/portal/clientes/${clienteVigente._id}`, usuarioVigente
    );
    assert.equal(portal.status, 200);
  });
}

async function limpiar() {
  await Subscription.deleteMany({ clienteId: { $in: creados.clientes } });
  await PaymentRequest.deleteMany({ clienteId: { $in: creados.clientes } });
  await Client.deleteMany({ _id: { $in: creados.clientes } });
  await User.deleteMany({ _id: { $in: creados.usuarios } });
  await Plan.deleteMany({ _id: { $in: creados.planes } });
}

ejecutar()
  .catch((error) => {
    fallos++;
    console.error("Error durante la prueba:", error.message);
  })
  .finally(async () => {
    try {
      if (mongoose.connection.readyState === 1) {
        await limpiar();
        console.log("\nDatos temporales eliminados.");
      }
    } finally {
      servidor?.close();
      await mongoose.disconnect();
      console.log(`Pruebas con errores: ${fallos}`);
      if (fallos > 0) process.exitCode = 1;
    }
  });
