
const mongoose = require('mongoose');

// Esquema de las suscripciones de los clientes
const suscripcionSchema = new mongoose.Schema(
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

    fechaInicio: {
      type: Date,
      required: true
    },

    fechaVencimiento: {
      type: Date,
      required: true
    },

    fechaPago: {
      type: Date,
      required: true
    },

    montoPagado: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      validate: {
        validator: function (valor) {
          if (valor == null) return false;

          const texto = valor.toString();

          return /^(?:0|[1-9]\d*)(?:\.\d+)?$/.test(texto);
        },
        message: 'El monto pagado debe ser mayor o igual a cero.'
      }
    },

    metodoPago: {
      type: String,
      required: true,
      enum: [
        'efectivo',
        'sinpe',
        'transferencia',
        'tarjeta'
      ]
    },

    estadoPago: {
      type: String,
      required: true,
      enum: ['confirmado']
    },

    solicitudPagoId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'PaymentRequest'
    },

    observaciones: {
      type: String
    }
  },
  {
    collection: 'suscripciones',
    autoIndex: false
  }
);

// La fecha de vencimiento debe ser posterior al inicio
suscripcionSchema.path('fechaVencimiento').validate(
  function (fecha) {
    if (!fecha || !this.fechaInicio) return false;

    return fecha > this.fechaInicio;
  },
  'La fecha de vencimiento debe ser posterior al inicio.'
);

// Índices existentes en MongoDB Atlas
suscripcionSchema.index(
  {
    clienteId: 1,
    fechaInicio: -1
  },
  {
    name: 'historial_cliente'
  }
);

suscripcionSchema.index(
  {
    fechaVencimiento: 1
  },
  {
    name: 'vencimientos'
  }
);

// Crear y exportar el modelo
module.exports = mongoose.model('Subscription', suscripcionSchema);
