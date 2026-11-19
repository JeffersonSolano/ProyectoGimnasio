// Prueba de punta a punta para HU-07: eliminación definitiva de clientes.
// Uso:
//   TEST_ADMIN_EMAIL=admin@gimnasio.com TEST_ADMIN_PASSWORD=admin123 npm run test:hu07
//   node tests/test-hu07.js admin@gimnasio.com admin123
//
// Cubre:
//   - Autenticación y autorización (solo administrador).
//   - Eliminación en cascada: cliente, cuenta, suscripciones,
//     solicitudes de pago y revisiones físicas.
//   - Integridad referencial: IDs inválidos y clientes inexistentes.
//   - Rollback transaccional: si una eliminación falla a mitad de
//     la operación no se borra nada.

require('dotenv').config({
  path: require('path').resolve(__dirname, '../.env')
});

const mongoose = require('mongoose');
const ClientService = require('../src/services/client/client.service');

const BASE_URL = process.env.API_URL || 'http://localhost:3000';
const ADMIN_EMAIL = process.env.TEST_ADMIN_EMAIL || process.argv[2];
const ADMIN_PASSWORD = process.env.TEST_ADMIN_PASSWORD || process.argv[3];

let passed = 0;
let failed = 0;
const correosCreados = [];
const clientesCreados = [];

function check(nombre, condicion, extra = '') {
  if (condicion) {
    passed++;
    console.log(`  OK   ${nombre}`);
  } else {
    failed++;
    console.log(`  FAIL ${nombre} ${extra}`);
  }
}

async function api(method, path, { token, body } = {}) {
  const headers = { 'Content-Type': 'application/json' };
  if (token) headers.Authorization = `Bearer ${token}`;

  const r = await fetch(`${BASE_URL}${path}`, {
    method,
    headers,
    body: body ? JSON.stringify(body) : undefined
  });

  let json = null;
  try {
    json = await r.json();
  } catch (_) {}

  return { status: r.status, json };
}

async function login(correo, password) {
  const r = await api('POST', '/api/auth/login', {
    body: { correo, password }
  });
  return { status: r.status, token: r.json?.data?.token, json: r.json };
}

function oid(id) {
  return new mongoose.Types.ObjectId(id);
}

async function contarDependientes(clienteId, usuarioId) {
  const db = mongoose.connection.db;
  const cid = oid(clienteId);
  const uid = oid(usuarioId);
  return {
    cliente: await db.collection('clientes').countDocuments({ _id: cid }),
    usuario: await db.collection('usuarios').countDocuments({ _id: uid }),
    suscripciones: await db
      .collection('suscripciones')
      .countDocuments({ clienteId: cid }),
    solicitudesPago: await db
      .collection('solicitudesPago')
      .countDocuments({ clienteId: cid }),
    revisiones: await db
      .collection('revisionesProgreso')
      .countDocuments({ clienteId: cid })
  };
}

async function insertarDependientes(clienteId, usuarioId) {
  const db = mongoose.connection.db;
  const cid = oid(clienteId);
  const uid = oid(usuarioId);
  const planId = oid(); // referencia de prueba, no se valida en insert directo
  const monto = mongoose.Types.Decimal128.fromString('15000.00');
  const ahora = new Date();
  const futuro = new Date(Date.now() + 30 * 86400000);

  await db.collection('suscripciones').insertMany([
    {
      clienteId: cid,
      planId,
      fechaInicio: ahora,
      fechaVencimiento: futuro,
      fechaPago: ahora,
      montoPagado: monto,
      metodoPago: 'efectivo',
      estadoPago: 'confirmado'
    },
    {
      clienteId: cid,
      planId,
      fechaInicio: new Date(Date.now() - 86400000),
      fechaVencimiento: new Date(),
      fechaPago: new Date(Date.now() - 86400000),
      montoPagado: monto,
      metodoPago: 'sinpe',
      estadoPago: 'confirmado'
    }
  ]);

  await db.collection('solicitudesPago').insertOne({
    clienteId: cid,
    planId,
    monto,
    metodoPago: 'sinpe',
    comprobanteUrl: 'https://example.com/comprobante.png',
    estado: 'pendiente',
    fechaSolicitud: ahora,
    revisadoPor: uid
  });

  await db.collection('revisionesProgreso').insertMany([
    {
      clienteId: cid,
      entrenadorId: uid,
      fechaRevision: ahora,
      peso: 80
    },
    {
      clienteId: cid,
      entrenadorId: uid,
      fechaRevision: new Date(Date.now() - 86400000),
      peso: 78
    }
  ]);
}

