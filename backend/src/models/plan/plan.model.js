
const mongoose = require('mongoose');

// Esquema de los planes de membresía del gimnasio
const planSchema = new mongoose.Schema(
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

    duracionMeses: {
      type: Number,
      required: true,
      enum: [1, 3, 6, 12],
      validate: {
        validator: Number.isInteger,
        message: 'La duración debe ser un número entero.'
      }
    },

    precio: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      validate: {
        validator: function (valor) {
          if (valor == null) return false;

          const texto = valor.toString();

          return /^(?:0*(?:[1-9]\d*)(?:\.\d+)?|0*\.(?:0*[1-9]\d*))$/.test(texto) &&
            Number(texto) >= 0.01;
        },
        message: 'El precio debe ser mayor o igual a 0.01.'
      }
    },

    activo: {
      type: Boolean,
      required: true
    }
  },
  {
    collection: 'planes',
    autoIndex: false
  }
);

// Crear y exportar el modelo
module.exports = mongoose.model('Plan', planSchema);
