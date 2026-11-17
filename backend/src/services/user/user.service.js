const bcrypt = require('bcryptjs');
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
