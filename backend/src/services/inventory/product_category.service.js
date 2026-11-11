
const mongoose = require("mongoose");

const ProductCategory = require(
  "../../models/product_category/product_category.model"
);

const Product = require(
  "../../models/product/product.model"
);

class ProductCategoryService {

  // Obtener todas las categorías
  static async obtenerCategorias() {
    const categorias = await ProductCategory.find()
      .sort({ nombre: 1 })
      .lean();

    return categorias;
  }

  // Crear una categoría
  static async crearCategoria(datos) {
    const nombre = datos.nombre?.trim();
    const descripcion = datos.descripcion?.trim();

    if (!nombre) {
      const error = new Error(
        "El nombre de la categoría es obligatorio"
      );
      error.statusCode = 400;
      throw error;
    }

    const existente = await ProductCategory.findOne({
      nombre: nombre
    }).collation({ locale: "es", strength: 2 });

    if (existente) {
      const error = new Error(
        "Ya existe una categoría con ese nombre"
      );
      error.statusCode = 409;
      throw error;
    }

    const categoria = await ProductCategory.create({
      nombre: nombre,
      descripcion: descripcion,
      activo: true
    });

    return categoria;
  }

  // Actualizar una categoría existente
  static async actualizarCategoria(id, datos) {

    // Validar el identificador
    if (!mongoose.isObjectIdOrHexString(id)) {
      const error = new Error(
        "El identificador de la categoría no es válido"
      );
      error.statusCode = 400;
      throw error;
    }

    // Buscar la categoría
    const categoria = await ProductCategory.findById(id);

    if (!categoria) {
      const error = new Error(
        "La categoría no existe"
      );
      error.statusCode = 404;
      throw error;
    }

    // Actualizar el nombre si fue enviado
    if (datos.nombre !== undefined) {

      if (typeof datos.nombre !== "string" ||
          !datos.nombre.trim()) {
        const error = new Error(
          "El nombre de la categoría no puede estar vacío"
        );
        error.statusCode = 400;
        throw error;
      }

      const nombre = datos.nombre.trim();

      // Verificar que otra categoría no tenga el nombre
      const existente = await ProductCategory.findOne({
        nombre: nombre,
        _id: { $ne: categoria._id }
      }).collation({ locale: "es", strength: 2 });

      if (existente) {
        const error = new Error(
          "Ya existe otra categoría con ese nombre"
        );
        error.statusCode = 409;
        throw error;
      }

      categoria.nombre = nombre;
    }

    // Actualizar la descripción si fue enviada
    if (datos.descripcion !== undefined) {
      if (typeof datos.descripcion !== "string") {
        const error = new Error(
          "La descripción debe ser un texto"
        );
        error.statusCode = 400;
        throw error;
      }

      categoria.descripcion = datos.descripcion.trim();
    }

    // Guardar los cambios
    await categoria.save();

    return categoria;
  }


  // Activar o desactivar una categoría
  static async cambiarEstadoCategoria(id, activo) {

    // Validar el identificador
    if (!mongoose.isObjectIdOrHexString(id)) {
      const error = new Error(
        "El identificador de la categoría no es válido"
      );
      error.statusCode = 400;
      throw error;
    }

    // Validar que el estado sea booleano
    if (typeof activo !== "boolean") {
      const error = new Error(
        "El estado debe ser true o false"
      );
      error.statusCode = 400;
      throw error;
    }

    // Buscar la categoría
    const categoria = await ProductCategory.findById(id);

    if (!categoria) {
      const error = new Error(
        "La categoría no existe"
      );
      error.statusCode = 404;
      throw error;
    }

    // Cambiar su estado
    categoria.activo = activo;

    // Guardar el cambio en MongoDB
    await categoria.save();

    return categoria;
  }


  // Eliminar una categoría sin productos asociados
  static async eliminarCategoria(id) {

    // Validar el identificador
    if (!mongoose.isObjectIdOrHexString(id)) {
      const error = new Error(
        "El identificador de la categoría no es válido"
      );
      error.statusCode = 400;
      throw error;
    }

    // Buscar la categoría
    const categoria = await ProductCategory.findById(id);

    if (!categoria) {
      const error = new Error(
        "La categoría no existe"
      );
      error.statusCode = 404;
      throw error;
    }

    // Comprobar si tiene productos asociados
    const tieneProductos = await Product.exists({
      categoriaId: categoria._id
    });

    if (tieneProductos) {
      const error = new Error(
        "No se puede eliminar la categoría porque tiene productos asociados"
      );
      error.statusCode = 409;
      throw error;
    }

    // Eliminar la categoría
    await ProductCategory.deleteOne({
      _id: categoria._id
    });

    return categoria;
  }




}

module.exports = ProductCategoryService;
