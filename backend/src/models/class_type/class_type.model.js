
const mongoose = require('mongoose');

// Esquema de los tipos de clases grupales
const tipoClaseSchema = new mongoose.Schema(
  {
    nombre: {
      type: String,
      required: true,
      minlength: 1,
      trim: true
    },

    descripcion: {
      type: String
    },

    activo: {
      type: Boolean,
      required: true
    }
  },
  {
    collection: 'tiposClase',
    autoIndex: false
  }
);

// Índice único existente en MongoDB Atlas
tipoClaseSchema.index(
  { nombre: 1 },
  {
    name: 'nombre_tipo_clase_unico',
    unique: true,
    collation: {
      locale: 'es',
      strength: 2
    }
  }
);

// Crear y exportar el modelo
module.exports = mongoose.model('ClassType', tipoClaseSchema);
