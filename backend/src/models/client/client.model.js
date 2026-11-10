
const mongoose = require('mongoose');

// Esquema de clientes del gimnasio
const clienteSchema = new mongoose.Schema(
  {
    usuarioId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true
    },

    codigoCliente: {
      type: String,
      required: true,
      match: [
        /^[0-9]{8}$/,
        'El código del cliente debe contener exactamente 8 dígitos.'
      ]
    },

    fechaNacimiento: {
      type: Date,
      required: true
    },

    fechaRegistro: {
      type: Date,
      required: true,
      default: Date.now
    },

    estado: {
      type: String,
      required: true,
      enum: ['activo', 'inactivo']
    },

    telefono: {
      type: String
    },

    objetivos: {
      type: String
    },

    lesionesAfecciones: {
      type: String
    }
  },
  {
    collection: 'clientes',
    autoIndex: false
  }
);

// Código de cliente único
clienteSchema.index(
  { codigoCliente: 1 },
  {
    name: 'codigo_cliente_unico',
    unique: true
  }
);

// Una cuenta de usuario solo puede pertenecer
// a un cliente
clienteSchema.index(
  { usuarioId: 1 },
  {
    name: 'usuario_cliente_unico',
    unique: true
  }
);

// Crear y exportar modelo
module.exports = mongoose.model('Client', clienteSchema);
