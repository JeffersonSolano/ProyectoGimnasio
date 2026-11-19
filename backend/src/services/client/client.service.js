const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const crypto = require('node:crypto');

const Client = require('../../models/client/client.model');
const User = require('../../models/user/user.model');
const ProgressReview = require(
  '../../models/physical_review/physical_review.model'
);
const Subscription = require('../../models/membership/membership.model');
const PaymentRequest = require(
  '../../models/renewal_request/renewal_request.model'
);

const SALT_ROUNDS = 12;
const MAX_INTENTOS_CODIGO = 10;

function crearError(message, statusCode) {
  const error = new Error(message);
  error.statusCode = statusCode;
  return error;
}

function normalizarCorreo(correo) {
  return String(correo || '').trim().toLowerCase();
}

function esCorreoValido(correo) {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(correo);
}

function generarCodigoCliente() {
  // Código único de 8 dígitos (nunca empieza con 0)
  return crypto.randomInt(10000000, 100000000).toString();
}

function generarPasswordInicial() {
  // Contraseña inicial legible que se muestra una sola vez al recepcionista
  return `Gym${crypto.randomInt(100000, 1000000)}`;
}

function parseFechaNacimiento(valor) {
  if (!valor) {
    throw crearError('La fecha de nacimiento es obligatoria.', 400);
  }

  const fecha = new Date(valor);
  if (Number.isNaN(fecha.getTime())) {
    throw crearError('La fecha de nacimiento no es válida.', 400);
  }

  const hoy = new Date();
  hoy.setHours(23, 59, 59, 999);
  if (fecha > hoy) {
    throw crearError('La fecha de nacimiento no puede ser futura.', 400);
  }

  return fecha;
}

function textoOpcional(valor) {
  return String(valor ?? '').trim();
}

function aplanarCliente(cliente) {
  const objeto = cliente.toObject ? cliente.toObject() : { ...cliente };
  const usuario = objeto.usuarioId && typeof objeto.usuarioId === 'object'
    ? objeto.usuarioId
    : {};

  return {
    id: objeto._id ? objeto._id.toString() : objeto.id,
    usuarioId: objeto.usuarioId?._id
      ? objeto.usuarioId._id.toString()
      : objeto.usuarioId?.toString(),
    codigoCliente: objeto.codigoCliente,
    nombre: usuario.nombre || '',
    apellidos: usuario.apellidos || '',
    correo: usuario.correo || '',
    activo: usuario.activo !== false,
    fechaNacimiento: objeto.fechaNacimiento,
    fechaRegistro: objeto.fechaRegistro,
    estado: objeto.estado,
    telefono: objeto.telefono || '',
    objetivos: objeto.objetivos || '',
    lesionesAfecciones: objeto.lesionesAfecciones || ''
  };
}

const POPULATE_USUARIO = {
  path: 'usuarioId',
  select: 'nombre apellidos correo activo'
};

class ClientService {

  static validateClientData(data = {}, { parcial = false } = {}) {
    const nombre = String(data.nombre ?? '').trim();
    const apellidos = String(data.apellidos ?? '').trim();
    const correo = normalizarCorreo(data.correo);
    const password = String(data.password ?? '');
    const fechaNacimiento = data.fechaNacimiento;

    if (!parcial || data.nombre !== undefined) {
      if (!nombre) throw crearError('El nombre es obligatorio.', 400);
    }
    if (!parcial || data.apellidos !== undefined) {
      if (!apellidos) throw crearError('Los apellidos son obligatorios.', 400);
    }
    if (!parcial || data.correo !== undefined) {
      if (!esCorreoValido(correo)) {
        throw crearError('El correo electrónico no es válido.', 400);
      }
    }
    if (password && password.length < 8) {
      throw crearError('La contraseña debe tener al menos 8 caracteres.', 400);
    }

    return {
      nombre: nombre || undefined,
      apellidos: apellidos || undefined,
      correo: correo || undefined,
      password: password || undefined,
      fechaNacimiento: parcial && data.fechaNacimiento === undefined
        ? undefined
        : parseFechaNacimiento(fechaNacimiento),
      telefono: textoOpcional(data.telefono),
      objetivos: textoOpcional(data.objetivos),
      lesionesAfecciones: textoOpcional(data.lesionesAfecciones),
      estado: data.estado === 'inactivo' ? 'inactivo' : 'activo'
    };
  }