async function limpiarCliente(clienteId, usuarioId) {
  if (!clienteId) return;
  const db = mongoose.connection.db;
  const cid = oid(clienteId);
  await Promise.all([
    db.collection('clientes').deleteOne({ _id: cid }),
    db.collection('usuarios').deleteOne({ _id: oid(usuarioId) }),
    db.collection('suscripciones').deleteMany({ clienteId: cid }),
    db.collection('solicitudesPago').deleteMany({ clienteId: cid }),
    db.collection('revisionesProgreso').deleteMany({ clienteId: cid })
  ]);
}

async function crearCliente(token, stamp, sufijo) {
  const correo = `test.hu07.${sufijo}.${stamp}@example.com`;
  correosCreados.push(correo);
  const r = await api('POST', '/api/clientes', {
    token,
    body: {
      nombre: 'Test',
      apellidos: `Hu07${sufijo}`,
      correo,
      fechaNacimiento: '1995-05-20',
      telefono: '8888-0000',
      objetivos: 'Prueba HU-07'
    }
  });
  if (r.status === 201) {
    const c = r.json?.data?.cliente;
    if (c?.id) clientesCreados.push(c.id);
    return { status: r.status, cliente: c, passwordInicial: r.json?.data?.passwordInicial };
  }
  return { status: r.status, json: r.json };
}

