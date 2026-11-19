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
const ProgressReview = require(
  "../src/models/physical_review/physical_review.model"
);

const marca = Date.now();
let contador = 0;
const creados = { usuarios: [], clientes: [] };

let servidor;
let baseUrl;
let fallos = 0;

async function crearUsuario(rol) {
  const usuario = await User.create({
    nombre: `Prueba ${rol}`,
    apellidos: "HU15",
    correo: `hu15.${rol}.${marca}.${++contador}@prueba.local`,
    rol,
    activo: true
  });

  creados.usuarios.push(usuario._id);
  return usuario;
}

async function crearCliente(usuario) {
  const codigo = String(
    90000000 + Math.floor(Math.random() * 9999999)
  );

  const cliente = await Client.create({
    usuarioId: usuario._id,
    codigoCliente: codigo,
    fechaNacimiento: new Date("1995-05-10"),
    estado: "activo",
    lesionesAfecciones: "Dato de salud privado"
  });

  creados.clientes.push(cliente._id);
  return cliente;
}

async function peticion(metodo, ruta, usuario, cuerpo) {
  const headers = { "Content-Type": "application/json" };

  if (usuario) headers.Authorization = `Bearer ${tokenDe(usuario)}`;

  const respuesta = await fetch(`${baseUrl}${ruta}`, {
    method: metodo,
    headers,
    body: cuerpo === undefined ? undefined : JSON.stringify(cuerpo)
  });

  return {
    status: respuesta.status,
    body: await respuesta.json()
  };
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

  servidor = app.listen(0);
  await new Promise((resolver) => servidor.once("listening", resolver));
  baseUrl = `http://127.0.0.1:${servidor.address().port}/api`;

  const entrenador = await crearUsuario("entrenador");
  const otroEntrenador = await crearUsuario("entrenador");
  const administrador = await crearUsuario("administrador");
  const recepcionista = await crearUsuario("recepcionista");
  const usuarioCliente = await crearUsuario("cliente");
  const usuarioOtroCliente = await crearUsuario("cliente");

  const cliente = await crearCliente(usuarioCliente);
  await crearCliente(usuarioOtroCliente);

  const rutaHistorial = `/clientes/${cliente._id}/progreso`;

  let revisionCompleta;
  let revisionParcial;

  await prueba("el índice historial_progreso_cliente existe", async () => {
    const indices = await ProgressReview.collection.indexes();
    assert.ok(
      indices.some((i) => i.name === "historial_progreso_cliente"),
      "No se encontró el índice en la colección revisionesProgreso"
    );
  });

  await prueba("registrar revisión completa", async () => {
    const r = await peticion("POST", rutaHistorial, entrenador, {
      fechaRevision: "2026-01-10T10:00:00.000Z",
      peso: 80.5,
      altura: 175,
      grasaCorporal: 22,
      medidasCorporales: { cintura: 90, cadera: 100, "brazo derecho": 34 },
      observaciones: "Revisión inicial"
    });

    assert.equal(r.status, 201, r.body.message);
    assert.equal(r.body.data.peso, 80.5);
    assert.equal(r.body.data.medidasCorporales.cintura, 90);
    assert.equal(r.body.data.clienteId, cliente._id.toString());
    assert.equal(r.body.data.entrenadorId.nombre, "Prueba entrenador");
    assert.equal(r.body.data.entrenadorId.correo, undefined);
    revisionCompleta = r.body.data;
  });

  await prueba("registrar revisión parcial (solo peso)", async () => {
    const r = await peticion("POST", rutaHistorial, entrenador, {
      peso: 79
    });

    assert.equal(r.status, 201, r.body.message);
    assert.equal(r.body.data.peso, 79);
    assert.equal(r.body.data.altura, undefined);
    assert.equal(r.body.data.medidasCorporales, undefined);
    assert.ok(r.body.data.fechaRevision, "Debe asignar la fecha actual");
    revisionParcial = r.body.data;
  });

  await prueba("registrar revisión solo con observaciones", async () => {
    const r = await peticion("POST", rutaHistorial, administrador, {
      observaciones: "No se pudo medir hoy"
    });
    assert.equal(r.status, 201, r.body.message);
  });

  await prueba("rechazar revisión sin datos", async () => {
    const r = await peticion("POST", rutaHistorial, entrenador, {});
    assert.equal(r.status, 400);
    assert.match(r.body.message, /al menos una medición/);
  });

  await prueba("rechazar datos inválidos con mensaje claro", async () => {
    const r = await peticion("POST", rutaHistorial, entrenador, {
      peso: -3,
      altura: 1.75
    });
    assert.equal(r.status, 400);
    assert.match(r.body.message, /peso/);
    assert.match(r.body.message, /centímetros/);
  });

  await prueba("rechazar cliente inexistente", async () => {
    const id = new mongoose.Types.ObjectId();
    const r = await peticion(
      "POST", `/clientes/${id}/progreso`, entrenador, { peso: 70 }
    );
    assert.equal(r.status, 404);
  });

  await prueba("rechazar identificador de cliente inválido", async () => {
    const r = await peticion(
      "GET", "/clientes/abc/progreso", entrenador
    );
    assert.equal(r.status, 400);
  });

  await prueba("historial ordenado del más reciente al más antiguo", async () => {
    const r = await peticion("GET", rutaHistorial, entrenador);

    assert.equal(r.status, 200, r.body.message);
    assert.equal(r.body.data.revisiones.length, 3);

    const fechas = r.body.data.revisiones.map(
      (rev) => new Date(rev.fechaRevision).getTime()
    );
    assert.deepEqual(fechas, [...fechas].sort((a, b) => b - a));
    assert.equal(
      r.body.data.revisiones.at(-1)._id,
      revisionCompleta._id
    );
  });

  await prueba("el historial no expone datos de salud del cliente", async () => {
    const r = await peticion("GET", rutaHistorial, entrenador);
    const texto = JSON.stringify(r.body.data.cliente);

    assert.equal(r.body.data.cliente.nombre, "Prueba cliente");
    assert.ok(!texto.includes("lesionesAfecciones"));
    assert.ok(!texto.includes("fechaNacimiento"));
  });

  await prueba("consultar una revisión por id", async () => {
    const r = await peticion(
      "GET", `/progreso/${revisionCompleta._id}`, entrenador
    );
    assert.equal(r.status, 200);
    assert.equal(r.body.data.observaciones, "Revisión inicial");
  });

  await prueba("actualizar revisión (agregar y quitar datos)", async () => {
    const r = await peticion(
      "PUT", `/progreso/${revisionParcial._id}`, entrenador, {
        altura: 175,
        grasaCorporal: 21,
        observaciones: "Se completaron las medidas"
      }
    );
    assert.equal(r.status, 200, r.body.message);
    assert.equal(r.body.data.altura, 175);

    const r2 = await peticion(
      "PUT", `/progreso/${revisionParcial._id}`, entrenador, {
        grasaCorporal: null
      }
    );
    assert.equal(r2.status, 200, r2.body.message);
    assert.equal(r2.body.data.grasaCorporal, undefined);
    assert.equal(r2.body.data.peso, 79);
  });

  await prueba("no permitir dejar la revisión vacía", async () => {
    const r = await peticion(
      "PUT", `/progreso/${revisionParcial._id}`, entrenador, {
        peso: null,
        altura: null,
        observaciones: null
      }
    );
    assert.equal(r.status, 400);
  });

  await prueba("no permitir cambiar el cliente de la revisión", async () => {
    const r = await peticion(
      "PUT", `/progreso/${revisionParcial._id}`, entrenador, {
        clienteId: new mongoose.Types.ObjectId().toString()
      }
    );
    assert.equal(r.status, 400);
  });

  await prueba("otro entrenador no puede modificar la revisión", async () => {
    const r = await peticion(
      "PUT", `/progreso/${revisionCompleta._id}`, otroEntrenador, {
        peso: 60
      }
    );
    assert.equal(r.status, 403);
  });

  await prueba("un administrador sí puede modificarla", async () => {
    const r = await peticion(
      "PUT", `/progreso/${revisionCompleta._id}`, administrador, {
        observaciones: "Corregido por administración"
      }
    );
    assert.equal(r.status, 200, r.body.message);
  });

  await prueba("sin sesión responde 401", async () => {
    const r = await peticion("GET", rutaHistorial, null);
    assert.equal(r.status, 401);
  });

  await prueba("recepcionista no accede a datos de salud (403)", async () => {
    const r = await peticion("GET", rutaHistorial, recepcionista);
    assert.equal(r.status, 403);
    const r2 = await peticion(
      "GET", `/progreso/${revisionCompleta._id}`, recepcionista
    );
    assert.equal(r2.status, 403);
  });

  await prueba("el cliente ve su propio historial", async () => {
    const r = await peticion("GET", rutaHistorial, usuarioCliente);
    assert.equal(r.status, 200, r.body.message);
  });

  await prueba("un cliente no ve el historial de otro (403)", async () => {
    const r = await peticion("GET", rutaHistorial, usuarioOtroCliente);
    assert.equal(r.status, 403);
    const r2 = await peticion(
      "GET", `/progreso/${revisionCompleta._id}`, usuarioOtroCliente
    );
    assert.equal(r2.status, 403);
  });

  await prueba("un cliente no puede registrar revisiones (403)", async () => {
    const r = await peticion(
      "POST", rutaHistorial, usuarioCliente, { peso: 50 }
    );
    assert.equal(r.status, 403);
  });

  // ======================= HU-17 =======================

  const rutaGrafica = `${rutaHistorial}/grafica`;

  await prueba("HU-17: gráfica con varias revisiones", async () => {
    const r = await peticion("GET", rutaGrafica, usuarioCliente);
    assert.equal(r.status, 200, r.body.message);
    assert.equal(r.body.data.totalRevisiones, 3);

    const peso = r.body.data.series.find((s) => s.clave === "peso");
    assert.ok(peso, "Debe existir la serie de peso");
    assert.equal(peso.unidad, "kg");
    assert.equal(peso.puntos.length, 2);

    // Orden cronológico ascendente
    const fechas = peso.puntos.map((p) => new Date(p.fecha).getTime());
    assert.deepEqual(fechas, [...fechas].sort((a, b) => a - b));

    assert.ok(r.body.data.series.some((s) => s.clave === "imc"));
    assert.ok(
      r.body.data.series.some((s) => s.clave === "medida:cintura")
    );
    // Solo se envían series con datos
    assert.ok(r.body.data.series.every((s) => s.puntos.length > 0));
  });

  await prueba("HU-17: gráfica con una sola revisión", async () => {
    const usuarioNuevo = await crearUsuario("cliente");
    const clienteNuevo = await crearCliente(usuarioNuevo);
    const ruta = `/clientes/${clienteNuevo._id}/progreso`;

    await peticion("POST", ruta, entrenador, { peso: 65 });

    const r = await peticion("GET", `${ruta}/grafica`, usuarioNuevo);
    assert.equal(r.status, 200, r.body.message);
    assert.equal(r.body.data.totalRevisiones, 1);
    assert.equal(r.body.data.series.length, 1);
    assert.equal(r.body.data.series[0].puntos[0].valor, 65);
  });

  await prueba("HU-17: gráfica sin revisiones", async () => {
    const usuarioNuevo = await crearUsuario("cliente");
    const clienteNuevo = await crearCliente(usuarioNuevo);

    const r = await peticion(
      "GET", `/clientes/${clienteNuevo._id}/progreso/grafica`, usuarioNuevo
    );
    assert.equal(r.status, 200, r.body.message);
    assert.equal(r.body.data.totalRevisiones, 0);
    assert.deepEqual(r.body.data.series, []);
  });

  await prueba("HU-17: la gráfica no expone datos de salud", async () => {
    const r = await peticion("GET", rutaGrafica, usuarioCliente);
    const texto = JSON.stringify(r.body.data);
    assert.ok(!texto.includes("lesionesAfecciones"));
    assert.ok(!texto.includes("observaciones"));
  });

  await prueba("HU-17: un cliente no ve la gráfica de otro (403)", async () => {
    const r = await peticion("GET", rutaGrafica, usuarioOtroCliente);
    assert.equal(r.status, 403);
  });

  await prueba("HU-17: recepcionista y sin sesión no acceden", async () => {
    assert.equal(
      (await peticion("GET", rutaGrafica, recepcionista)).status, 403
    );
    assert.equal((await peticion("GET", rutaGrafica, null)).status, 401);
  });

  await prueba("HU-17: el cliente no puede modificar mediciones (403)", async () => {
    const r = await peticion(
      "PUT", `/progreso/${revisionCompleta._id}`, usuarioCliente, {
        peso: 50
      }
    );
    assert.equal(r.status, 403);

    const r2 = await peticion(
      "GET", `/progreso/${revisionCompleta._id}`, usuarioCliente
    );
    assert.equal(r2.body.data.peso, 80.5);
  });

  // ================= Eliminar revisión =================

  const rutaParcial = `/progreso/${revisionParcial._id}`;

  await prueba("eliminar: identificador inválido (400)", async () => {
    const r = await peticion("DELETE", "/progreso/abc", entrenador);
    assert.equal(r.status, 400);
  });

  await prueba("eliminar: revisión inexistente (404)", async () => {
    const id = new mongoose.Types.ObjectId();
    const r = await peticion("DELETE", `/progreso/${id}`, entrenador);
    assert.equal(r.status, 404);
  });

  await prueba("eliminar: cliente, recepcionista y sin sesión no pueden", async () => {
    assert.equal(
      (await peticion("DELETE", rutaParcial, usuarioCliente)).status, 403
    );
    assert.equal(
      (await peticion("DELETE", rutaParcial, recepcionista)).status, 403
    );
    assert.equal((await peticion("DELETE", rutaParcial, null)).status, 401);
  });

  await prueba("eliminar: otro entrenador no puede (403)", async () => {
    const r = await peticion("DELETE", rutaParcial, otroEntrenador);
    assert.equal(r.status, 403);
    assert.ok(await ProgressReview.exists({ _id: revisionParcial._id }));
  });

  await prueba("eliminar: el entrenador autor sí puede", async () => {
    const r = await peticion("DELETE", rutaParcial, entrenador);
    assert.equal(r.status, 200, r.body.message);
    assert.equal(r.body.message, "Revisión física eliminada correctamente");

    const r2 = await peticion("GET", rutaParcial, entrenador);
    assert.equal(r2.status, 404);

    const historial = await peticion("GET", rutaHistorial, entrenador);
    assert.equal(historial.body.data.revisiones.length, 2);
  });

  await prueba("eliminar: un administrador puede eliminar cualquiera", async () => {
    const r = await peticion(
      "DELETE", `/progreso/${revisionCompleta._id}`, administrador
    );
    assert.equal(r.status, 200, r.body.message);
  });

  // ------------------- Búsqueda de clientes -------------------

  // Apellido único para no chocar con otros datos de la base
  const sufijo = `Xq${String(marca).slice(-6)}`;
  const usuarioMaria = await User.create({
    nombre: "María José",
    apellidos: `Zúñiga ${sufijo}`,
    correo: `hu15.busqueda.${marca}.${++contador}@prueba.local`,
    rol: "cliente",
    activo: true
  });
  creados.usuarios.push(usuarioMaria._id);
  const clienteMaria = await crearCliente(usuarioMaria);

  const buscar = (texto, usuario) => peticion(
    "GET",
    `/progreso/clientes?buscar=${encodeURIComponent(texto)}`,
    usuario
  );

  await prueba("buscar por código completo", async () => {
    const r = await buscar(clienteMaria.codigoCliente, entrenador);
    assert.equal(r.status, 200, r.body.message);
    assert.equal(r.body.data.length, 1);
    assert.equal(r.body.data[0]._id, clienteMaria._id.toString());
    assert.equal(r.body.data[0].nombre, "María José");
  });

  await prueba("buscar por el inicio del código", async () => {
    const r = await buscar(clienteMaria.codigoCliente.slice(0, 6), entrenador);
    assert.equal(r.status, 200, r.body.message);
    assert.ok(r.body.data.some((c) => c._id === clienteMaria._id.toString()));
  });

  await prueba("buscar por nombre sin tildes ni mayúsculas", async () => {
    const r = await buscar(`maria ZUNIGA ${sufijo.toLowerCase()}`, entrenador);
    assert.equal(r.status, 200, r.body.message);
    assert.equal(r.body.data.length, 1);
    assert.equal(r.body.data[0].codigoCliente, clienteMaria.codigoCliente);
  });

  await prueba("la búsqueda solo devuelve un resumen", async () => {
    const r = await buscar(sufijo, administrador);
    assert.equal(r.status, 200, r.body.message);
    assert.deepEqual(
      Object.keys(r.body.data[0]).sort(),
      ["_id", "apellidos", "codigoCliente", "estado", "nombre"]
    );
    assert.equal(JSON.stringify(r.body).includes("salud"), false);
  });

  await prueba("búsqueda con caracteres especiales no devuelve todo", async () => {
    const r = await buscar(".*", entrenador);
    assert.equal(r.status, 200, r.body.message);
    assert.equal(r.body.data.length, 0);
  });

  await prueba("búsqueda sin resultados", async () => {
    const r = await buscar(`noexiste${marca}`, entrenador);
    assert.equal(r.status, 200, r.body.message);
    assert.deepEqual(r.body.data, []);
  });

  await prueba("búsqueda demasiado corta (400)", async () => {
    const r = await buscar("a", entrenador);
    assert.equal(r.status, 400);
  });

  await prueba("sin texto devuelve la lista de clientes (solo resumen)", async () => {
    for (const texto of ["", "   "]) {
      const r = await buscar(texto, entrenador);
      assert.equal(r.status, 200, r.body.message);
      assert.ok(r.body.data.some((c) => c._id === clienteMaria._id.toString()));
      for (const c of r.body.data) {
        assert.deepEqual(
          Object.keys(c).sort(),
          ["_id", "apellidos", "codigoCliente", "estado", "nombre"]
        );
      }
    }
    // Sin el parámetro buscar también lista
    const sinParametro = await peticion("GET", "/progreso/clientes", entrenador);
    assert.equal(sinParametro.status, 200, sinParametro.body.message);

    assert.equal((await buscar("", usuarioCliente)).status, 403);
    assert.equal((await buscar("", recepcionista)).status, 403);
  });

  await prueba("no se registran revisiones a clientes inactivos (400)", async () => {
    const usuarioInactivo = await crearUsuario("cliente");
    const inactivo = await crearCliente(usuarioInactivo);
    await Client.updateOne({ _id: inactivo._id }, { estado: "inactivo" });

    const r = await peticion(
      "POST", `/clientes/${inactivo._id}/progreso`, entrenador, { peso: 70 }
    );
    assert.equal(r.status, 400);
    assert.match(r.body.message, /inactivos/);
    assert.equal(await ProgressReview.countDocuments({ clienteId: inactivo._id }), 0);

    // Su historial se puede seguir consultando
    const historial = await peticion(
      "GET", `/clientes/${inactivo._id}/progreso`, entrenador
    );
    assert.equal(historial.status, 200, historial.body.message);
    assert.equal(historial.body.data.cliente.estado, "inactivo");
  });

  await prueba("solo el personal puede buscar clientes", async () => {
    assert.equal((await buscar(sufijo, usuarioCliente)).status, 403);
    assert.equal((await buscar(sufijo, recepcionista)).status, 403);
    assert.equal((await buscar(sufijo, null)).status, 401);
  });

  await prueba("clientes revisados recientemente por el entrenador", async () => {
    const nueva = await peticion(
      "POST", `/clientes/${clienteMaria._id}/progreso`, otroEntrenador,
      { peso: 61 }
    );
    assert.equal(nueva.status, 201, nueva.body.message);

    const r = await peticion("GET", "/progreso/clientes/recientes", otroEntrenador);
    assert.equal(r.status, 200, r.body.message);
    assert.equal(r.body.data[0]._id, clienteMaria._id.toString());
    assert.ok(r.body.data[0].ultimaRevision);

    // Otro entrenador no la ve entre sus recientes
    const r2 = await peticion("GET", "/progreso/clientes/recientes", entrenador);
    assert.equal(
      r2.body.data.some((c) => c._id === clienteMaria._id.toString()),
      false
    );

    assert.equal(
      (await peticion("GET", "/progreso/clientes/recientes", usuarioCliente))
        .status,
      403
    );
  });

  await prueba("las rutas nuevas no rompen GET /progreso/:id", async () => {
    const r = await peticion("GET", "/progreso/abc", entrenador);
    assert.equal(r.status, 400);
  });
}

async function limpiar() {
  await ProgressReview.deleteMany({
    clienteId: { $in: creados.clientes }
  });
  await Client.deleteMany({ _id: { $in: creados.clientes } });
  await User.deleteMany({ _id: { $in: creados.usuarios } });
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
