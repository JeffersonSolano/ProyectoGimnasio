
const mongoose = require('mongoose');

// Esquema de solicitudes de pago y renovación
const solicitudPagoSchema = new mongoose.Schema(
  {
    clienteId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Client',
      required: true
    },

    planId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Plan',
      required: true
    },

    monto: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      validate: {
        validator: function (valor) {
          if (valor == null) return false;

          const texto = valor.toString();

          if (!/^\d+(?:\.\d+)?$/.test(texto)) {
            return false;
          }

          // Comparación decimal exacta contra 0.01
          const [entero, decimal = ''] = texto.split('.');

          return BigInt(entero) > 0n ||
            BigInt((decimal + '00').slice(0, 2)) >= 1n;
        },
        message: 'El monto debe ser mayor o igual a 0.01.'
      }
    },

    metodoPago: {
      type: String,
      required: true,
      enum: ['sinpe', 'transferencia']
    },

    comprobanteUrl: {
      type: String,
      required: true,
      minlength: 1
    },

    estado: {
      type: String,
      required: true,
      enum: ['pendiente', 'aprobada', 'rechazada'],
      default: 'pendiente'
    },

    fechaSolicitud: {
      type: Date,
      required: true,
      default: Date.now
    },

    revisadoPor: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User'
    },

    fechaRevision: {
      type: Date
    },

    motivoRechazo: {
      type: String
    }
  },
  {
    collection: 'solicitudesPago',
    autoIndex: false
  }
);

// Índice único parcial existente en Atlas
solicitudPagoSchema.index(
  { clienteId: 1 },
  {
    name: 'una_solicitud_pendiente_por_cliente',
    unique: true,
    partialFilterExpression: {
      estado: 'pendiente'
    }
  }
);

// Índice para consultar solicitudes por estado y fecha
solicitudPagoSchema.index(
  { estado: 1, fechaSolicitud: -1 },
  {
    name: 'solicitudes_por_estado'
  }
);

// Crear y exportar modelo
module.exports = mongoose.model(
  'PaymentRequest',
  solicitudPagoSchema
);
