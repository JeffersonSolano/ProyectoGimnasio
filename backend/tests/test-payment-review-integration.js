const assert = require("node:assert/strict");
const mongoose = require("mongoose");
const jwt = require("jsonwebtoken");

// HU-11: revisión de solicitudes (aprobar y rechazar)
const EnvironmentConfig = require("../src/config/environment");
const DatabaseConfig = require("../src/config/database");
const app = require("../src/app");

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

function tokenDe(usuario) {
  return jwt.sign(
    { sub: usuario._id.toString(), correo: usuario.correo, rol: usuario.rol },
    EnvironmentConfig.jwtSecret,
    { expiresIn: "1h" }
  );
}

async function crearUsuario(rol) {
  const usuario = await User.create({
    nombre: `Prueba ${rol}`,
    apellidos: "Revision",
    correo: `rev.${rol}.${marca}.${++contador}@prueba.local`,
    rol,
    activo: true,
    passwordHash: "no-debe-exponerse"
  });
  creados.usuarios.push(usuario._id);
  return usuario;
}

async function crearCliente(estado = "activo") {
  const usuario = await crearUsuario("cliente");
  const cliente = await Client.create({
    usuarioId: usuario._id,
    codigoCliente: String(70000000 + Math.floor(Math.random() * 9999999)),
    fechaNacimiento: new Date("1995-05-10"),
    estado
  });
  creados.clientes.push(cliente._id);
  return { usuario, cliente };
}

async function crearPlan(nombre, duracionMeses, precio) {
  const plan = await Plan.create({
    nombre: `${nombre} ${marca}`,
    duracionMeses,
    precio: Decimal128.fromString(precio),
    activo: true
  });
  creados.planes.push(plan._id);
  return plan;
}

function crearSolicitud(cliente, plan, extra = {}) {
  return PaymentRequest.create({
    clienteId: cliente._id,
    planId: plan._id,
    monto: plan.precio,
    metodoPago: "transferencia",
    comprobanteUrl: `gimnasio/pruebas/comprobantes/${cliente._id}/x.png`,
    estado: "pendiente",
    fechaSolicitud: diaRelativo(-1),
    ...extra
  });
}

async function peticion(metodo, ruta, usuario, cuerpo) {
  const headers = {};
  if (usuario) headers.Authorization = `Bearer ${tokenDe(usuario)}`;
  if (cuerpo !== undefined) headers["Content-Type"] = "application/json";

  const respuesta = await fetch(`${baseUrl}${ruta}`, {
    method: metodo,
    headers,
    body: cuerpo === undefined ? undefined : JSON.stringify(cuerpo)
  });
  return { status: respuesta.status, body: await respuesta.json() };
}

const aprobar = (id, usuario, cuerpo = { pagoVerificado: true }) =>
  peticion("POST", `/solicitudes/${id}/aprobar`, usuario, cuerpo);

const rechazar = (id, usuario, motivo) =>
  peticion("POST", `/solicitudes/${id}/rechazar`, usuario, { motivo });