async function main() {
  if (!ADMIN_EMAIL || !ADMIN_PASSWORD) {
    console.error('Uso: node tests/test-hu07.js <admin_email> <admin_password>');
    process.exit(1);
  }
  if (!process.env.MONGODB_URI || !process.env.MONGODB_DB) {
    console.error('Faltan MONGODB_URI o MONGODB_DB en backend/.env');
    process.exit(1);
  }

  await mongoose.connect(process.env.MONGODB_URI, {
    dbName: process.env.MONGODB_DB
  });
  const db = mongoose.connection.db;

  try {
    const stamp = Date.now();

    // ---------- Autenticación ----------
    const admin = await login(ADMIN_EMAIL, ADMIN_PASSWORD);
    check('Login administrador -> 200', admin.status === 200);
    const adminToken = admin.token;

    let r = await api('DELETE', '/api/clientes/507f1f77bcf86cd799439011');
    check('DELETE sin token -> 401', r.status === 401);

    // ---------- Crear usuarios no administradores ----------
    const usuarios = [
      {
        nombre: 'Test', apellidos: 'Recep07',
        correo: `test.hu07.recep.${stamp}@example.com`,
        password: 'Recep12345', rol: 'recepcionista'
      },
      {
        nombre: 'Test', apellidos: 'Coach07',
        correo: `test.hu07.coach.${stamp}@example.com`,
        password: 'Coach12345', rol: 'entrenador'
      }
    ];
    for (const u of usuarios) correosCreados.push(u.correo);
    await api('POST', '/api/usuarios', { token: adminToken, body: usuarios[0] });
    await api('POST', '/api/usuarios', { token: adminToken, body: usuarios[1] });

    const recep = await login(usuarios[0].correo, usuarios[0].password);
    const coach = await login(usuarios[1].correo, usuarios[1].password);
    check('Login recepcionista -> 200', recep.status === 200);
    check('Login entrenador -> 200', coach.status === 200);

    // ---------- Crear cliente de prueba ----------
    const creado = await crearCliente(adminToken, stamp, 'a');
    check('Crear cliente de prueba -> 201', creado.status === 201);
    const clienteId = creado.cliente?.id;
    const usuarioId = creado.cliente?.usuarioId;
    check('Cliente tiene usuarioId', typeof usuarioId === 'string');

    await insertarDependientes(clienteId, usuarioId);
    const antes = await contarDependientes(clienteId, usuarioId);
    check(
      'Dependencias insertadas (1 cliente, 1 user, 2 sub, 1 pago, 2 rev)',
      antes.cliente === 1 && antes.usuario === 1 &&
        antes.suscripciones === 2 && antes.solicitudesPago === 1 &&
        antes.revisiones === 2
    );

    // ---------- Autorización ----------
    const idPrueba = clienteId || '507f1f77bcf86cd799439011';
    r = await api('DELETE', `/api/clientes/${idPrueba}`, {
      token: recep.token
    });
    check('Recepcionista no puede eliminar -> 403', r.status === 403);

    r = await api('DELETE', `/api/clientes/${idPrueba}`, {
      token: coach.token
    });
    check('Entrenador no puede eliminar -> 403', r.status === 403);

    if (creado.passwordInicial) {
      const cli = await login(
        `test.hu07.a.${stamp}@example.com`,
        creado.passwordInicial
      );
      check('Login cliente -> 200', cli.status === 200);
      r = await api('DELETE', `/api/clientes/${idPrueba}`, {
        token: cli.token
      });
      check('Cliente no puede eliminar -> 403', r.status === 403);
    }

    // ---------- Validaciones ----------
    r = await api('DELETE', '/api/clientes/no-es-un-id', {
      token: adminToken
    });
    check('ID inválido -> 400', r.status === 400);

    r = await api('DELETE', '/api/clientes/507f1f77bcf86cd799439011', {
      token: adminToken
    });
    check('Cliente inexistente -> 404', r.status === 404);

    // El cliente sigue intacto tras los intentos fallidos
    const trasIntentos = await contarDependientes(clienteId, usuarioId);
    check(
      'Nada se borró con intentos no autorizados',
      trasIntentos.cliente === 1 && trasIntentos.usuario === 1 &&
        trasIntentos.suscripciones === 2 &&
        trasIntentos.solicitudesPago === 1 && trasIntentos.revisiones === 2
    );

    // ---------- Eliminación completa ----------
    r = await api('DELETE', `/api/clientes/${clienteId}`, {
      token: adminToken
    });
    check(
      'Admin elimina cliente -> 200',
      r.status === 200 && r.json?.success === true
    );

    const despues = await contarDependientes(clienteId, usuarioId);
    check(
      'Cliente eliminado de la colección',
      despues.cliente === 0
    );
    check(
      'Cuenta de usuario eliminada',
      despues.usuario === 0
    );
    check(
      'Suscripciones eliminadas',
      despues.suscripciones === 0
    );
    check(
      'Solicitudes de pago eliminadas',
      despues.solicitudesPago === 0
    );
    check(
      'Revisiones físicas eliminadas',
      despues.revisiones === 0
    );

    // El token del cliente eliminado ya no sirve
    if (creado.passwordInicial) {
      const cli2 = await login(
        `test.hu07.a.${stamp}@example.com`,
        creado.passwordInicial
      );
      check('Login de cuenta eliminada -> rechazado', cli2.status !== 200);
    }

    // ---------- Prueba de rollback (fallo a mitad de operación) ----------
    const creado2 = await crearCliente(adminToken, stamp, 'b');
    check('Crear segundo cliente -> 201', creado2.status === 201);
    const clienteId2 = creado2.cliente?.id;
    const usuarioId2 = creado2.cliente?.usuarioId;
    clientesCreados.push(clienteId2);

    await insertarDependientes(clienteId2, usuarioId2);

    // Forzamos un fallo en la primera eliminación dependiente.
    const ProgressReview = require(
      '../src/models/physical_review/physical_review.model'
    );
    const original = ProgressReview.deleteMany;
    ProgressReview.deleteMany = () => {
      throw new Error('Fallo simulado a mitad de la transacción');
    };

    let errorCapturado = null;
    try {
      await ClientService.deleteClient(clienteId2);
    } catch (e) {
      errorCapturado = e;
    } finally {
      ProgressReview.deleteMany = original;
    }

    check('La operación falló como se esperaba', errorCapturado !== null);

    const intacto = await contarDependientes(clienteId2, usuarioId2);
    check(
      'Rollback: cliente sigue existiendo',
      intacto.cliente === 1
    );
    check(
      'Rollback: cuenta sigue existiendo',
      intacto.usuario === 1
    );
    check(
      'Rollback: dependencias siguen existiendo',
      intacto.suscripciones === 2 && intacto.solicitudesPago === 1 &&
        intacto.revisiones === 2
    );

    // Limpieza del segundo cliente (borra todo de nuevo, ahora sin fallo)
    await limpiarCliente(clienteId2, usuarioId2);
    const limpio = await contarDependientes(clienteId2, usuarioId2);
    check(
      'Limpieza post-prueba exitosa',
      limpio.cliente === 0 && limpio.usuario === 0
    );

    console.log(`\n${passed} pasaron, ${failed} fallaron`);
    if (failed > 0) process.exitCode = 1;
  } finally {
    // Limpieza final de usuarios y clientes de prueba
    for (const correo of correosCreados) {
      await db.collection('usuarios').deleteMany({ correo });
    }
    for (const cid of clientesCreados) {
      const c = await db
        .collection('clientes')
        .findOne({ _id: oid(cid) });
      if (c?.usuarioId) {
        await db.collection('usuarios').deleteOne({ _id: c.usuarioId });
      }
      await db.collection('suscripciones').deleteMany({ clienteId: oid(cid) });
      await db.collection('solicitudesPago').deleteMany({ clienteId: oid(cid) });
      await db.collection('revisionesProgreso').deleteMany({ clienteId: oid(cid) });
      await db.collection('clientes').deleteOne({ _id: oid(cid) });
    }
    await mongoose.disconnect();
  }
}

main().catch((e) => {
  console.error('Error fatal:', e);
  process.exit(1);
});
