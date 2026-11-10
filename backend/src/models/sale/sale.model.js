
const mongoose = require('mongoose');

// Detalles de los productos incluidos en una venta
const detalleVentaSchema = new mongoose.Schema(
  {
    productoId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Product',
      required: true
    },

    nombreProducto: {
      type: String,
      required: true,
      minlength: 1
    },

    cantidad: {
      type: Number,
      required: true,
      min: 1,
      validate: {
        validator: Number.isInteger,
        message: 'La cantidad debe ser un número entero.'
      }
    },

    precioUnitario: {
      type: mongoose.Schema.Types.Decimal128,
      required: true
    },

    subtotal: {
      type: mongoose.Schema.Types.Decimal128,
      required: true
    },

    varianteSku: {
      type: String
    }
  },
  {
    _id: false
  }
);

// Modelo principal de ventas
const ventaSchema = new mongoose.Schema(
  {
    fechaVenta: {
      type: Date,
      required: true
    },

    registradoPor: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true
    },

    metodoPago: {
      type: String,
      required: true,
      enum: ['efectivo', 'sinpe', 'tarjeta']
    },

    detalles: {
      type: [detalleVentaSchema],
      required: true,
      validate: {
        validator: function (detalles) {
          return Array.isArray(detalles) && detalles.length > 0;
        },
        message: 'La venta debe contener al menos un producto.'
      }
    },

    total: {
      type: mongoose.Schema.Types.Decimal128,
      required: true
    }
  },
  {
    collection: 'ventas',
    autoIndex: false
  }
);

// Validación de importes Decimal128 no negativos
function importeValido(valor) {
  if (valor == null) return false;

  const texto = valor.toString();
  return /^\d+(\.\d+)?$/.test(texto);
}

detalleVentaSchema.path('precioUnitario').validate(
  importeValido,
  'El precio unitario no puede ser negativo.'
);

detalleVentaSchema.path('subtotal').validate(
  importeValido,
  'El subtotal no puede ser negativo.'
);

ventaSchema.path('total').validate(
  importeValido,
  'El total no puede ser negativo.'
);

// Índices existentes en MongoDB Atlas
ventaSchema.index(
  { fechaVenta: -1 },
  { name: 'ventas_por_fecha' }
);

ventaSchema.index(
  { metodoPago: 1, fechaVenta: -1 },
  { name: 'ventas_por_metodo' }
);

// Exportar el modelo
module.exports = mongoose.model('Sale', ventaSchema);
