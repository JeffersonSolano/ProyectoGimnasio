
const mongoose = require('mongoose');

// Esquema de usuarios del sistema
const usuarioSchema = new mongoose.Schema(
  {
    nombre: {
      type: String,
      required: true,
      minlength: 1,
      trim: true
    },

    apellidos: {
      type: String,
      required: true,
      minlength: 1,
      trim: true
    },

    correo: {
      type: String,
      required: true,
      minlength: 3,
      trim: true,
      lowercase: true
    },

    rol: {
      type: String,
      required: true,
      enum: [
        'administrador',
        'recepcionista',
        'entrenador',
        'cliente'
      ]
    },

    activo: {
      type: Boolean,
      required: true
    },

    passwordHash: {
      type: String,
      select: false
    },

    fechaActivacion: {
      type: Date
    }
  },
  {
    collection: 'usuarios',
    autoIndex: false
  }
);

// Índice único ya existente en MongoDB Atlas
usuarioSchema.index(
  { correo: 1 },
  {
    name: 'correo_unico',
    unique: true
  }
);

// Búsqueda de clientes por nombre y apellidos
usuarioSchema.index(
  { nombre: 1, apellidos: 1 },
  {
    name: 'busqueda_nombre_apellidos'
  }
);

// Crear y exportar el modelo
module.exports = mongoose.model('User', usuarioSchema);
