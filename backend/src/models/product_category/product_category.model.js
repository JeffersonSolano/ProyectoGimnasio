
const mongoose = require("mongoose");

const categoriaSchema = new mongoose.Schema(
  {
    // Nombre de la categoría
    nombre: {
      type: String,
      required: true,
      minlength: 1
    },

    // Descripción opcional
    descripcion: {
      type: String
    },

    // Estado de la categoría
    activo: {
      type: Boolean,
      required: true
    }
  },
  {
    // Nombre exacto de la colección en MongoDB
    collection: "categoriasProducto",

    // Los índices ya están creados en Atlas.
    autoIndex: false
  }
);

// Declaramos el índice existente de MongoDB.
categoriaSchema.index(
  { nombre: 1 },
  {
    name: "nombre_categoria_unico",
    unique: true,
    collation: {
      locale: "es",
      strength: 2
    }
  }
);

// Crear y exportar el modelo.
module.exports = mongoose.model(
  "ProductCategory",
  categoriaSchema
);