  static async createClient(data) {
    const datos = this.validateClientData(data);

    const correoExistente = await User.findOne({ correo: datos.correo })
      .select('_id')
      .lean();

    if (correoExistente) {
      throw crearError('Ya existe una cuenta registrada con ese correo.', 409);
    }

    const password = datos.password || generarPasswordInicial();
    const passwordHash = await bcrypt.hash(password, SALT_ROUNDS);
    const passwordEsGenerada = !datos.password;

    const session = await mongoose.startSession();

    try {
      let clienteCreado = null;
      let passwordInicial = null;

      for (let intento = 0; intento < MAX_INTENTOS_CODIGO; intento++) {
        const codigoCliente = generarCodigoCliente();
        const codigoExiste = await Client.exists({ codigoCliente });
        if (codigoExiste) continue;

        try {
          await session.withTransaction(async () => {
            const [usuario] = await User.create([{
              nombre: datos.nombre,
              apellidos: datos.apellidos,
              correo: datos.correo,
              rol: 'cliente',
              activo: true,
              passwordHash,
              fechaActivacion: new Date()
            }], { session });

            const [cliente] = await Client.create([{
              usuarioId: usuario._id,
              codigoCliente,
              fechaNacimiento: datos.fechaNacimiento,
              estado: 'activo',
              telefono: datos.telefono,
              objetivos: datos.objetivos,
              lesionesAfecciones: datos.lesionesAfecciones
            }], { session });

            clienteCreado = cliente;
            clienteCreado._usuarioTemporal = usuario;
          });

          passwordInicial = passwordEsGenerada ? password : null;
          break;
        } catch (error) {
          // Código duplicado por carrera: reintentar con otro código
          if (error.code === 11000 && intento < MAX_INTENTOS_CODIGO - 1) {
            continue;
          }
          throw error;
        }
      }

      if (!clienteCreado) {
        throw crearError('No se pudo generar un código de cliente único.', 500);
      }

      const poblado = await Client.findById(clienteCreado._id)
        .populate(POPULATE_USUARIO)
        .lean();

      return {
        cliente: aplanarCliente(poblado),
        passwordInicial
      };
    } finally {
      await session.endSession();
    }
  }

  // GET /api/clientes?buscar=texto
  // Busca por código de cliente (completo o prefijo numérico) o por
  // nombre/apellidos. Cada palabra debe coincidir desde el inicio,
  // sin distinguir mayúsculas.
  static async listClients(buscar) {
    const texto = String(buscar ?? '').trim().replace(/\s+/g, ' ');

    let filtro = {};

    if (texto !== '') {
      if (/^\d+$/.test(texto)) {
        filtro = {
          codigoCliente: texto.length === 8
            ? texto
            : { $regex: `^${texto}` }
        };
      } else {
        const escapar = (t) => t.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
        const condiciones = texto.split(' ').map((palabra) => {
          const patron = new RegExp(`^${escapar(palabra)}`, 'i');
          return { $or: [{ nombre: patron }, { apellidos: patron }] };
        });

        const usuarios = await User.find({
          rol: 'cliente',
          $and: condiciones
        })
          .select('_id')
          .limit(100)
          .lean();

        if (usuarios.length === 0) return [];

        filtro = { usuarioId: { $in: usuarios.map((u) => u._id) } };
      }
    }

    const clientes = await Client.find(filtro)
      .populate(POPULATE_USUARIO)
      .sort({ fechaRegistro: -1 })
      .limit(500)
      .lean();

    return clientes.map(aplanarCliente);
  }

  static async getClient(id) {
    if (!mongoose.isObjectIdOrHexString(id)) {
      throw crearError('El identificador del cliente no es válido.', 400);
    }

    const cliente = await Client.findById(id)
      .populate(POPULATE_USUARIO)
      .lean();

    if (!cliente) {
      throw crearError('Cliente no encontrado.', 404);
    }

    return aplanarCliente(cliente);
  }

