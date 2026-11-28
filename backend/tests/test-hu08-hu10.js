// Prueba de punta a punta para HU-08 (pagos presenciales y membresías)
// y HU-10 (gestión de planes).
// Uso:
//   TEST_ADMIN_EMAIL=admin@gimnasio.com TEST_ADMIN_PASSWORD=admin123 npm run test:hu0810
//   node tests/test-hu08-hu10.js admin@gimnasio.com admin123

require('dotenv').config({
  path: require('path').resolve(__dirname, '../.env')
});

const mongoose = require('mongoose');
const MembershipService = require(
  '../src/services/membership/membership.service'
);
const ComprobanteStorage = require(
  '../src/services/portal/comprobante.storage'
);

const BASE_URL = process.env.API_URL || 'http://localhost:3000';
const ADMIN_EMAIL = process.env.TEST_ADMIN_EMAIL || process.argv[2];
const ADMIN_PASSWORD = process.env.TEST_ADMIN_PASSWORD || process.argv[3];

let passed = 0;
let failed = 0;
const correosCreados = [];
const planesCreados = [];
const suscripcionesCreadas = [];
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

// PNG mínimo válido de 1x1 (cabecera + IHDR + IDAT + IEND)
function pngMinimo() {
  // Buffer PNG 1x1 transparente estándar
  return Buffer.from(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
    'base64'
  );
}

async function crearCliente(token, stamp, sufijo) {
  const correo = `test.hu08.${sufijo}.${stamp}@example.com`;
  correosCreados.push(correo);
  const r = await api('POST', '/api/clientes', {
    token,
    body: {
      nombre: 'Test',
      apellidos: `Hu08${sufijo}`,
      correo,
      fechaNacimiento: '1995-05-20',
      telefono: '8888-0000',
      objetivos: 'Prueba HU-08'
    }
  });
  if (r.status === 201) {
    const c = r.json?.data?.cliente;
    if (c?.id) clientesCreados.push(c.id);
    return { status: r.status, cliente: c, passwordInicial: r.json?.data?.passwordInicial };
  }
  return { status: r.status, json: r.json };
}

async function limpiarSuscripciones() {
  const db = mongoose.connection.db;
  const ids = suscripcionesCreadas.map(oid);
  if (ids.length === 0) return;
  const subs = await db
    .collection('suscripciones')
    .find({ _id: { $in: ids } })
    .project({ comprobanteUrl: 1 })
    .toArray();
  for (const s of subs) {
    if (s.comprobanteUrl) {
      await ComprobanteStorage.eliminar(s.comprobanteUrl);
    }
  }
  await db.collection('suscripciones').deleteMany({ _id: { $in: ids } });
}