function sumarMeses(fecha, meses) {
  const r = new Date(fecha.getTime());
  const dia = r.getUTCDate();
  r.setUTCMonth(r.getUTCMonth() + meses);
  if (r.getUTCDate() !== dia) r.setUTCDate(0);
  return r;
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

async function ejecutar() {
  await DatabaseConfig.connect();

  if (mongoose.connection.name === "gimnasio_integracion") {
    throw new Error("Esta prueba no debe ejecutarse en gimnasio_integracion");
  }

  servidor = app.listen(0);
  await new Promise((resolver) => servidor.once("listening", resolver));
  baseUrl = `http://127.0.0.1:${servidor.address().port}/api`;

  const administrador = await crearUsuario("administrador");
  const recepcionista = await crearUsuario("recepcionista");
  const entrenador = await crearUsuario("entrenador");

  const mensual = await crearPlan("Mensual revision", 1, "21000.00");
  const trimestral = await crearPlan("Trimestral revision", 3, "57000.50");

  const suscripcion = (cliente, inicio, fin) => Subscription.create({
    clienteId: cliente._id,
    planId: mensual._id,
    fechaInicio: diaRelativo(inicio),
    fechaVencimiento: diaRelativo(fin),
    fechaPago: diaRelativo(inicio),
    montoPagado: Decimal128.fromString("21000.00"),
    metodoPago: "efectivo",
    estadoPago: "confirmado"
  });

  // Vencida e inactiva: al aprobar empieza hoy y se reactiva
  const vencida = await crearCliente("inactivo");
  await suscripcion(vencida.cliente, -60, -30);
  const solVencida = await crearSolicitud(vencida.cliente, trimestral);

  // Vigente: la nueva empieza donde termina la actual
  const vigente = await crearCliente();
  await suscripcion(vigente.cliente, -10, 20);
  const solVigente = await crearSolicitud(vigente.cliente, mensual, {
    metodoPago: "sinpe"
  });

  const rechazo = await crearCliente();
  await suscripcion(rechazo.cliente, -60, -30);
  const solRechazo = await crearSolicitud(rechazo.cliente, mensual);

  const carrera = await crearCliente();
  const solCarrera = await crearSolicitud(carrera.cliente, mensual);

  await prueba("Sin sesión no se consultan las solicitudes", async () => {
    const r = await peticion("GET", "/solicitudes");
    assert.equal(r.status, 401);
  });

  await prueba("Entrenador y cliente no acceden a la revisión", async () => {
    for (const usuario of [entrenador, vencida.usuario]) {
      assert.equal((await peticion("GET", "/solicitudes", usuario)).status, 403);
      assert.equal((await aprobar(solVencida._id, usuario)).status, 403);
      assert.equal(
        (await rechazar(solVencida._id, usuario, "No aplica")).status,
        403
      );
    }
    const s = await PaymentRequest.findById(solVencida._id).lean();
    assert.equal(s.estado, "pendiente");
  });

  await prueba("El listado muestra las pendientes con sus datos", async () => {
    const r = await peticion("GET", "/solicitudes", recepcionista);
    assert.equal(r.status, 200);
    assert.equal(r.body.data.estado, "pendiente");
    assert.ok(r.body.data.conteo.pendiente >= 4);

    const item = r.body.data.solicitudes.find(
      (s) => s._id === String(solVencida._id)
    );
    assert.ok(item, "la solicitud aparece en el listado");
    assert.equal(item.cliente.nombre, "Prueba cliente");
    assert.equal(item.plan.duracionMeses, 3);
    assert.equal(item.monto, "57000.50");
    assert.equal(item.metodoPago, "transferencia");
    assert.equal(item.tipo, "renovacion");
    assert.equal(item.membresiaActual.estado, "vencida");
    assert.equal(item.tieneComprobante, true);
    assert.equal(item.comprobanteUrl, undefined);
    assert.equal(item.aprobacion, null);
  });

  await prueba("Un estado inválido responde 400", async () => {
    const r = await peticion("GET", "/solicitudes?estado=otra", administrador);
    assert.equal(r.status, 400);
  });

  await prueba("Identificador inválido o inexistente", async () => {
    assert.equal((await aprobar("abc", administrador)).status, 400);
    const otro = new mongoose.Types.ObjectId();
    assert.equal((await aprobar(otro, administrador)).status, 404);
    assert.equal(
      (await rechazar(otro, administrador, "El pago no ingresó")).status,
      404
    );
  });

  await prueba("Sin confirmar el ingreso del pago no se aprueba", async () => {
    for (const cuerpo of [{}, { pagoVerificado: false }, { pagoVerificado: "true" }]) {
      const r = await aprobar(solVencida._id, administrador, cuerpo);
      assert.equal(r.status, 400);
    }
    const s = await PaymentRequest.findById(solVencida._id).lean();
    assert.equal(s.estado, "pendiente");
    assert.equal(
      await Subscription.countDocuments({ solicitudPagoId: solVencida._id }),
      0
    );
  });

  await prueba("Aprobar: renueva, registra el pago y genera el comprobante", async () => {
    const r = await aprobar(solVencida._id, recepcionista);
    assert.equal(r.status, 200, JSON.stringify(r.body));

    const nueva = await Subscription.findOne({
      solicitudPagoId: solVencida._id
    }).lean();
    assert.ok(nueva, "se creó la suscripción");
    assert.equal(nueva.montoPagado.toString(), "57000.50");
    assert.ok(nueva.montoPagado instanceof Decimal128);
    assert.equal(nueva.metodoPago, "transferencia");
    assert.equal(nueva.estadoPago, "confirmado");
    assert.equal(String(nueva.planId), String(trimestral._id));
    assert.equal(nueva.fechaInicio.getTime(), diaRelativo(0).getTime());
    assert.equal(
      nueva.fechaVencimiento.getTime(),
      sumarMeses(diaRelativo(0), 3).getTime()
    );
    assert.match(nueva.numeroComprobante, /^CI-\d{8}-[0-9A-F]{6}$/);
    assert.equal(nueva.comprobanteUrl, solVencida.comprobanteUrl);

    const s = await PaymentRequest.findById(solVencida._id).lean();
    assert.equal(s.estado, "aprobada");
    assert.equal(String(s.revisadoPor), String(recepcionista._id));
    assert.ok(s.fechaRevision);

    const c = await Client.findById(vencida.cliente._id).lean();
    assert.equal(c.estado, "activo");

    assert.equal(r.body.data.suscripcion.numeroComprobante, nueva.numeroComprobante);
    assert.equal(r.body.data.solicitud.estado, "aprobada");
    assert.equal(r.body.data.solicitud.membresiaActual.estado, "vigente");
    assert.equal(
      r.body.data.solicitud.aprobacion.numeroComprobante,
      nueva.numeroComprobante
    );
  });

  await prueba("Una solicitud no puede aprobarse dos veces", async () => {
    const r = await aprobar(solVencida._id, administrador);
    assert.equal(r.status, 409);
    assert.match(r.body.message, /ya fue aprobada/);
    assert.equal(
      await Subscription.countDocuments({ solicitudPagoId: solVencida._id }),
      1
    );
  });

  await prueba("El índice de MongoDB impide un segundo pago por solicitud", async () => {
    const indices = (await Subscription.collection.indexes()).map((i) => i.name);
    assert.ok(indices.includes("un_pago_por_solicitud"), "falta el índice");
    assert.ok(indices.includes("comprobante_unico"), "falta el índice");

    await assert.rejects(
      Subscription.create({
        clienteId: vencida.cliente._id,
        planId: trimestral._id,
        fechaInicio: diaRelativo(100),
        fechaVencimiento: diaRelativo(130),
        fechaPago: diaRelativo(0),
        montoPagado: Decimal128.fromString("57000.50"),
        metodoPago: "transferencia",
        estadoPago: "confirmado",
        solicitudPagoId: solVencida._id
      }),
      (error) => error.code === 11000
    );
    assert.equal(
      await Subscription.countDocuments({ solicitudPagoId: solVencida._id }),
      1
    );
  });

  await prueba("Dos aprobaciones simultáneas solo registran un pago", async () => {
    const respuestas = await Promise.all([
      aprobar(solCarrera._id, administrador),
      aprobar(solCarrera._id, recepcionista)
    ]);
    const estados = respuestas.map((r) => r.status).sort();
    assert.deepEqual(estados, [200, 409]);
    assert.equal(
      await Subscription.countDocuments({ clienteId: carrera.cliente._id }),
      1
    );
  });

  await prueba("Membresía vigente: la nueva empieza al terminar la actual", async () => {
    const r = await aprobar(solVigente._id, administrador);
    assert.equal(r.status, 200, JSON.stringify(r.body));
    const nueva = await Subscription.findOne({
      solicitudPagoId: solVigente._id
    }).lean();
    assert.equal(nueva.fechaInicio.getTime(), diaRelativo(20).getTime());
    assert.equal(
      nueva.fechaVencimiento.getTime(),
      sumarMeses(diaRelativo(20), 1).getTime()
    );
    assert.equal(nueva.metodoPago, "sinpe");
  });

  await prueba("El rechazo exige un motivo válido", async () => {
    for (const motivo of [undefined, "", "   ", "no", "x".repeat(301)]) {
      const r = await rechazar(solRechazo._id, administrador, motivo);
      assert.equal(r.status, 400);
    }
    const s = await PaymentRequest.findById(solRechazo._id).lean();
    assert.equal(s.estado, "pendiente");
  });

  await prueba("Rechazar: la membresía no cambia y se guarda el motivo", async () => {
    const antes = await Subscription.countDocuments({
      clienteId: rechazo.cliente._id
    });
    const r = await rechazar(
      solRechazo._id,
      recepcionista,
      "  El pago no ingresó   a la cuenta  "
    );
    assert.equal(r.status, 200, JSON.stringify(r.body));
    assert.equal(r.body.data.solicitud.estado, "rechazada");

    const s = await PaymentRequest.findById(solRechazo._id).lean();
    assert.equal(s.estado, "rechazada");
    assert.equal(s.motivoRechazo, "El pago no ingresó a la cuenta");
    assert.equal(String(s.revisadoPor), String(recepcionista._id));
    assert.equal(
      await Subscription.countDocuments({ clienteId: rechazo.cliente._id }),
      antes
    );
  });

  await prueba("Una solicitud revisada no se puede volver a revisar", async () => {
    assert.equal((await aprobar(solRechazo._id, administrador)).status, 409);
    assert.equal(
      (await rechazar(solVencida._id, administrador, "Cambio de opinión")).status,
      409
    );
    const s = await PaymentRequest.findById(solVencida._id).lean();
    assert.equal(s.estado, "aprobada");
  });

  await prueba("Si la aprobación falla no quedan registros parciales", async () => {
    const huerfano = await crearCliente();
    const planBorrado = await crearPlan("Borrado revision", 1, "1000.00");
    const sol = await crearSolicitud(huerfano.cliente, planBorrado);
    await Plan.deleteOne({ _id: planBorrado._id });

    const r = await aprobar(sol._id, administrador);
    assert.equal(r.status, 409);
    const s = await PaymentRequest.findById(sol._id).lean();
    assert.equal(s.estado, "pendiente");
    assert.equal(s.revisadoPor, undefined);
    assert.equal(
      await Subscription.countDocuments({ clienteId: huerfano.cliente._id }),
      0
    );
  });

  await prueba("El cliente ve el estado y el motivo de sus solicitudes", async () => {
    const r = await peticion(
      "GET",
      `/portal/clientes/${rechazo.cliente._id}/solicitudes`,
      rechazo.usuario
    );
    assert.equal(r.status, 200);
    const s = r.body.data.solicitudes.find((x) => x._id === String(solRechazo._id));
    assert.equal(s.estado, "rechazada");
    assert.equal(s.motivoRechazo, "El pago no ingresó a la cuenta");

    const a = await peticion(
      "GET",
      `/portal/clientes/${vencida.cliente._id}/solicitudes`,
      vencida.usuario
    );
    assert.equal(a.body.data.solicitudes[0].estado, "aprobada");

    const m = await peticion(
      "GET",
      `/portal/clientes/${vencida.cliente._id}/suscripciones`,
      vencida.usuario
    );
    assert.equal(m.body.data.membresia.estado, "vigente");
  });

  await prueba("Listados de aprobadas y rechazadas", async () => {
    const a = await peticion("GET", "/solicitudes?estado=aprobada", administrador);
    assert.equal(a.status, 200);
    const item = a.body.data.solicitudes.find((s) => s._id === String(solVencida._id));
    assert.ok(item);
    assert.equal(item.revisadoPor.nombre, "Prueba recepcionista");
    assert.match(item.aprobacion.numeroComprobante, /^CI-/);
    assert.ok(a.body.data.solicitudes.every((s) => s.estado === "aprobada"));

    const rr = await peticion("GET", "/solicitudes?estado=rechazada", administrador);
    const rech = rr.body.data.solicitudes.find((s) => s._id === String(solRechazo._id));
    assert.equal(rech.motivoRechazo, "El pago no ingresó a la cuenta");

    const t = await peticion("GET", "/solicitudes?estado=todas", administrador);
    assert.ok(t.body.data.solicitudes.length >= 4);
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
    } catch (error) {
      console.error("No se pudo limpiar todo:", error.message ?? error);
    } finally {
      servidor?.close();
      await mongoose.disconnect();
      console.log(`Pruebas con errores: ${fallos}`);
      if (fallos > 0) process.exitCode = 1;
    }
  });
