const assert = require("node:assert/strict");
const mongoose = require("mongoose");
const jwt = require("jsonwebtoken");

const EnvironmentConfig = require("../src/config/environment");
const DatabaseConfig = require("../src/config/database");
const app = require("../src/app");

const User = require("../src/models/user/user.model");
const Client = require("../src/models/client/client.model");
const Plan = require("../src/models/plan/plan.model");
const Subscription = require("../src/models/membership/membership.model");
const ClassType = require("../src/models/class_type/class_type.model");
const ClassSchedule = require(
  "../src/models/class_schedule/class_schedule.model"
);

// HU-16: el cliente consulta los horarios semanales (solo lectura).
// Solo con la membresía vigente.

const { Decimal128 } = mongoose.Types;

const marca = Date.now();
let contador = 0;
const creados = {
  usuarios: [], clientes: [], planes: [], tipos: [], horarios: []
};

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

async function crearUsuario(rol, nombre = `Prueba ${rol}`) {
  const usuario = await User.create({
    nombre,
    apellidos: "HU16",
    correo: `hu16.${rol}.${marca}.${++contador}@prueba.local`,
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
    codigoCliente: String(70000000 + Math.floor(Math.random() * 9999999)),
    fechaNacimiento: new Date("1995-05-10"),
    estado: "activo"
  });
  creados.clientes.push(cliente._id);
  return cliente;
}

async function crearTipo(nombre, activo = true) {
  const tipo = await ClassType.create({ nombre: `${nombre} ${marca}`, activo });
  creados.tipos.push(tipo._id);
  return tipo;
}

async function crearHorario(tipo, entrenador, diaSemana, horaInicio, horaFin, extra = {}) {
  const horario = await ClassSchedule.create({
    tipoClaseId: tipo._id,
    entrenadorId: entrenador._id,
    diaSemana,
    horaInicio,
    horaFin,
    activo: true,
    ...extra
  });
  creados.horarios.push(horario._id);
  return horario;
}

