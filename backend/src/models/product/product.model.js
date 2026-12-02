
const mongoose = require('mongoose');

// Validar que un precio Decimal128 sea >= 0.01.
// Comparamos el valor como texto para evitar errores
// de precisión al convertir dinero a Number.
function precioValido(valor) {
  if (valor == null) return false;

  const texto = valor.toString();

  if (!/^\d+(\.\d+)?$/.test(texto)) {
    return false;
  }

  const [parteEntera, parteDecimal = ''] = texto.split('.');

  const entero = BigInt(parteEntera);
  const centesimos = BigInt(
    (parteDecimal + '00').slice(0, 2)
  );

  return entero > 0n ||
    (entero === 0n && centesimos >= 1n);
}

// Esquema de las variantes de cualquier producto
const varianteSchema = new mongoose.Schema(
  {
    sku: {
      type: String,
      required: true,
      minlength: 1,
      trim: true
    },

    nombreVariante: {
      type: String,
      required: true,
      minlength: 1,
      trim: true
    },

    // Cada variante tiene su propio precio
    precio: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      validate: {
        validator: precioValido,
        message: 'El precio de la variante debe ser mayor o igual a 0.01.'
      }
    },

    stock: {
      type: Number,
      required: true,
      min: 0,
      validate: {
        validator: Number.isInteger,
        message: 'El stock debe ser un número entero.'
      }
    }
  },
  {
    _id: false
  }
);

// Esquema principal de productos
const productoSchema = new mongoose.Schema(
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

    categoriaId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'ProductCategory',
      required: true
    },

    // Solo es obligatorio en productos sin variantes
    precio: {
      type: mongoose.Schema.Types.Decimal128,

      required: function () {
        return this.manejaVariantes === false;
      },

      validate: {
        validator: function (valor) {
          if (valor == null) return true;
          return precioValido(valor);
        },
        message: 'El precio debe ser mayor o igual a 0.01.'
      }
    },

    activo: {
      type: Boolean,
      required: true
    },

    manejaVariantes: {
      type: Boolean,
      required: true
    },

    // Stock general, solo para productos simples
    stock: {
      type: Number,
      min: 0,

      validate: {
        validator: function (valor) {
          return valor == null || Number.isInteger(valor);
        },
        message: 'El stock debe ser un número entero.'
      }
    },

    // Variantes con precios y existencias individuales
    variantes: {
      type: [varianteSchema],
      default: undefined
    }
  },
  {
    collection: 'productos',
    autoIndex: false
  }
);

// Validar la estructura según el tipo de producto
productoSchema.pre('validate', function () {

  if (this.manejaVariantes === false) {

    // Producto simple: necesita precio y stock
    if (this.precio == null) {
      this.invalidate(
        'precio',
        'Los productos sin variantes deben tener precio.'
      );
    }

    if (this.stock == null) {
      this.invalidate(
        'stock',
        'Los productos sin variantes deben tener stock.'
      );
    }

    if (this.variantes !== undefined) {
      this.invalidate(
        'variantes',
        'Los productos sin variantes no deben tener variantes.'
      );
    }

  } else if (this.manejaVariantes === true) {

    // Producto con variantes: no tiene precio general
    if (this.precio !== undefined) {
      this.invalidate(
        'precio',
        'Los productos con variantes no deben tener precio general.'
      );
    }

    if (this.stock !== undefined) {
      this.invalidate(
        'stock',
        'Los productos con variantes no deben tener stock general.'
      );
    }

    if (!Array.isArray(this.variantes) ||
        this.variantes.length === 0) {
      this.invalidate(
        'variantes',
        'Debe existir al menos una variante.'
      );

    } else {

      // Evitar SKU duplicados dentro del producto
      const skus = this.variantes.map(
        variante => variante.sku?.trim()
      );

      if (new Set(skus).size !== skus.length) {
        this.invalidate(
          'variantes',
          'No se permiten SKU duplicados dentro del producto.'
        );
      }
    }
  }
});

// Índice existente en MongoDB Atlas
productoSchema.index(
  {
    categoriaId: 1,
    nombre: 1
  },
  {
    name: 'productos_por_categoria'
  }
);

// Crear y exportar el modelo Mongoose
module.exports = mongoose.model(
  'Product',
  productoSchema
);
