// Prueba de punta a punta para HU-04, HU-05, HU-06 y las
// correcciones de progreso físico (HU-15/HU-17) y portal.
// Uso:
//   TEST_ADMIN_EMAIL=admin@gimnasio.com TEST_ADMIN_PASSWORD=admin123 npm run test:hu0406
//   node tests/test-hu04-hu06.js admin@gimnasio.com admin123

require('dotenv').config({
  path: require('path').resolve(__dirname, '../.env')
});

const mongoose = require('mongoose');
const User = require('../src/models/user/user.model');
const Client = require('../src/models/client/client.model');
const ProgressReview = require(
  '../src/models/physical_review/physical_review.model'
);

const BASE_URL = process.env.API_URL || 'http://localhost:3000';
const ADMIN_EMAIL = process.env.TEST_ADMIN_EMAIL || process.argv[2];
const ADMIN_PASSWORD = process.env.TEST_ADMIN_PASSWORD || process.argv[3];

let passed = 0;
let failed = 0;
const correosCreados = [];
const codigosCliente = [];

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
  const response = await fetch(`${BASE_URL}${path}`, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {})
    },
    body: body ? JSON.stringify(body) : undefined
  });

  let json = null;
  try {
    json = await response.json();
  } catch (_) {
    // respuesta sin cuerpo JSON
  }

  return { status: response.status, json };
}

async function login(correo, password) {
  const r = await api('POST', '/api/auth/login', {
    body: { correo, password }
  });
  return { status: r.status, token: r.json?.data?.token, json: r.json };
}