  static async updateClient(id, data) {
    const clienteActual = await Client.findById(id)
      .populate(POPULATE_USUARIO)
      .lean();

    if (!clienteActual) {
      throw crearError('Cliente no encontrado.', 404);
    }

    const datos = this.validateClientData(data, { parcial: true });
    const usuarioId = clienteActual.usuarioId?._id
      ? clienteActual.usuarioId._id
      : clienteActual.usuarioId;

    const session = await mongoose.startSession();

    try {
      await session.withTransaction(async () => {
        const actualizacionUsuario = {};

        if (datos.nombre) actualizacionUsuario.nombre = datos.nombre;
        if (datos.apellidos) actualizacionUsuario.apellidos = datos.apellidos;

        if (datos.correo) {
          const correoExistente = await User.findOne({
            correo: datos.correo,
            _id: { $ne: usuarioId }
          })
            .select('_id')
            .lean();

          if (correoExistente) {
            throw crearError('Ya existe una cuenta registrada con ese correo.', 409);
          }

          actualizacionUsuario.correo = datos.correo;
        }

        if (Object.keys(actualizacionUsuario).length > 0) {
          await User.updateOne(
            { _id: usuarioId },
            { $set: actualizacionUsuario },
            { session }
          );
        }

        const actualizacionCliente = {};
        if (datos.fechaNacimiento) {
          actualizacionCliente.fechaNacimiento = datos.fechaNacimiento;
        }
        if (datos.telefono !== undefined) {
          actualizacionCliente.telefono = datos.telefono;
        }
        if (datos.objetivos !== undefined) {
          actualizacionCliente.objetivos = datos.objetivos;
        }
        if (datos.lesionesAfecciones !== undefined) {
          actualizacionCliente.lesionesAfecciones = datos.lesionesAfecciones;
        }
        if (data.estado !== undefined) {
          actualizacionCliente.estado = datos.estado;
        }

        if (Object.keys(actualizacionCliente).length > 0) {
          await Client.updateOne(
            { _id: id },
            { $set: actualizacionCliente },
            { session }
          );
        }
      });
    } finally {
      await session.endSession();
    }

    return this.getClient(id);
  }

  // DELETE /api/clientes/:id — eliminación definitiva (solo admin).
  // Borra en una sola transacción: revisiones físicas, suscripciones,
  // solicitudes de pago, el cliente y su cuenta de usuario.
  // Si algo falla no se elimina nada.
  static async deleteClient(id) {
    if (!mongoose.isObjectIdOrHexString(id)) {
      throw crearError('El identificador del cliente no es válido.', 400);
    }

    const cliente = await Client.findById(id)
      .select('usuarioId codigoCliente')
      .lean();

    if (!cliente) {
      throw crearError('Cliente no encontrado.', 404);
    }

    const clienteId = cliente._id;
    const usuarioId = cliente.usuarioId;

    const session = await mongoose.startSession();

    try {
      const resumen = await session.withTransaction(async () => {
        // Las operaciones de una transacción deben ejecutarse en serie:
        // en paralelo el servidor las rechaza con ConflictingOperationInProgress.
        const revisiones = await ProgressReview.deleteMany(
          { clienteId },
          { session }
        );
        const suscripciones = await Subscription.deleteMany(
          { clienteId },
          { session }
        );
        const solicitudes = await PaymentRequest.deleteMany(
          { clienteId },
          { session }
        );

        const clienteBorrado = await Client.deleteOne(
          { _id: clienteId },
          { session }
        );

        if (clienteBorrado.deletedCount === 0) {
          throw crearError('No se pudo eliminar el cliente.', 500);
        }

        await User.deleteOne({ _id: usuarioId }, { session });

        return {
          clienteId,
          codigoCliente: cliente.codigoCliente,
          revisionesFisicas: revisiones.deletedCount,
          suscripciones: suscripciones.deletedCount,
          solicitudesPago: solicitudes.deletedCount
        };
      });

      return resumen;
    } finally {
      await session.endSession();
    }
  }
}

module.exports = ClientService;