async function peticion(metodo, ruta, usuario, cuerpo) {
  const headers = {};
  if (usuario) headers.Authorization = `Bearer ${tokenDe(usuario)}`;
  if (cuerpo) headers["Content-Type"] = "application/json";

  const r = await fetch(`${baseUrl}${ruta}`, {
    method: metodo,
    headers,
    body: cuerpo ? JSON.stringify(cuerpo) : undefined
  });
  return { status: r.status, body: await r.json() };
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
  const entrenador = await crearUsuario("entrenador", "Laura");
  const usuarioVigente = await crearUsuario("cliente");
  const usuarioVencida = await crearUsuario("cliente");
  const usuarioUltimoDia = await crearUsuario("cliente");
  const usuarioProgramada = await crearUsuario("cliente");
  const usuarioSinMembresia = await crearUsuario("cliente");
  const usuarioSinPerfil = await crearUsuario("cliente");

  const clienteVigente = await crearCliente(usuarioVigente);
  const clienteVencida = await crearCliente(usuarioVencida);
  const clienteUltimoDia = await crearCliente(usuarioUltimoDia);
  const clienteProgramada = await crearCliente(usuarioProgramada);
  await crearCliente(usuarioSinMembresia);

  const plan = await Plan.create({
    nombre: `Plan HU16 ${marca}`,
    duracionMeses: 1,
    precio: Decimal128.fromString("20000.00"),
    activo: true
  });
  creados.planes.push(plan._id);

  for (const [cliente, inicio, fin] of [
    [clienteVigente, -10, 20],
    [clienteVencida, -40, -10],
    [clienteUltimoDia, -30, 0],
    [clienteProgramada, 5, 35]
  ]) {
    await Subscription.create({
      clienteId: cliente._id,
      planId: plan._id,
      fechaInicio: diaRelativo(inicio),
      fechaVencimiento: diaRelativo(fin),
      fechaPago: diaRelativo(inicio),
      montoPagado: Decimal128.fromString("20000.00"),
      metodoPago: "efectivo",
      estadoPago: "confirmado"
    });
  }

  const yoga = await crearTipo("Yoga prueba");
  const retirada = await crearTipo("Clase retirada", false);

  const lunesTarde = await crearHorario(yoga, entrenador, 1, "18:00", "19:00", {
    observaciones: "Traer mat"
  });
  const lunesManana = await crearHorario(yoga, entrenador, 1, "07:00", "08:00");
  const miercoles = await crearHorario(yoga, entrenador, 3, "09:00", "10:00");
  const desactivado = await crearHorario(yoga, entrenador, 2, "10:00", "11:00", {
    activo: false
  });
  const tipoInactivo = await crearHorario(retirada, entrenador, 4, "12:00", "13:00");

  const mios = (lista) => lista.filter((h) => creados.horarios
    .some((id) => id.toString() === h._id));

  await prueba("cliente con membresía vigente ve la programación por día y hora", async () => {
    const r = await peticion("GET", "/portal/horarios", usuarioVigente);
    assert.equal(r.status, 200, r.body.message);

    const lista = mios(r.body.data);
    assert.deepEqual(
      lista.map((h) => h._id),
      [lunesManana, lunesTarde, miercoles].map((h) => h._id.toString())
    );

    const h = lista[1];
    assert.equal(h.diaSemana, 1);
    assert.equal(h.horaInicio, "18:00");
    assert.equal(h.horaFin, "19:00");
    assert.equal(h.tipoClaseId.nombre, yoga.nombre);
    assert.equal(h.observaciones, "Traer mat");
    assert.deepEqual(h.entrenadorId, { nombre: "Laura", apellidos: "HU16" });
  });

  await prueba("membresía en su último día: todavía puede consultar", async () => {
    const r = await peticion("GET", "/portal/horarios", usuarioUltimoDia);
    assert.equal(r.status, 200, r.body.message);
    assert.equal(mios(r.body.data).length, 3);
  });

  const fecha = (dias) => {
    const f = diaRelativo(dias);
    const dos = (n) => String(n).padStart(2, "0");
    return `${dos(f.getUTCDate())}/${dos(f.getUTCMonth() + 1)}/${f.getUTCFullYear()}`;
  };

  await prueba("membresía vencida: no ve los horarios (403)", async () => {
    const r = await peticion("GET", "/portal/horarios", usuarioVencida);
    assert.equal(r.status, 403);
    assert.equal(
      r.body.message,
      `Tu membresía venció el ${fecha(-10)}. ` +
      "Renuévala para consultar los horarios de clases."
    );
    assert.equal(r.body.data, undefined);

    // Tampoco filtrando por día
    const porDia = await peticion("GET", "/portal/horarios?dia=1", usuarioVencida);
    assert.equal(porDia.status, 403);
  });

  await prueba("sin membresía: no ve los horarios (403)", async () => {
    const r = await peticion("GET", "/portal/horarios", usuarioSinMembresia);
    assert.equal(r.status, 403);
    assert.match(r.body.message, /membresía vigente/);
    assert.equal(r.body.data, undefined);
  });

  await prueba("membresía programada: los verá desde su primer día (403)", async () => {
    const r = await peticion("GET", "/portal/horarios", usuarioProgramada);
    assert.equal(r.status, 403);
    assert.match(r.body.message, new RegExp(`empieza el ${fecha(5)}`));
  });

  await prueba("cuenta de cliente sin perfil (404)", async () => {
    const r = await peticion("GET", "/portal/horarios", usuarioSinPerfil);
    assert.equal(r.status, 404);
  });

  await prueba("la membresía vencida no desactiva la cuenta", async () => {
    const r = await peticion(
      "GET", `/portal/clientes/${clienteVencida._id}`, usuarioVencida
    );
    assert.equal(r.status, 200, r.body.message);
  });

  await prueba("no muestra horarios desactivados ni de tipos de clase inactivos", async () => {
    const r = await peticion("GET", "/portal/horarios", usuarioVigente);
    const ids = r.body.data.map((h) => h._id);
    assert.equal(ids.includes(desactivado._id.toString()), false);
    assert.equal(ids.includes(tipoInactivo._id.toString()), false);
  });

  await prueba("solo entrega lo necesario (sin datos del entrenador)", async () => {
    const r = await peticion("GET", "/portal/horarios", usuarioVigente);
    const h = mios(r.body.data)[0];
    assert.deepEqual(
      Object.keys(h).sort(),
      ["_id", "activo", "diaSemana", "entrenadorId", "horaFin",
        "horaInicio", "observaciones", "tipoClaseId"]
    );
    assert.equal(h.entrenadorId._id, undefined);
    assert.equal(JSON.stringify(r.body).includes("passwordHash"), false);
    assert.equal(JSON.stringify(r.body).includes("correo"), false);
  });

  await prueba("filtrar por día", async () => {
    const r = await peticion("GET", "/portal/horarios?dia=3", usuarioVigente);
    assert.equal(r.status, 200);
    assert.ok(r.body.data.every((h) => h.diaSemana === 3));
    assert.deepEqual(mios(r.body.data).map((h) => h._id), [miercoles._id.toString()]);

    for (const dia of ["0", "8", "abc", "1.5"]) {
      const mal = await peticion("GET", `/portal/horarios?dia=${dia}`, usuarioVigente);
      assert.equal(mal.status, 400, `dia=${dia}`);
    }
  });

  await prueba("un horario que se desactiva deja de verse", async () => {
    await ClassSchedule.updateOne({ _id: miercoles._id }, { activo: false });
    const r = await peticion("GET", "/portal/horarios", usuarioVigente);
    assert.equal(
      r.body.data.some((h) => h._id === miercoles._id.toString()), false
    );
    await ClassSchedule.updateOne({ _id: miercoles._id }, { activo: true });
  });

  await prueba("permisos: administrador sí; recepción y entrenador no; sin sesión 401", async () => {
    assert.equal((await peticion("GET", "/portal/horarios", administrador)).status, 200);
    assert.equal((await peticion("GET", "/portal/horarios", recepcionista)).status, 403);
    // El entrenador usa la API de gestión del módulo 2 (/api/horarios)
    assert.equal((await peticion("GET", "/portal/horarios", entrenador)).status, 403);
    assert.equal((await peticion("GET", "/portal/horarios", null)).status, 401);
  });

  await prueba("el cliente no puede crear, modificar ni desactivar horarios", async () => {
    const id = lunesTarde._id;
    const casos = [
      ["GET", "/horarios"],
      ["POST", "/horarios", { tipoClaseId: yoga._id, diaSemana: 5, horaInicio: "08:00", horaFin: "09:00" }],
      ["PUT", `/horarios/${id}`, { horaInicio: "17:00" }],
      ["PATCH", `/horarios/${id}/estado`, { activo: false }]
    ];
    for (const [metodo, ruta, cuerpo] of casos) {
      const r = await peticion(metodo, ruta, usuarioVigente, cuerpo);
      assert.equal(r.status, 403, `${metodo} ${ruta}`);
    }
    const sinCambios = await ClassSchedule.findById(id).lean();
    assert.equal(sinCambios.horaInicio, "18:00");
    assert.equal(sinCambios.activo, true);
    assert.equal(await ClassSchedule.countDocuments({ diaSemana: 5, tipoClaseId: yoga._id }), 0);
  });
}

async function limpiar() {
  await ClassSchedule.deleteMany({ _id: { $in: creados.horarios } });
  await ClassType.deleteMany({ _id: { $in: creados.tipos } });
  await Subscription.deleteMany({ clienteId: { $in: creados.clientes } });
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
