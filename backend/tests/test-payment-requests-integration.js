const assert = require("node:assert/strict");
const mongoose = require("mongoose");
const jwt = require("jsonwebtoken");
const cloudinary = require("cloudinary").v2;

// Los archivos de esta prueba van a <carpeta>/pruebas y se borran al final
const EnvironmentConfig = require("../src/config/environment");
const CARPETA = `${(process.env.CLOUDINARY_FOLDER || "gimnasio")
  .replace(/\/+$/, "")}/pruebas`;
process.env.CLOUDINARY_FOLDER = CARPETA;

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

const PNG = Buffer.from(
  "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==",
  "base64"
);
const PDF = Buffer.from(
  "%PDF-1.4\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n" +
  "2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj\n" +
  "3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 200 200]>>endobj\n" +
  "trailer<</Root 1 0 R>>\n%%EOF\n"
);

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
    apellidos: "Solicitudes",
    correo: `sol.${rol}.${marca}.${++contador}@prueba.local`,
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
    codigoCliente: String(80000000 + Math.floor(Math.random() * 9999999)),
    fechaNacimiento: new Date("1995-05-10"),
    estado: "activo"
  });
  creados.clientes.push(cliente._id);
  return cliente;
}

async function crearPlan(nombre, duracionMeses, precio, activo = true) {
  const plan = await Plan.create({
    nombre: `${nombre} ${marca}`,
    duracionMeses,
    precio: Decimal128.fromString(precio),
    activo
  });
  creados.planes.push(plan._id);
  return plan;
}

async function peticion(metodo, ruta, usuario, cuerpo) {
  const headers = {};
  if (usuario) headers.Authorization = `Bearer ${tokenDe(usuario)}`;

  let body;
  if (cuerpo instanceof FormData) {
    body = cuerpo;
  } else if (cuerpo !== undefined) {
    headers["Content-Type"] = "application/json";
    body = JSON.stringify(cuerpo);
  }

  const respuesta = await fetch(`${baseUrl}${ruta}`, {
    method: metodo,
    headers,
    body
  });
  return { status: respuesta.status, body: await respuesta.json() };
}

