// Prueba de punta a punta para HU-01, HU-02 y HU-03.
// Uso:
//   TEST_ADMIN_EMAIL=admin@gimnasio.com TEST_ADMIN_PASSWORD=admin123 npm run test:e2e
//   node tests/test-hu01-hu03.js admin@gimnasio.com admin123

require('dotenv').config({
  path: require('path').resolve(__dirname, '../.env')
});

const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const User = require('../src/models/user/user.model');

const BASE_URL = process.env.API_URL || 'http://localhost:3000';
const ADMIN_EMAIL = process.env.TEST_ADMIN_EMAIL || process.argv[2];
const ADMIN_PASSWORD = process.env.TEST_ADMIN_PASSWORD || process.argv[3];

let passed = 0;
let failed = 0;
const correosCreados = [];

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

  try {
    // ===================== Base =====================
    let r = await api('GET', '/api/health');
    check('API responde en /api/health', r.status === 200);

    // ===================== HU-02: login =====================
    r = await api('POST', '/api/auth/login', {
      body: { correo: ADMIN_EMAIL, password: 'clave-incorrecta-123' }
    });
    check(
      'Login con contraseña incorrecta -> 401',
      r.status === 401 && r.json?.success === false
    );

    r = await api('POST', '/api/auth/login', {
      body: {
        correo: `noexiste.${Date.now()}@example.com`,
        password: 'cualquiera123'
      }
    });
    check(
      'Login con correo inexistente -> 401 (mismo mensaje)',
      r.status === 401 && r.json?.success === false
    );

    r = await api('POST', '/api/auth/login', {
      body: { correo: ADMIN_EMAIL }
    });
    check('Login sin contraseña -> 400', r.status === 400);

    r = await api('GET', '/api/auth/me', { token: 'token.inventado.xyz' });
    check('Token inválido en /me -> 401', r.status === 401);

    r = await api('POST', '/api/auth/login', {
      body: { correo: ADMIN_EMAIL, password: ADMIN_PASSWORD }
    });
    const adminToken = r.json?.data?.token;
    check(
      'Login de administrador -> 200 con token',
      r.status === 200 && typeof adminToken === 'string'
    );

    r = await api('GET', '/api/auth/me', { token: adminToken });
    check(
      'GET /api/auth/me devuelve el perfil',
      r.status === 200 &&
        r.json?.data?.correo === ADMIN_EMAIL.trim().toLowerCase()
    );
    check(
      '/me del admin tiene rol administrador',
      r.json?.data?.rol === 'administrador'
    );

    // ===================== HU-01: usuarios =====================
    r = await api('GET', '/api/usuarios');
    check('GET /api/usuarios sin token -> 401', r.status === 401);

    const stamp = Date.now();
    const empleado = {
      nombre: 'Test',
      apellidos: 'Empleado',
      correo: `test.hu01.${stamp}@example.com`,
      password: 'Prueba12345',
      rol: 'recepcionista'
    };

    r = await api('POST', '/api/usuarios', {
      token: adminToken,
      body: empleado
    });
    check(
      'POST /api/usuarios crea empleado -> 201',
      r.status === 201 && r.json?.success === true,
      JSON.stringify(r.json)
    );
    if (r.status === 201) correosCreados.push(empleado.correo);
    check(
      'Empleado creado viene activo y con su rol',
      r.json?.data?.activo === true && r.json?.data?.rol === 'recepcionista'
    );

    r = await api('POST', '/api/usuarios', {
      token: adminToken,
      body: empleado
    });
    check('Correo duplicado -> 409', r.status === 409);

    r = await api('POST', '/api/usuarios', {
      token: adminToken,
      body: {
        ...empleado,
        correo: empleado.correo.toUpperCase()
      }
    });
    check('Correo duplicado en mayúsculas -> 409', r.status === 409);

    r = await api('POST', '/api/usuarios', {
      token: adminToken,
      body: {
        ...empleado,
        correo: `test.cliente.${stamp}@example.com`,
        rol: 'cliente'
      }
    });
    check('Rol cliente rechazado en API de empleados -> 400', r.status === 400);

    r = await api('POST', '/api/usuarios', {
      token: adminToken,
      body: {
        ...empleado,
        correo: `test.corta.${stamp}@example.com`,
        password: '123',
        rol: 'entrenador'
      }
    });
    check('Contraseña corta -> 400', r.status === 400);

    r = await api('POST', '/api/usuarios', {
      token: adminToken,
      body: { nombre: 'Sin', correo: 'x@example.com' }
    });
    check('Body incompleto -> 400', r.status === 400);

    r = await api('GET', '/api/usuarios', { token: adminToken });
    const lista = r.json?.data || [];
    check('GET /api/usuarios como admin -> 200', r.status === 200);
    check(
      'passwordHash no se expone en las respuestas',
      !lista.some((u) => u.passwordHash)
    );
    check(
      'Los usuarios traen id, nombre, correo y rol',
      lista.every(
        (u) => u.id && u.nombre && u.correo && u.rol
      )
    );

    // ===================== HU-02/03: rol recepcionista =====================
    r = await api('POST', '/api/auth/login', {
      body: { correo: empleado.correo, password: empleado.password }
    });
    const empleadoToken = r.json?.data?.token;
    check('Login del empleado creado -> 200', r.status === 200);

    r = await api('GET', '/api/auth/me', { token: empleadoToken });
    check(
      '/me del recepcionista devuelve su rol',
      r.status === 200 && r.json?.data?.rol === 'recepcionista'
    );

    r = await api('GET', '/api/usuarios', { token: empleadoToken });
    check(
      'Recepcionista NO puede GET /api/usuarios -> 403',
      r.status === 403
    );

    r = await api('POST', '/api/usuarios', {
      token: empleadoToken,
      body: { ...empleado, correo: `test.otro.${stamp}@example.com` }
    });
    check(
      'Recepcionista NO puede POST /api/usuarios -> 403',
      r.status === 403
    );

    // ===================== HU-03: rol entrenador =====================
    const entrenador = {
      nombre: 'Test',
      apellidos: 'Entrenador',
      correo: `test.entrenador.${stamp}@example.com`,
      password: 'Entrenador123',
      rol: 'entrenador'
    };

    r = await api('POST', '/api/usuarios', {
      token: adminToken,
      body: entrenador
    });
    check('Crear entrenador -> 201', r.status === 201);
    if (r.status === 201) correosCreados.push(entrenador.correo);

    r = await api('POST', '/api/auth/login', {
      body: { correo: entrenador.correo, password: entrenador.password }
    });
    const entrenadorToken = r.json?.data?.token;
    check('Login de entrenador -> 200', r.status === 200);

    r = await api('GET', '/api/usuarios', { token: entrenadorToken });
    check(
      'Entrenador NO puede GET /api/usuarios -> 403',
      r.status === 403
    );
    await api('POST', '/api/auth/logout', { token: entrenadorToken });

    // ===================== HU-02: cuenta desactivada =====================
    const desactivado = {
      nombre: 'Test',
      apellidos: 'Baja',
      correo: `test.baja.${stamp}@example.com`,
      password: 'Baja12345',
      rol: 'recepcionista'
    };

    r = await api('POST', '/api/usuarios', {
      token: adminToken,
      body: desactivado
    });
    if (r.status === 201) {
      correosCreados.push(desactivado.correo);
      await User.updateOne(
        { correo: desactivado.correo },
        { activo: false }
      );

      r = await api('POST', '/api/auth/login', {
        body: { correo: desactivado.correo, password: desactivado.password }
      });
      check(
        'Cuenta desactivada no puede ingresar -> 403',
        r.status === 403
      );
    } else {
      check('Cuenta desactivada no puede ingresar -> 403', false, '(no se creó el usuario)');
    }

    // ===================== HU-03: rol cliente =====================
    // La API de empleados excluye 'cliente' a propósito; se crea directo en BD.
    const clienteCorreo = `test.cliente.db.${stamp}@example.com`;
    const hashCliente = await bcrypt.hash('Cliente12345', 12);
    await User.create({
      nombre: 'Test',
      apellidos: 'Cliente',
      correo: clienteCorreo,
      rol: 'cliente',
      activo: true,
      passwordHash: hashCliente,
      fechaActivacion: new Date()
    });
    correosCreados.push(clienteCorreo);

    r = await api('POST', '/api/auth/login', {
      body: { correo: clienteCorreo, password: 'Cliente12345' }
    });
    const clienteToken = r.json?.data?.token;
    check('Login de cliente -> 200', r.status === 200);

    r = await api('GET', '/api/auth/me', { token: clienteToken });
    check(
      '/me del cliente devuelve rol cliente',
      r.status === 200 && r.json?.data?.rol === 'cliente'
    );

    r = await api('GET', '/api/usuarios', { token: clienteToken });
    check('Cliente NO puede GET /api/usuarios -> 403', r.status === 403);

    r = await api('POST', '/api/usuarios', {
      token: clienteToken,
      body: { ...empleado, correo: `test.cliente2.${stamp}@example.com` }
    });
    check('Cliente NO puede POST /api/usuarios -> 403', r.status === 403);
    await api('POST', '/api/auth/logout', { token: clienteToken });

    // ===================== HU-01: listado sin clientes =====================
    r = await api('GET', '/api/usuarios', { token: adminToken });
    const listaFinal = r.json?.data || [];
    check(
      'GET /usuarios no incluye cuentas con rol cliente',
      !listaFinal.some((u) => u.rol === 'cliente')
    );

    // ===================== RNF-03: hash bcrypt en BD =====================
    const docEmpleado = await User.findOne({ correo: empleado.correo })
      .select('+passwordHash')
      .lean();

    check(
      'passwordHash en BD es bcrypt (empieza con $2)',
      typeof docEmpleado?.passwordHash === 'string' &&
        docEmpleado.passwordHash.startsWith('$2')
    );
    check(
      'passwordHash no es la contraseña en texto',
      docEmpleado?.passwordHash !== empleado.password
    );

    // ===================== HU-02: logout =====================
    r = await api('POST', '/api/auth/logout', { token: empleadoToken });
    check('POST /api/auth/logout -> 200', r.status === 200);

    r = await api('GET', '/api/auth/me', { token: empleadoToken });
    check('Token reutilizado después del logout -> 401', r.status === 401);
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
