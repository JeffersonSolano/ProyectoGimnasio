
const mongoose = require('mongoose');

// Esquema para las variantes de un producto
const varianteSchema = new mongoose.Schema(
  {
    sku: {
      type: String,
      required: true,
      minlength: 1
    },

    talla: {
      type: String,
      required: true,
      minlength: 1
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

    precio: {
      type: mongoose.Schema.Types.Decimal128,
      required: true,
      validate: {
        validator: function (valor) {
          if (valor == null) return false;

          const texto = valor.toString();

          if (!/^\d+(\.\d+)?$/.test(texto)) {
            return false;
          }

          const [parteEntera, parteDecimal = ''] = texto.split('.');

          const entero = BigInt(parteEntera);
          const decimal = BigInt(
            (parteDecimal + '00').slice(0, 2)
          );

          return entero > 0n ||
            (entero === 0n && decimal >= 1n);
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

// Validaciones según el tipo de producto
productoSchema.pre('validate', function () {

  if (this.manejaVariantes === false) {

    if (this.stock === undefined || this.stock === null) {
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
        'Los productos con variantes deben tener al menos una variante.'
      );
    } else {

      const skus = this.variantes.map(
        variante => variante.sku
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

// Crear y exportar modelo
module.exports = mongoose.model('Product', productoSchema);