async function main() {
  if (!ADMIN_EMAIL || !ADMIN_PASSWORD) {
    console.error('Uso: node tests/test-hu08-hu10.js <admin_email> <admin_password>');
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

    // ===================== AUTENTICACIÓN =====================
    const admin = await login(ADMIN_EMAIL, ADMIN_PASSWORD);
    check('Login administrador -> 200', admin.status === 200);
    const adminToken = admin.token;

    const usuarios = [
      {
        nombre: 'Test', apellidos: 'Recep08',
        correo: `test.hu08.recep.${stamp}@example.com`,
        password: 'Recep12345', rol: 'recepcionista'
      },
      {
        nombre: 'Test', apellidos: 'Coach08',
        correo: `test.hu08.coach.${stamp}@example.com`,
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

    // ===================== HU-10: PLANES =====================
    let r = await api('GET', '/api/planes');
    check('GET /api/planes sin token -> 401', r.status === 401);

    r = await api('GET', '/api/planes', { token: coach.token });
    check('Entrenador no ve planes -> 403', r.status === 403);

    r = await api('GET', '/api/planes', { token: recep.token });
    check('Recepcionista ve planes -> 200', r.status === 200);

    r = await api('POST', '/api/planes', {
      token: recep.token,
      body: { nombre: 'No', duracionMeses: 1, precio: '1000' }
    });
    check('Recepcionista no crea planes -> 403', r.status === 403);

    r = await api('POST', '/api/planes', {
      token: adminToken,
      body: {
        nombre: `Plan Test ${stamp}`,
        descripcion: 'Plan de prueba HU-10',
        duracionMeses: 1,
        precio: '12500.50'
      }
    });
    check('Admin crea plan -> 201', r.status === 201);
    const plan1 = r.json?.data;
    if (plan1?.id) planesCreados.push(plan1.id);
    check(
      'Precio guardado como decimal string',
      plan1?.precio === '12500.50' || plan1?.precio === '12500.5'
    );

    r = await api('POST', '/api/planes', {
      token: adminToken,
      body: { nombre: 'Plan Trimestral', duracionMeses: 0, precio: '30000' }
    });
    check('Duración 0 -> 400', r.status === 400);

    r = await api('POST', '/api/planes', {
      token: adminToken,
      body: { nombre: 'Plan Barato', duracionMeses: 1, precio: '-5' }
    });
    check('Precio negativo -> 400', r.status === 400);

    r = await api('POST', '/api/planes', {
      token: adminToken,
      body: { nombre: 'Plan Semestral', duracionMeses: 6, precio: '70000' }
    });
    check('Admin crea plan 6 meses -> 201', r.status === 201);
    const plan6 = r.json?.data;
    if (plan6?.id) planesCreados.push(plan6.id);

    r = await api('PUT', `/api/planes/${plan1.id}`, {
      token: adminToken,
      body: { precio: '13500.75', activo: false }
    });
    check('Admin actualiza precio y desactiva -> 200',
      r.status === 200 && r.json?.data?.precio != null);

    r = await api('PUT', `/api/planes/${plan1.id}`, {
      token: recep.token,
      body: { precio: '1' }
    });
    check('Recepcionista no edita planes -> 403', r.status === 403);

    // Plan desactivado no se puede usar para pagos
    const creadoPre = await crearCliente(adminToken, stamp, 'pre');
    const cidPre = creadoPre.cliente?.id;
    const uidPre = creadoPre.cliente?.usuarioId;

    r = await api('POST', '/api/suscripciones', {
      token: recep.token,
      body: {
        clienteId: cidPre,
        planId: plan1.id,
        metodoPago: 'efectivo'
      }
    });
    check('Plan inactivo no acepta pagos -> 400', r.status === 400);

    // ===================== HU-08: PAGOS Y MEMBRESÍAS =====================
    const creado = await crearCliente(adminToken, stamp, 'a');
    check('Crear cliente -> 201', creado.status === 201);
    const clienteId = creado.cliente?.id;
    const usuarioId = creado.cliente?.usuarioId;

    // --- Pago en efectivo ---
    r = await api('POST', '/api/suscripciones', {
      token: recep.token,
      body: {
        clienteId,
        planId: plan6.id,
        metodoPago: 'efectivo'
      }
    });
    check('Recepcionista registra pago efectivo -> 201', r.status === 201);
    const sub1 = r.json?.data?.suscripcion;
    if (sub1?.id) suscripcionesCreadas.push(sub1.id);
    check(
      'Comprobante interno generado (CI-...)',
      typeof sub1?.numeroComprobante === 'string' &&
        sub1.numeroComprobante.startsWith('CI-')
    );
    check(
      'Monto = precio del plan (70000)',
      Number(sub1?.montoPagado) === 70000
    );
    check(
      'estadoPago confirmado',
      sub1?.estadoPago === 'confirmado'
    );
    const venc1 = new Date(sub1?.fechaVencimiento);
    const hoy = new Date();
    const diffDias = Math.round(
      (venc1 - hoy) / (24 * 60 * 60 * 1000)
    );
    check(
      'Vencimiento ~6 meses desde hoy (±5 días)',
      diffDias > 175 && diffDias < 190,
      `dias=${diffDias}`
    );

    // Membresía vigente tras el pago
    r = await api('GET', `/api/clientes/${clienteId}/suscripciones`, {
      token: recep.token
    });
    check('GET suscripciones -> 200', r.status === 200);
    check(
      'Membresía vigente tras pago',
      r.json?.data?.membresia?.vigente === true &&
        r.json?.data?.membresia?.estado === 'vigente'
    );
    check(
      'Historial tiene 1 suscripción',
      r.json?.data?.suscripciones?.length === 1
    );

    // Entrenador no puede registrar pagos
    r = await api('POST', '/api/suscripciones', {
      token: coach.token,
      body: {
        clienteId,
        planId: plan6.id,
        metodoPago: 'efectivo'
      }
    });
    check('Entrenador no registra pagos -> 403', r.status === 403);

    // Método inválido
    r = await api('POST', '/api/suscripciones', {
      token: adminToken,
      body: {
        clienteId,
        planId: plan6.id,
        metodoPago: 'tarjeta'
      }
    });
    check('Método tarjeta no permitido presencial -> 400',
      r.status === 400);

    // --- Renovación anticipada: conserva tiempo restante ---
    r = await api('POST', '/api/suscripciones/renovar', {
      token: recep.token,
      body: {
        clienteId,
        planId: plan6.id,
        metodoPago: 'transferencia',
        monto: '65000.00'
      }
    });
    check('Renovación anticipada -> 201', r.status === 201);
    const sub2 = r.json?.data?.suscripcion;
    if (sub2?.id) suscripcionesCreadas.push(sub2.id);
    check(
      'Monto manual respetado (65000)',
      Number(sub2?.montoPagado) === 65000
    );
    // La nueva suscripción debe empezar donde termina la anterior
    const ini2 = new Date(sub2?.fechaInicio).getTime();
    const venc1ms = new Date(sub1?.fechaVencimiento).getTime();
    check(
      'Renovación anticipada inicia al vencimiento anterior',
      Math.abs(ini2 - venc1ms) < 24 * 60 * 60 * 1000
    );
    // Y vence ~6 meses después de ese inicio
    const venc2 = new Date(sub2?.fechaVencimiento).getTime();
    const esperado2 = venc1ms + 183 * 24 * 60 * 60 * 1000;
    check(
      'Vencimiento renovado ~6 meses después',
      Math.abs(venc2 - esperado2) < 10 * 24 * 60 * 60 * 1000
    );

    // --- SINPE sin comprobante -> 400; con comprobante -> 201 ---
    r = await api('POST', '/api/suscripciones', {
      token: recep.token,
      body: {
        clienteId,
        planId: plan6.id,
        metodoPago: 'sinpe'
      }
    });
    check('SINPE sin comprobante -> 400', r.status === 400);

    // multipart con PNG real (sube a Cloudinary)
    const form = new FormData();
    form.append('clienteId', clienteId);
    form.append('planId', plan6.id);
    form.append('metodoPago', 'sinpe');
    form.append(
      'comprobante',
      new Blob([pngMinimo()], { type: 'image/png' }),
      'comp.png'
    );
    const rSub = await fetch(`${BASE_URL}/api/suscripciones`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${recep.token}` },
      body: form
    });
    const j2 = await rSub.json();
    check('SINPE con comprobante -> 201', rSub.status === 201);
    const sub3 = j2?.data?.suscripcion;
    if (sub3?.id) suscripcionesCreadas.push(sub3.id);
    check(
      'Comprobante SINPE guardado (tieneComprobante)',
      sub3?.tieneComprobante === true &&
        typeof sub3?.comprobante?.url === 'string'
    );

    // --- GET pagos ---
    r = await api('GET', `/api/clientes/${clienteId}/pagos`, {
      token: adminToken
    });
    check('GET pagos -> 200 con lista', r.status === 200 &&
      Array.isArray(r.json?.data) && r.json.data.length >= 3);

    // ===================== MEMBRESÍA VENCIDA =====================
    // Insertar suscripción vencida directamente y verificar que la
    // nueva membresía empieza hoy.
    const cidVenc = creadoPre.cliente?.id;
    const uidVenc = creadoPre.cliente?.usuarioId;
    const ayer = new Date(Date.now() - 40 * 86400000);
    const subVencida = await db.collection('suscripciones').insertOne({
      clienteId: oid(cidVenc),
      planId: oid(plan6.id),
      fechaInicio: ayer,
      fechaVencimiento: new Date(Date.now() - 10 * 86400000),
      fechaPago: ayer,
      montoPagado: mongoose.Types.Decimal128.fromString('70000'),
      metodoPago: 'efectivo',
      estadoPago: 'confirmado'
    });
    suscripcionesCreadas.push(subVencida.insertedId.toString());

    r = await api('POST', '/api/suscripciones', {
      token: adminToken,
      body: {
        clienteId: cidVenc,
        planId: plan6.id,
        metodoPago: 'efectivo'
      }
    });
    check('Pago con membresía vencida -> 201', r.status === 201);
    const subV = r.json?.data?.suscripcion;
    if (subV?.id) suscripcionesCreadas.push(subV.id);
    const iniV = new Date(subV?.fechaInicio);
    // "Hoy" es el día de Costa Rica, no el de UTC
    const [aCr, mCr, dCr] = new Intl.DateTimeFormat('en-CA', {
      timeZone: 'America/Costa_Rica'
    }).format(new Date()).split('-').map(Number);
    const hoyUtc = new Date(Date.UTC(aCr, mCr - 1, dCr));
    const iniVDia = new Date(iniV);
    iniVDia.setUTCHours(0, 0, 0, 0);
    check(
      'Membresía vencida: nueva inicia hoy',
      Math.abs(iniVDia.getTime() - hoyUtc.getTime()) < 86400000
    );

    // ===================== CÁLCULO DE FECHAS (fin de mes) =====================
    const sumar = MembershipService.sumarMesesCalendario;
    const d31 = new Date(Date.UTC(2026, 0, 31)); // 31-ene
    const r1 = sumar(d31, 1);
    check(
      '31-ene + 1 mes -> 28-feb (sin desborde)',
      r1.getUTCMonth() === 1 && r1.getUTCDate() === 28,
      `resultado=${r1.toISOString()}`
    );
    const r2 = sumar(d31, 2);
    check(
      '31-ene + 2 meses -> 31-mar',
      r2.getUTCMonth() === 2 && r2.getUTCDate() === 31
    );
    const d30nov = new Date(Date.UTC(2026, 10, 30)); // 30-nov
    const r3 = sumar(d30nov, 3);
    check(
      '30-nov + 3 meses -> 28-feb',
      r3.getUTCMonth() === 1 && r3.getUTCDate() === 28,
      `resultado=${r3.toISOString()}`
    );

    // ===================== REACTIVACIÓN DE CLIENTE INACTIVO =====================
    const creadoInactivo = await crearCliente(adminToken, stamp, 'inactivo');
    check('Crear cliente inactivo -> 201', creadoInactivo.status === 201);
    const cidInactivo = creadoInactivo.cliente?.id;

    r = await api('PUT', `/api/clientes/${cidInactivo}`, {
      token: adminToken,
      body: { estado: 'inactivo' }
    });
    check('Marcar cliente inactivo -> 200', r.status === 200);

    r = await api('GET', `/api/clientes/${cidInactivo}`, {
      token: adminToken
    });
    check(
      'Cliente quedó inactivo',
      r.json?.data?.estado === 'inactivo' ||
        r.json?.data?.cliente?.estado === 'inactivo'
    );

    r = await api('POST', '/api/suscripciones', {
      token: recep.token,
      body: {
        clienteId: cidInactivo,
        planId: plan6.id,
        metodoPago: 'efectivo'
      }
    });
    check('Pago a cliente inactivo -> 201', r.status === 201);
    const subInactiva = r.json?.data?.suscripcion;
    if (subInactiva?.id) suscripcionesCreadas.push(subInactiva.id);

    r = await api('GET', `/api/clientes/${cidInactivo}`, {
      token: adminToken
    });
    const estadoCliente =
      r.json?.data?.estado ?? r.json?.data?.cliente?.estado;
    check(
      'Pago confirmado reactiva al cliente -> activo',
      estadoCliente === 'activo',
      `estado=${estadoCliente}`
    );

    // ===================== VALIDACIONES =====================
    r = await api('POST', '/api/suscripciones', {
      token: adminToken,
      body: { clienteId: 'no-id', planId: plan6.id, metodoPago: 'efectivo' }
    });
    check('clienteId inválido -> 400', r.status === 400);

    r = await api('GET', '/api/clientes/507f1f77bcf86cd799439011/suscripciones', {
      token: adminToken
    });
    check('Cliente inexistente -> 404', r.status === 404);

    console.log(`\n${passed} pasaron, ${failed} fallaron`);
    if (failed > 0) process.exitCode = 1;
  } finally {
    // Limpieza
    await limpiarSuscripciones();
    for (const cid of clientesCreados) {
      const c = await db
        .collection('clientes')
        .findOne({ _id: oid(cid) });
      if (c?.usuarioId) {
        await db.collection('usuarios').deleteOne({ _id: c.usuarioId });
      }
      await db.collection('suscripciones').deleteMany({ clienteId: oid(cid) });
      await db.collection('solicitudesPago').deleteMany({ clienteId: oid(cid) });
      await db.collection('clientes').deleteOne({ _id: oid(cid) });
    }
    for (const pid of planesCreados) {
      await db.collection('planes').deleteOne({ _id: oid(pid) });
    }
    for (const correo of correosCreados) {
      await db.collection('usuarios').deleteMany({ correo });
    }
    await mongoose.disconnect();
  }
}

main().catch((e) => {
  console.error('Error fatal:', e);
  process.exit(1);
});