function formulario(campos) {
  const { planId, archivo, nombre, extra } = campos;
  const metodoPago = "metodoPago" in campos ? campos.metodoPago : "sinpe";
  const datos = new FormData();
  if (planId !== undefined) datos.append("planId", String(planId));
  if (metodoPago !== undefined) datos.append("metodoPago", metodoPago);
  for (const [clave, valor] of Object.entries(extra ?? {})) {
    datos.append(clave, valor);
  }
  if (archivo) {
    datos.append("comprobante", new Blob([archivo]), nombre ?? "comprobante");
  }
  return datos;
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

  const usuarioNuevo = await crearUsuario("cliente");
  const usuarioVigente = await crearUsuario("cliente");
  const usuarioVencida = await crearUsuario("cliente");
  const usuarioOtro = await crearUsuario("cliente");

  const clienteNuevo = await crearCliente(usuarioNuevo);
  const clienteVigente = await crearCliente(usuarioVigente);
  const clienteVencida = await crearCliente(usuarioVencida);
  const clienteOtro = await crearCliente(usuarioOtro);

  const mensual = await crearPlan("Mensual prueba", 1, "21000.00");
  const trimestral = await crearPlan("Trimestral prueba", 3, "57000.50");
  const inactivo = await crearPlan("Plan retirado", 1, "1000.00", false);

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

  await suscripcion(clienteVigente, -10, 20);
  await suscripcion(clienteVencida, -40, -10);

  const rutaNuevo = `/portal/clientes/${clienteNuevo._id}/solicitudes`;
  const rutaVigente = `/portal/clientes/${clienteVigente._id}/solicitudes`;
  const rutaVencida = `/portal/clientes/${clienteVencida._id}/solicitudes`;

  // ---------- Opciones del formulario ----------

  await prueba("opciones: cliente sin membresía es 'inicio'", async () => {
    const r = await peticion("GET", `${rutaNuevo}/opciones`, usuarioNuevo);
    assert.equal(r.status, 200);
    assert.equal(r.body.data.tipo, "inicio");
    assert.equal(r.body.data.membresia.estado, "sin_membresia");
    assert.equal(r.body.data.solicitudPendiente, null);
    assert.deepEqual(r.body.data.metodosPago, ["sinpe", "transferencia"]);
    // Datos de pago del gimnasio para mostrar antes de enviar (HU-09)
    const pago = r.body.data.datosPago;
    assert.ok(pago.sinpe.numero && pago.sinpe.titular);
    assert.ok(pago.transferencia.cuentaIban && pago.transferencia.banco);
    assert.deepEqual(r.body.data.formatos, ["jpg", "png", "pdf"]);
    assert.equal(r.body.data.tamanoMaximoMB, 5);

    const ids = r.body.data.planes.map((p) => p._id);
    assert.ok(ids.includes(mensual._id.toString()));
    assert.ok(!ids.includes(inactivo._id.toString()), "plan inactivo oculto");
    const plan = r.body.data.planes.find((p) => p._id === trimestral._id.toString());
    assert.equal(plan.precio, "57000.50");
  });

  await prueba("opciones: vigente es 'renovacion'", async () => {
    const r = await peticion("GET", `${rutaVigente}/opciones`, usuarioVigente);
    assert.equal(r.status, 200);
    assert.equal(r.body.data.tipo, "renovacion");
    assert.equal(r.body.data.membresia.estado, "vigente");
  });

  await prueba("opciones: vencida es 'renovacion'", async () => {
    const r = await peticion("GET", `${rutaVencida}/opciones`, usuarioVencida);
    assert.equal(r.body.data.tipo, "renovacion");
    assert.equal(r.body.data.membresia.estado, "vencida");
  });

  await prueba("opciones: solo el propio cliente (403)", async () => {
    assert.equal(
      (await peticion("GET", `${rutaNuevo}/opciones`, usuarioOtro)).status, 403
    );
    assert.equal(
      (await peticion("GET", `${rutaNuevo}/opciones`, recepcionista)).status, 403
    );
    assert.equal(
      (await peticion("GET", `${rutaNuevo}/opciones`, null)).status, 401
    );
  });

  // ---------- Crear solicitud ----------

  let solicitudNuevo;

  await prueba("crear: imagen PNG, el monto sale del plan", async () => {
    const r = await peticion("POST", rutaNuevo, usuarioNuevo, formulario({
      planId: mensual._id,
      archivo: PNG,
      nombre: "captura-sinpe.png",
      extra: { monto: "1.00", estado: "aprobada", clienteId: clienteOtro._id }
    }));
    assert.equal(r.status, 201, JSON.stringify(r.body));
    assert.equal(r.body.data.tipo, "inicio");
    assert.equal(r.body.data.estado, "pendiente");
    assert.equal(r.body.data.monto, "21000.00");
    assert.equal(r.body.data.metodoPago, "sinpe");
    assert.equal(r.body.data.comprobanteUrl, undefined);
    solicitudNuevo = r.body.data._id;

    const guardada = await PaymentRequest.findById(solicitudNuevo).lean();
    assert.equal(guardada.clienteId.toString(), clienteNuevo._id.toString());
    assert.match(
      guardada.comprobanteUrl,
      new RegExp(`^${CARPETA}/comprobantes/${clienteNuevo._id}/[0-9a-f-]+\\.png$`)
    );
  });

  await prueba("el archivo en Cloudinary no abre sin firma", async () => {
    const guardada = await PaymentRequest.findById(solicitudNuevo).lean();
    const publicId = guardada.comprobanteUrl.replace(/\.png$/, "");
    const directa = cloudinary.url(publicId, {
      type: "authenticated",
      format: "png",
      secure: true
    });
    const publica = directa.replace("/authenticated/", "/upload/");
    assert.equal((await fetch(directa)).status, 401);
    assert.equal((await fetch(publica)).status, 404);
  });

  await prueba("crear: no permite una segunda solicitud pendiente (409)", async () => {
    const r = await peticion("POST", rutaNuevo, usuarioNuevo, formulario({
      planId: trimestral._id,
      archivo: PNG
    }));
    assert.equal(r.status, 409);
    assert.match(r.body.message, /pendiente/);
    assert.equal(
      await PaymentRequest.countDocuments({ clienteId: clienteNuevo._id }), 1
    );
  });

  await prueba("opciones: muestra la solicitud pendiente", async () => {
    const r = await peticion("GET", `${rutaNuevo}/opciones`, usuarioNuevo);
    assert.equal(r.body.data.solicitudPendiente._id, solicitudNuevo);
  });

  let solicitudVigente;

  await prueba("crear: PDF por transferencia (renovación)", async () => {
    const r = await peticion("POST", rutaVigente, usuarioVigente, formulario({
      planId: trimestral._id,
      metodoPago: "transferencia",
      archivo: PDF,
      nombre: "comprobante.pdf"
    }));
    assert.equal(r.status, 201, JSON.stringify(r.body));
    assert.equal(r.body.data.tipo, "renovacion");
    assert.equal(r.body.data.monto, "57000.50");
    solicitudVigente = r.body.data._id;
  });

  await prueba("crear: validaciones (400)", async () => {
    const casos = [
      [{ planId: mensual._id }, "sin archivo"],
      [{ planId: mensual._id, archivo: Buffer.from("no soy imagen") }, "texto"],
      [{ planId: mensual._id, archivo: Buffer.from("<svg></svg>"), nombre: "a.jpg" }, "svg renombrado"],
      [{ planId: "abc", archivo: PNG }, "plan inválido"],
      [{ planId: inactivo._id, archivo: PNG }, "plan inactivo"],
      [{ planId: new mongoose.Types.ObjectId(), archivo: PNG }, "plan inexistente"],
      [{ planId: mensual._id, metodoPago: "efectivo", archivo: PNG }, "método"],
      [{ planId: mensual._id, metodoPago: undefined, archivo: PNG }, "sin método"]
    ];
    for (const [datos, caso] of casos) {
      const r = await peticion("POST", rutaVencida, usuarioVencida, formulario(datos));
      assert.equal(r.status, 400, `${caso}: ${JSON.stringify(r.body)}`);
    }
  });

  await prueba("crear: archivo de más de 5 MB (400)", async () => {
    const grande = Buffer.concat([PNG, Buffer.alloc(5 * 1024 * 1024)]);
    const r = await peticion("POST", rutaVencida, usuarioVencida, formulario({
      planId: mensual._id,
      archivo: grande
    }));
    assert.equal(r.status, 400);
    assert.match(r.body.message, /5 MB/);
  });

  await prueba("crear: solo el propio cliente (403/401)", async () => {
    const datos = () => formulario({ planId: mensual._id, archivo: PNG });
    assert.equal((await peticion("POST", rutaVencida, usuarioOtro, datos())).status, 403);
    assert.equal((await peticion("POST", rutaVencida, recepcionista, datos())).status, 403);
    assert.equal((await peticion("POST", rutaVencida, administrador, datos())).status, 403);
    assert.equal((await peticion("POST", rutaVencida, null, datos())).status, 401);
    assert.equal(
      await PaymentRequest.countDocuments({ clienteId: clienteVencida._id }), 0
    );
  });

  // ---------- Comprobante (enlace temporal) ----------

  await prueba("comprobante: el dueño recibe un enlace temporal que funciona", async () => {
    const r = await peticion(
      "GET", `/solicitudes/${solicitudNuevo}/comprobante`, usuarioNuevo
    );
    assert.equal(r.status, 200);
    assert.equal(r.body.data.formato, "png");
    assert.equal(r.body.data.comprobanteUrl, undefined);
    const minutos = (new Date(r.body.data.expiraEn) - Date.now()) / 60000;
    assert.ok(minutos > 4 && minutos <= 5, `vence en ${minutos} min`);

    const archivo = await fetch(r.body.data.url);
    assert.equal(archivo.status, 200);
    assert.match(archivo.headers.get("content-type"), /image\/png/);
  });

  await prueba("comprobante: PDF visible para recepción", async () => {
    const r = await peticion(
      "GET", `/solicitudes/${solicitudVigente}/comprobante`, recepcionista
    );
    assert.equal(r.status, 200);
    assert.equal(r.body.data.formato, "pdf");
    const archivo = await fetch(r.body.data.url);
    assert.equal(archivo.status, 200);
    assert.match(archivo.headers.get("content-type"), /application\/pdf/);
  });

  await prueba("comprobante: otro cliente o entrenador no (403)", async () => {
    for (const u of [usuarioOtro, entrenador]) {
      const r = await peticion(
        "GET", `/solicitudes/${solicitudNuevo}/comprobante`, u
      );
      assert.equal(r.status, 403);
      assert.equal(r.body.data, undefined);
    }
  });

  await prueba("comprobante antiguo sin archivo en Cloudinary (404)", async () => {
    const antigua = await PaymentRequest.create({
      clienteId: clienteOtro._id,
      planId: mensual._id,
      monto: Decimal128.fromString("21000.00"),
      metodoPago: "sinpe",
      comprobanteUrl: "privado://comprobantes/antiguo.jpg",
      estado: "rechazada",
      motivoRechazo: "Prueba"
    });
    const r = await peticion(
      "GET", `/solicitudes/${antigua._id}/comprobante`, usuarioOtro
    );
    assert.equal(r.status, 404);
    assert.equal(r.body.data, undefined);
  });
}

async function limpiar() {
  await Subscription.deleteMany({ clienteId: { $in: creados.clientes } });
  await PaymentRequest.deleteMany({ clienteId: { $in: creados.clientes } });
  await Client.deleteMany({ _id: { $in: creados.clientes } });
  await User.deleteMany({ _id: { $in: creados.usuarios } });
  await Plan.deleteMany({ _id: { $in: creados.planes } });

  for (const cliente of creados.clientes) {
    await cloudinary.api.delete_resources_by_prefix(
      `${CARPETA}/comprobantes/${cliente}/`,
      { type: "authenticated", resource_type: "image" }
    );
    // Cloudinary no borra las carpetas vacías por sí solo
    await cloudinary.api
      .delete_folder(`${CARPETA}/comprobantes/${cliente}`)
      .catch(() => {});
  }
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
        console.log("\nDatos y archivos temporales eliminados.");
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
