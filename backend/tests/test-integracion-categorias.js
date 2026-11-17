// Prueba de integración: autenticación y roles (HU-02/HU-03)
// aplicados al módulo de categorías de inventario del compañero.
// Uso:
//   TEST_ADMIN_EMAIL=admin@gimnasio.com TEST_ADMIN_PASSWORD=admin123 node tests/test-integracion-categorias.js
//   node tests/test-integracion-categorias.js admin@gimnasio.com admin123

require('dotenv').config({
  path: require('path').resolve(__dirname, '../.env')
});

const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const User = require('../src/models/user/user.model');
const ProductCategory = require(
  '../src/models/product_category/product_category.model'
);

const BASE_URL = process.env.API_URL || 'http://localhost:3000';
const ADMIN_EMAIL = process.env.TEST_ADMIN_EMAIL || process.argv[2];
const ADMIN_PASSWORD = process.env.TEST_ADMIN_PASSWORD || process.argv[3];

let passed = 0;
let failed = 0;
const correosCreados = [];
const categoriasCreadas = [];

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
  return r.json?.data?.token || null;
}

async function crearEmpleado(token, datos) {
  const r = await api('POST', '/api/usuarios', { token, body: datos });
  if (r.status === 201) correosCreados.push(datos.correo);
  return r.status;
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

  console.log(`\nIntegración auth + categorías contra ${BASE_URL}\n`);

  try {
    // ===================== Login admin =====================
    const adminToken = await login(ADMIN_EMAIL, ADMIN_PASSWORD);
    check('Login de administrador -> token', typeof adminToken === 'string');
    if (!adminToken) throw new Error('No se pudo iniciar sesión como admin.');

    // ===================== /api/categorias sin autenticación =====================
    let r = await api('GET', '/api/categorias');
    check('GET /api/categorias sin token -> 401', r.status === 401);

    r = await api('POST', '/api/categorias', {
      body: { nombre: 'Silla', descripcion: 'Prueba' }
    });
    check('POST /api/categorias sin token -> 401', r.status === 401);

    r = await api('GET', '/api/categorias', { token: 'token.inventado.xyz' });
    check('GET /api/categorias con token inválido -> 401', r.status === 401);

    // ===================== Acceso con administrador =====================
    r = await api('GET', '/api/categorias', { token: adminToken });
    check('GET /api/categorias como admin -> 200', r.status === 200);

    const stamp = Date.now();
    const categoria = {
      nombre: `TEST_INTEGRACION_${stamp}`,
      descripcion: 'Categoría de prueba de integración'
    };

    r = await api('POST', '/api/categorias', {
      token: adminToken,
      body: categoria
    });
    const categoriaId = r.json?.data?._id || r.json?.data?.id;
    check(
      'POST /api/categorias como admin -> 201',
      r.status === 201 && r.json?.success === true,
      JSON.stringify(r.json)
    );
    if (categoriaId) categoriasCreadas.push(categoriaId);

    // ===================== Recepcionista (products.manage) =====================
    const recepcionista = {
      nombre: 'Test',
      apellidos: 'Recepcion',
      correo: `test.recepcion.${stamp}@example.com`,
      password: 'Recepcion123',
      rol: 'recepcionista'
    };

    const creado = await crearEmpleado(adminToken, recepcionista);
    check('Crear recepcionista para la prueba -> 201', creado === 201);

    const recepcionToken = await login(
      recepcionista.correo,
      recepcionista.password
    );
    check('Login de recepcionista -> token', typeof recepcionToken === 'string');

    r = await api('GET', '/api/categorias', { token: recepcionToken });
    check('Recepcionista puede GET /api/categorias -> 200', r.status === 200);

    r = await api('POST', '/api/categorias', {
      token: recepcionToken,
      body: { nombre: `TEST_RECEPCION_${stamp}`, descripcion: 'Prueba' }
    });
    const recepcionCatId = r.json?.data?._id || r.json?.data?.id;
    check('Recepcionista puede POST /api/categorias -> 201', r.status === 201);
    if (recepcionCatId) categoriasCreadas.push(recepcionCatId);

    // ===================== Entrenador (sin products.manage) =====================
    const entrenador = {
      nombre: 'Test',
      apellidos: 'Entrena',
      correo: `test.entrena.${stamp}@example.com`,
      password: 'Entrena1234',
      rol: 'entrenador'
    };

    const creadoEntrenador = await crearEmpleado(adminToken, entrenador);
    check('Crear entrenador para la prueba -> 201', creadoEntrenador === 201);

    const entrenadorToken = await login(
      entrenador.correo,
      entrenador.password
    );

    r = await api('GET', '/api/categorias', { token: entrenadorToken });
    check('Entrenador NO puede GET /api/categorias -> 403', r.status === 403);

    r = await api('POST', '/api/categorias', {
      token: entrenadorToken,
      body: { nombre: 'NoDebe', descripcion: 'Prueba' }
    });
    check('Entrenador NO puede POST /api/categorias -> 403', r.status === 403);

    // ===================== Cliente (rol más restringido) =====================
    const clienteCorreo = `test.cliente.cat.${stamp}@example.com`;
    await User.create({
      nombre: 'Test',
      apellidos: 'ClienteCat',
      correo: clienteCorreo,
      rol: 'cliente',
      activo: true,
      passwordHash: await bcrypt.hash('Cliente12345', 12),
      fechaActivacion: new Date()
    });
    correosCreados.push(clienteCorreo);

    const clienteToken = await login(clienteCorreo, 'Cliente12345');
    check('Login de cliente -> token', typeof clienteToken === 'string');

    r = await api('GET', '/api/categorias', { token: clienteToken });
    check('Cliente NO puede GET /api/categorias -> 403', r.status === 403);

    r = await api('DELETE', `/api/categorias/${categoriaId}`, {
      token: clienteToken
    });
    check('Cliente NO puede DELETE /api/categorias -> 403', r.status === 403);

    // ===================== Token invalidado por logout =====================
    await api('POST', '/api/auth/logout', { token: recepcionToken });
    r = await api('GET', '/api/categorias', { token: recepcionToken });
    check(
      'Token de recepcionista tras logout -> 401 en /api/categorias',
      r.status === 401
    );

    // ===================== Limpieza de categorías =====================
    for (const id of categoriasCreadas) {
      const del = await api('DELETE', `/api/categorias/${id}`, {
        token: adminToken
      });
      check(`DELETE /api/categorias/${id} (limpieza)`, del.status === 200);
    }

    const restantes = await ProductCategory.countDocuments({
      _id: { $in: categoriasCreadas }
    });
    check('No quedan categorías de prueba en MongoDB', restantes === 0);
  } finally {
    if (correosCreados.length > 0) {
      await User.deleteMany({ correo: { $in: correosCreados } });
      console.log('\nLimpieza: usuarios de prueba eliminados.');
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
