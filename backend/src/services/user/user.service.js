const bcrypt = require('bcryptjs');
const crypto = require('node:crypto');
const mongoose = require('mongoose');
const User = require('../../models/user/user.model');

const SALT_ROUNDS = 12;
const EMPLOYEE_ROLES = ['administrador', 'recepcionista', 'entrenador'];

function crearError(message, statusCode) {
  const error = new Error(message);
  error.statusCode = statusCode;
  return error;
}

function normalizarCorreo(correo) {
  return String(correo || '').trim().toLowerCase();
}

function sanitizarUsuario(usuario) {
  const objeto = usuario.toObject ? usuario.toObject() : { ...usuario };
  objeto.id = objeto._id ? objeto._id.toString() : objeto.id;
  delete objeto._id;
  delete objeto.passwordHash;
  return objeto;
}

class UserService {

  static get employeeRoles() {
    return EMPLOYEE_ROLES;
  }

  static validateEmployeeData(data = {}) {
    const nombre = String(data.nombre || '').trim();
    const apellidos = String(data.apellidos || '').trim();
    const correo = normalizarCorreo(data.correo);
    const password = String(data.password || '');
    const rol = String(data.rol || '').trim().toLowerCase();

    if (!nombre) {
      throw crearError('El nombre es obligatorio.', 400);
    }

    if (!apellidos) {
      throw crearError('Los apellidos son obligatorios.', 400);
    }

    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(correo)) {
      throw crearError('El correo electrónico no es válido.', 400);
    }

    if (password.length < 8) {
      throw crearError('La contraseña debe tener al menos 8 caracteres.', 400);
    }

    if (!EMPLOYEE_ROLES.includes(rol)) {
      throw crearError(
        'El rol debe ser administrador, recepcionista o entrenador.',
        400
      );
    }

    return { nombre, apellidos, correo, password, rol };
  }

  static async createEmployee(data) {
    const datos = this.validateEmployeeData(data);

    const existente = await User.findOne({ correo: datos.correo })
      .select('_id')
      .lean();

    if (existente) {
      throw crearError('Ya existe una cuenta registrada con ese correo.', 409);
    }

    const passwordHash = await bcrypt.hash(datos.password, SALT_ROUNDS);

    const usuario = new User({
      nombre: datos.nombre,
      apellidos: datos.apellidos,
      correo: datos.correo,
      rol: datos.rol,
      activo: true,
      passwordHash,
      fechaActivacion: new Date()
    });

    await usuario.save();

    return sanitizarUsuario(usuario);
  }

  // PATCH /api/usuarios/:id/estado — activa o desactiva una cuenta.
  // Una cuenta desactivada no puede iniciar sesión ni usar su token.
  static async updateUserStatus(id, activo, adminId) {
    if (!mongoose.isObjectIdOrHexString(id)) {
      throw crearError('El identificador del usuario no es válido.', 400);
    }

    if (typeof activo !== 'boolean') {
      throw crearError('El estado debe ser verdadero o falso.', 400);
    }

    const usuario = await User.findById(id).select('-passwordHash');

    if (!usuario) {
      throw crearError('Usuario no encontrado.', 404);
    }

    if (!EMPLOYEE_ROLES.includes(usuario.rol)) {
      throw crearError(
        'Solo se pueden gestionar cuentas de empleados desde aquí.',
        400
      );
    }

    if (activo === false && String(usuario._id) === String(adminId)) {
      throw crearError(
        'No puedes desactivar tu propia cuenta.',
        400
      );
    }

    if (usuario.activo !== activo) {
      usuario.activo = activo;
      await usuario.save();
    }

    return sanitizarUsuario(usuario);
  }

  // POST /api/usuarios/:id/restablecer-password — cambia la
  // contraseña sin conocer la anterior. Si no se envía una, se
  // genera una temporal y se devuelve una sola vez en la respuesta.
  static async resetPassword(id, passwordNueva) {
    if (!mongoose.isObjectIdOrHexString(id)) {
      throw crearError('El identificador del usuario no es válido.', 400);
    }

    // Se incluye passwordHash para comparar que la nueva
    // contraseña sea diferente; no se expone en la respuesta.
    const usuario = await User.findById(id).select('+passwordHash');

    if (!usuario) {
      throw crearError('Usuario no encontrado.', 404);
    }

    if (!EMPLOYEE_ROLES.includes(usuario.rol)) {
      throw crearError(
        'Solo se pueden gestionar cuentas de empleados desde aquí.',
        400
      );
    }

    let temporal = null;
    let generada = null;
    const escrita = String(passwordNueva ?? '').trim();

    if (escrita !== '') {
      if (escrita.length < 8) {
        throw crearError(
          'La nueva contraseña debe tener al menos 8 caracteres.',
          400
        );
      }

      const esLaMisma = await bcrypt.compare(
        escrita,
        usuario.passwordHash || ''
      );
      if (esLaMisma) {
        throw crearError(
          'La nueva contraseña debe ser diferente a la actual.',
          400
        );
      }

      temporal = escrita;
    } else {
      // 12 caracteres alfanuméricos sin caracteres ambiguos
      const alfabeto =
        'abcdefghjkmnpqrstuvwxyzABCDEFGHJKMNPQRSTUVWXYZ23456789';
      let codigo = '';
      for (let i = 0; i < 12; i++) {
        codigo += alfabeto[crypto.randomInt(alfabeto.length)];
      }
      temporal = codigo;
      generada = codigo;
    }

    usuario.passwordHash = await bcrypt.hash(temporal, SALT_ROUNDS);
    await usuario.save();

    return {
      usuario: sanitizarUsuario(usuario),
      // Solo se devuelve cuando el sistema la generó; si el admin
      // escribió una contraseña no hay nada nuevo que mostrar.
      passwordTemporal: generada
    };
  }

  static async listEmployees() {
    const usuarios = await User.find({
      rol: { $in: EMPLOYEE_ROLES }
    })
      .select('-passwordHash')
      .sort({ nombre: 1, apellidos: 1 })
      .lean();

    return usuarios.map((usuario) => {
      const objeto = { ...usuario };
      objeto.id = objeto._id ? objeto._id.toString() : objeto.id;
      delete objeto._id;
      return objeto;
    });
  }
}

module.exports = UserService;