async function main() {
  if (!ADMIN_EMAIL || !ADMIN_PASSWORD) {
    console.error(
      'Defina TEST_ADMIN_EMAIL y TEST_ADMIN_PASSWORD (o páselos como argumentos).'
    );
    process.exit(1);
  }

  if (!process.env.MONGODB_URI || !process.env.MONGODB_DB) {
    console.error('Faltan MONGODB_URI o MONGODB_DB en backend/.env');
    process.exit(1);
  }

  await mongoose.connect(process.env.MONGODB_URI, {
    dbName: process.env.MONGODB_DB
  });

  console.log(`\nProbando contra ${BASE_URL}\n`);

  const stamp = Date.now();
  let adminToken;
  let recepcionistaToken;
  let entrenadorToken;
  let clienteToken;
  let clienteId;
  let usuarioResetId;

  try {
    // ===================== Login admin =====================
    const admin = await login(ADMIN_EMAIL, ADMIN_PASSWORD);
    adminToken = admin.token;
    check('Login admin -> 200', admin.status === 200);

    // ===================== Usuarios de prueba =====================
    const recepcionista = {
      nombre: 'Test',
      apellidos: 'Recep',
      correo: `test.hu04.recep.${stamp}@example.com`,
      password: 'Recep12345',
      rol: 'recepcionista'
    };
    const entrenador = {
      nombre: 'Test',
      apellidos: 'Coach',
      correo: `test.hu04.coach.${stamp}@example.com`,
      password: 'Coach12345',
      rol: 'entrenador'
    };
    const aResetear = {
      nombre: 'Test',
      apellidos: 'Reset',
      correo: `test.hu04.reset.${stamp}@example.com`,
      password: 'Reset12345',
      rol: 'entrenador'
    };

    for (const u of [recepcionista, entrenador, aResetear]) {
      const r = await api('POST', '/api/usuarios', {
        token: adminToken,
        body: u
      });
      check(`Crear ${u.rol} de prueba -> 201`, r.status === 201);
      correosCreados.push(u.correo);
      if (u.correo === aResetear.correo) usuarioResetId = r.json?.data?.id;
    }

    recepcionistaToken = (await login(
      recepcionista.correo,
      recepcionista.password
    )).token;
    entrenadorToken = (await login(
      entrenador.correo,
      entrenador.password
    )).token;
    check('Login recepcionista y entrenador -> tokens', !!recepcionistaToken && !!entrenadorToken);

    // ===================== HU-04: estado de cuentas =====================
    let r = await api('PATCH', `/api/usuarios/${usuarioResetId}/estado`, {
      body: { activo: false }
    });
    check('PATCH estado sin token -> 401', r.status === 401);

    r = await api('PATCH', `/api/usuarios/${usuarioResetId}/estado`, {
      token: recepcionistaToken,
      body: { activo: false }
    });
    check('Recepcionista no puede cambiar estado -> 403', r.status === 403);

    // login con cuenta activa primero
    let l = await login(aResetear.correo, aResetear.password);
    check('Cuenta activa puede entrar -> 200', l.status === 200);
    const tokenAntes = l.token;

    r = await api('PATCH', `/api/usuarios/${usuarioResetId}/estado`, {
      token: adminToken,
      body: { activo: false }
    });
    check(
      'Admin desactiva cuenta -> 200',
      r.status === 200 && r.json?.data?.activo === false
    );

    l = await login(aResetear.correo, aResetear.password);
    check(
      'Cuenta desactivada no puede entrar -> 403',
      l.status === 403
    );

    r = await api('GET', '/api/auth/me', { token: tokenAntes });
    check(
      'Token de cuenta desactivada -> 401 inmediato',
      r.status === 401
    );

    // admin no puede desactivarse a sí mismo
    const adminPerfil = await api('GET', '/api/auth/me', {
      token: adminToken
    });
    const adminId = adminPerfil.json?.data?.id;
    r = await api('PATCH', `/api/usuarios/${adminId}/estado`, {
      token: adminToken,
      body: { activo: false }
    });
    check('Admin no puede desactivarse a sí mismo -> 400', r.status === 400);

    // reactivar
    r = await api('PATCH', `/api/usuarios/${usuarioResetId}/estado`, {
      token: adminToken,
      body: { activo: true }
    });
    check(
      'Admin reactiva cuenta -> 200',
      r.status === 200 && r.json?.data?.activo === true
    );

    l = await login(aResetear.correo, aResetear.password);
    check('Cuenta reactivada puede entrar -> 200', l.status === 200);

    // validaciones
    r = await api('PATCH', `/api/usuarios/${usuarioResetId}/estado`, {
      token: adminToken,
      body: { activo: 'quizás' }
    });
    check('Estado no booleano -> 400', r.status === 400);

    r = await api('PATCH', '/api/usuarios/000000000000000000000000/estado', {
      token: adminToken,
      body: { activo: false }
    });
    check('Usuario inexistente -> 404', r.status === 404);

    // ===================== HU-04: restablecer contraseña =====================
    r = await api('POST', `/api/usuarios/${usuarioResetId}/restablecer-password`, {
      token: recepcionistaToken,
      body: {}
    });
    check('Recepcionista no puede restablecer -> 403', r.status === 403);

    r = await api('POST', `/api/usuarios/${usuarioResetId}/restablecer-password`, {
      token: adminToken,
      body: { password: 'nuevaClave99' }
    });
    check(
      'Restablecer con contraseña escrita -> 200',
      r.status === 200 && r.json?.data?.passwordTemporal == null
    );

    l = await login(aResetear.correo, 'nuevaClave99');
    check('Login con contraseña restablecida -> 200', l.status === 200);

    l = await login(aResetear.correo, aResetear.password);
    check(
      'Login con contraseña anterior -> 401',
      l.status === 401 || l.status === 403
    );

    r = await api('POST', `/api/usuarios/${usuarioResetId}/restablecer-password`, {
      token: adminToken,
      body: { password: '123' }
    });
    check('Contraseña corta al restablecer -> 400', r.status === 400);

    r = await api('POST', `/api/usuarios/${usuarioResetId}/restablecer-password`, {
      token: adminToken,
      body: { password: 'nuevaClave99' }
    });
    check('Repetir la misma contraseña -> 400', r.status === 400);

    r = await api('POST', `/api/usuarios/${usuarioResetId}/restablecer-password`, {
      token: adminToken,
      body: {}
    });
    const temporal = r.json?.data?.passwordTemporal;
    check(
      'Vacío genera contraseña temporal de 12 chars',
      r.status === 200 && typeof temporal === 'string' && temporal.length === 12
    );
    if (temporal) {
      l = await login(aResetear.correo, temporal);
      check('Login con contraseña temporal -> 200', l.status === 200);
    }

    // ===================== HU-05: registro de clientes =====================
    const cliente = {
      nombre: 'Test',
      apellidos: `Cliente${stamp}`,
      correo: `test.hu05.${stamp}@example.com`,
      fechaNacimiento: '1995-05-20',
      telefono: '8888-1234',
      objetivos: 'Bajar de peso'
    };

    r = await api('POST', '/api/clientes', {
      token: entrenadorToken,
      body: cliente
    });
    check('Entrenador no puede registrar clientes -> 403', r.status === 403);

    r = await api('POST', '/api/clientes', {
      token: recepcionistaToken,
      body: cliente
    });
    check(
      'Recepcionista registra cliente -> 201',
      r.status === 201 && r.json?.success === true
    );

    const creado = r.json?.data;
    clienteId = creado?.cliente?.id;
    const codigoCliente = creado?.cliente?.codigoCliente;
    const passwordInicial = creado?.passwordInicial;

    // La cuenta de usuario vinculada al cliente también debe limpiarse
    if (cliente?.correo) correosCreados.push(cliente.correo);

    check(
      'Código de cliente de 8 dígitos',
      typeof codigoCliente === 'string' && /^\d{8}$/.test(codigoCliente)
    );
    if (codigoCliente) codigosCliente.push(codigoCliente);
    check(
      'Se devuelve contraseña inicial generada',
      typeof passwordInicial === 'string' && passwordInicial.length >= 8
    );

    r = await api('POST', '/api/clientes', {
      token: recepcionistaToken,
      body: cliente
    });
    check('Correo de cliente duplicado -> 409', r.status === 409);

    r = await api('POST', '/api/clientes', {
      token: recepcionistaToken,
      body: { ...cliente, correo: `test.hu05b.${stamp}@example.com`, fechaNacimiento: '2999-01-01' }
    });
    check('Fecha de nacimiento futura -> 400', r.status === 400);

    r = await api('POST', '/api/clientes', {
      token: recepcionistaToken,
      body: { nombre: 'SoloNombre' }
    });
    check('Cliente sin campos obligatorios -> 400', r.status === 400);

    if (passwordInicial && clienteId) {
      const lc = await login(cliente.correo, passwordInicial);
      clienteToken = lc.token;
      check('Cliente entra con contraseña inicial -> 200', lc.status === 200);
      check(
        'Rol del cliente es "cliente"',
        lc.json?.data?.user?.rol === 'cliente'
      );
    }

    // ===================== HU-06: búsqueda de clientes =====================
    r = await api('GET', '/api/clientes', { token: recepcionistaToken });
    check('GET /api/clientes como recepcionista -> 200', r.status === 200);

    r = await api('GET', `/api/clientes?buscar=${stamp}`, {
      token: recepcionistaToken
    });
    // el correo lleva el stamp pero la búsqueda es por nombre/código;
    // buscar por apellidos únicos
    r = await api(
      'GET',
      `/api/clientes?buscar=${encodeURIComponent(`Cliente${stamp}`)}`,
      { token: recepcionistaToken }
    );
    check(
      'Buscar por apellido -> encuentra al cliente',
      r.status === 200 &&
        (r.json?.data || []).some((c) => c.id === clienteId)
    );

    r = await api('GET', `/api/clientes?buscar=${codigoCliente}`, {
      token: recepcionistaToken
    });
    check(
      'Buscar por código exacto -> encuentra al cliente',
      r.status === 200 &&
        (r.json?.data || []).some((c) => c.id === clienteId)
    );

    r = await api('GET', `/api/clientes?buscar=${codigoCliente?.slice(0, 4)}`, {
      token: recepcionistaToken
    });
    check(
      'Buscar por prefijo de código -> encuentra al cliente',
      r.status === 200 &&
        (r.json?.data || []).some((c) => c.id === clienteId)
    );

    r = await api('GET', '/api/clientes?buscar=zzzzinexistente', {
      token: recepcionistaToken
    });
    check(
      'Búsqueda sin resultados -> []',
      r.status === 200 && Array.isArray(r.json?.data) && r.json.data.length === 0
    );

    r = await api('GET', `/api/clientes/${clienteId}`, {
      token: recepcionistaToken
    });
    check(
      'GET /api/clientes/:id detalle -> 200',
      r.status === 200 && r.json?.data?.id === clienteId
    );

    r = await api('PUT', `/api/clientes/${clienteId}`, {
      token: recepcionistaToken,
      body: { telefono: '7777-9999', objetivos: 'Ganar masa muscular' }
    });
    check(
      'PUT /api/clientes/:id actualiza -> 200',
      r.status === 200 && r.json?.data?.telefono === '7777-9999'
    );

    r = await api('GET', '/api/clientes', { token: entrenadorToken });
    check('Entrenador no puede listar clientes -> 403', r.status === 403);

    // ===================== HU-15/17: correcciones de progreso =====================
    // 1) Listado completo sin parámetro buscar
    r = await api('GET', '/api/progreso/clientes', {
      token: entrenadorToken
    });
    check(
      'GET /progreso/clientes sin buscar lista todos -> 200',
      r.status === 200 && Array.isArray(r.json?.data)
    );

    // 2) Entrenador SÍ puede ver historial del cliente (fix de rutas)
    r = await api('GET', `/api/clientes/${clienteId}/progreso`, {
      token: entrenadorToken
    });
    check(
      'Entrenador ve historial del cliente -> 200',
      r.status === 200 &&
        (r.json?.data?.cliente?._id === clienteId ||
          r.json?.data?.cliente?.id === clienteId)
    );

    // 3) Crear revisión a cliente ACTIVO -> 201
    r = await api('POST', `/api/clientes/${clienteId}/progreso`, {
      token: entrenadorToken,
      body: { peso: 70.5, altura: 175, observaciones: 'primera revisión' }
    });
    const revisionId = r.json?.data?._id;
    check('Crear revisión a cliente activo -> 201', r.status === 201);

    // 4) Segunda revisión parcial -> gráfica con series
    r = await api('POST', `/api/clientes/${clienteId}/progreso`, {
      token: entrenadorToken,
      body: { peso: 69.8 }
    });
    check('Revisión parcial (solo peso) -> 201', r.status === 201);

    r = await api('GET', `/api/clientes/${clienteId}/progreso/grafica`, {
      token: entrenadorToken
    });
    check(
      'Gráfica del cliente -> 200 con series',
      r.status === 200 &&
        (r.json?.data?.series || []).length > 0
    );

    // 5) Cliente solo ve lo suyo
    if (clienteToken) {
      r = await api('GET', `/api/clientes/${clienteId}/progreso`, {
        token: clienteToken
      });
      check('Cliente ve su propio historial -> 200', r.status === 200);

      r = await api('POST', `/api/clientes/${clienteId}/progreso`, {
        token: clienteToken,
        body: { peso: 80 }
      });
      check('Cliente NO puede crear revisión -> 403', r.status === 403);
    }

    // 6) Cliente inactivo NO puede recibir revisiones nuevas
    r = await api('PUT', `/api/clientes/${clienteId}`, {
      token: adminToken,
      body: { estado: 'inactivo' }
    });
    check('Desactivar cliente -> 200', r.status === 200);

    r = await api('POST', `/api/clientes/${clienteId}/progreso`, {
      token: entrenadorToken,
      body: { peso: 70 }
    });
    check(
      'Revisión a cliente inactivo -> 400',
      r.status === 400 &&
        /inactivo/i.test(r.json?.message || '')
    );

    // 7) Portal: la ruta renombrada responde (no la intercepta /api/clientes)
    r = await api('GET', `/api/portal/clientes/${clienteId}`, {
      token: adminToken
    });
    check(
      'Portal perfil del cliente -> 200 (ruta /portal/clientes)',
      r.status === 200
    );

    r = await api('GET', `/api/portal/clientes/${clienteId}/suscripciones`, {
      token: adminToken
    });
    check('Portal suscripciones -> responde (no 404 de ruta)', r.status !== 404 || r.json?.message !== 'Ruta no encontrada');
  } finally {
    // ===================== Limpieza =====================
    try {
      const clientes = await Client.find({
        codigoCliente: { $in: codigosCliente }
      }).select('_id').lean();
      const ids = clientes.map((c) => c._id);
      if (ids.length) {
        await ProgressReview.deleteMany({ clienteId: { $in: ids } });
        const db = mongoose.connection.db;
        await db.collection('suscripciones').deleteMany({ clienteId: { $in: ids } });
        await db.collection('solicitudesPago').deleteMany({ clienteId: { $in: ids } });
        await Client.deleteMany({ _id: { $in: ids } });
      }
      await User.deleteMany({ correo: { $in: correosCreados } });
      console.log('\nLimpieza: datos de prueba eliminados.');
    } catch (e) {
      console.log('Error en limpieza:', e.message);
    }
    await mongoose.disconnect();
  }

  console.log(`\nResultado: ${passed} pasaron, ${failed} fallaron.\n`);
  process.exitCode = failed > 0 ? 1 : 0;
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
