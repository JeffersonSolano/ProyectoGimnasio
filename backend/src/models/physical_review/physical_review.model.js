
const mongoose = require('mongoose');

// Validación reutilizable para valores numéricos
function numeroNoNegativo(valor) {
  if (valor == null) return true;

  if (valor instanceof mongoose.Types.Decimal128) {
    const texto = valor.toString();

    return /^(?:\d+)(?:\.\d+)?$/.test(texto);
  }

  return typeof valor === 'number' &&
    Number.isFinite(valor) &&
    valor >= 0;
}

// Esquema principal de revisiones de progreso
const revisionProgresoSchema = new mongoose.Schema(
  {
    clienteId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Client',
      required: true
    },

    entrenadorId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true
    },

    fechaRevision: {
      type: Date,
      required: true,
      default: Date.now
    },

    peso: {
      type: Number,
      min: 0
    },

    altura: {
      type: Number,
      min: 0
    },

    grasaCorporal: {
      type: Number,
      min: 0,
      max: 100
    },

    medidasCorporales: {
      type: Map,
      of: {
        type: Number,
        validate: {
          validator: numeroNoNegativo,
          message: 'Las medidas corporales no pueden ser negativas.'
        }
      },
      default: undefined
    },

    observaciones: {
      type: String
    }
  },
  {
    collection: 'revisionesProgreso',
    autoIndex: false
  }
);

// Índice existente en MongoDB Atlas
revisionProgresoSchema.index(
  {
    clienteId: 1,
    fechaRevision: -1
  },
  {
    name: 'historial_progreso_cliente'
  }
);

// Crear y exportar el modelo
module.exports = mongoose.model(
  'ProgressReview',
  revisionProgresoSchema
);
