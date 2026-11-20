
const mongoose = require('mongoose');

const Product = require(
  '../../models/product/product.model'
);

const ProductCategory = require(
  '../../models/product_category/product_category.model'
);

class ProductService {

  // ==========================================
  // OBTENER PRODUCTOS
  // ==========================================

  static async obtenerProductos() {

    const productos = await Product.find()
      .sort({ nombre: 1 })
      .lean();

    return productos.map(producto => ({
      ...producto,
      precio: producto.precio.toString()
    }));

  }


  // ==========================================
  // VALIDAR CATEGORÍA
  // ==========================================

  static async validarCategoria(categoriaId) {

    if (!mongoose.isObjectIdOrHexString(categoriaId)) {
      const error = new Error(
        'El identificador de la categoría no es válido'
      );
      error.statusCode = 400;
      throw error;
    }

    const categoria = await ProductCategory.findById(
      categoriaId
    );

    if (!categoria) {
      const error = new Error(
        'La categoría seleccionada no existe'
      );
      error.statusCode = 404;
      throw error;
    }

    if (!categoria.activo) {
      const error = new Error(
        'No se pueden registrar productos en una categoría inactiva'
      );
      error.statusCode = 409;
      throw error;
    }

    return categoria;
  }


  // ==========================================
  // CREAR PRODUCTO
  // ==========================================

  static async crearProducto(datos) {

    if (!datos || typeof datos !== 'object' ||
        Array.isArray(datos)) {
      const error = new Error(
        'Los datos del producto no son válidos'
      );
      error.statusCode = 400;
      throw error;
    }

    // Validar nombre
    if (typeof datos.nombre !== 'string' ||
        !datos.nombre.trim()) {
      const error = new Error(
        'El nombre del producto es obligatorio'
      );
      error.statusCode = 400;
      throw error;
    }

    const nombre = datos.nombre.trim();

    // Validar descripción
    if (datos.descripcion !== undefined &&
        typeof datos.descripcion !== 'string') {
      const error = new Error(
        'La descripción debe ser un texto'
      );
      error.statusCode = 400;
      throw error;
    }

    const descripcion = datos.descripcion?.trim() || '';

    // Validar categoría
    await this.validarCategoria(datos.categoriaId);

    // Validar precio (en formato decimal de texto)
    if (typeof datos.precio !== 'string' ||
        !/^\d+(\.\d{1,2})?$/.test(datos.precio) ||
        !/[1-9]/.test(datos.precio)) {
      const error = new Error(
        'El precio debe ser un texto decimal mayor o igual a 0.01, con máximo dos decimales'
      );
      error.statusCode = 400;
      throw error;
    }

    // Validar tipo de producto
    if (typeof datos.manejaVariantes !== 'boolean') {
      const error = new Error(
        'Debe indicar si el producto maneja variantes'
      );
      error.statusCode = 400;
      throw error;
    }

    // Preparar datos comunes
    const nuevoProducto = {
      nombre,
      descripcion,
      categoriaId: datos.categoriaId,
      precio: datos.precio,
      activo: true,
      manejaVariantes: datos.manejaVariantes
    };

    // ==========================================
    // PRODUCTO SIN VARIANTES
    // ==========================================

    if (datos.manejaVariantes === false) {

      if (!Number.isInteger(datos.stock) ||
          datos.stock < 0) {
        const error = new Error(
          'El stock debe ser un número entero mayor o igual a cero'
        );
        error.statusCode = 400;
        throw error;
      }

      if (datos.variantes !== undefined) {
        const error = new Error(
          'Un producto normal no debe tener variantes'
        );
        error.statusCode = 400;
        throw error;
      }

      nuevoProducto.stock = datos.stock;

    }

    // ==========================================
    // PRODUCTO CON VARIANTES
    // ==========================================

    else {

      if (datos.stock !== undefined) {
        const error = new Error(
          'Un producto con variantes no debe tener stock general'
        );
        error.statusCode = 400;
        throw error;
      }

      if (!Array.isArray(datos.variantes) ||
          datos.variantes.length === 0) {
        const error = new Error(
          'Debe registrar al menos una variante'
        );
        error.statusCode = 400;
        throw error;
      }

      const variantes = [];
      const skus = new Set();

      for (const variante of datos.variantes) {

        if (!variante || typeof variante !== 'object' ||
            Array.isArray(variante)) {
          const error = new Error(
            'Los datos de una variante no son válidos'
          );
          error.statusCode = 400;
          throw error;
        }

        if (typeof variante.sku !== 'string' ||
            !variante.sku.trim() ||
            typeof variante.talla !== 'string' ||
            !variante.talla.trim()) {
          const error = new Error(
            'Cada variante debe tener SKU y talla'
          );
          error.statusCode = 400;
          throw error;
        }

        if (!Number.isInteger(variante.stock) ||
            variante.stock < 0) {
          const error = new Error(
            'El stock de cada variante debe ser un entero mayor o igual a cero'
          );
          error.statusCode = 400;
          throw error;
        }

        const sku = variante.sku.trim();

        if (skus.has(sku)) {
          const error = new Error(
            'No se permiten SKU duplicados dentro del producto'
          );
          error.statusCode = 409;
          throw error;
        }

        skus.add(sku);

        variantes.push({
          sku,
          talla: variante.talla.trim(),
          stock: variante.stock
        });
      }

      nuevoProducto.variantes = variantes;

    }

    // Guardar el producto en MongoDB
    const producto = await Product.create(nuevoProducto);

    // Preparar el resultado para JSON
    const resultado = producto.toObject();

    return {
      ...resultado,
      precio: resultado.precio.toString()
    };

  }


  // ==========================================
  // ACTUALIZAR PRODUCTO
  // ==========================================

  static async actualizarProducto(id, datos) {

    if (!mongoose.isObjectIdOrHexString(id)) {
      const error = new Error(
        'El identificador del producto no es válido'
      );
      error.statusCode = 400;
      throw error;
    }

    const producto = await Product.findById(id);

    if (!producto) {
      const error = new Error('El producto no existe');
      error.statusCode = 404;
      throw error;
    }

    if (!datos || typeof datos !== 'object' ||
        Array.isArray(datos)) {
      const error = new Error(
        'Los datos del producto no son válidos'
      );
      error.statusCode = 400;
      throw error;
    }

    // Impedir cambiar el tipo de producto
    if (datos.manejaVariantes !== undefined &&
        datos.manejaVariantes !== producto.manejaVariantes) {
      const error = new Error(
        'No se puede cambiar el tipo de producto'
      );
      error.statusCode = 409;
      throw error;
    }

    // Actualizar nombre
    if (datos.nombre !== undefined) {

      if (typeof datos.nombre !== 'string' ||
          !datos.nombre.trim()) {
        const error = new Error(
          'El nombre del producto no puede estar vacío'
        );
        error.statusCode = 400;
        throw error;
      }

      producto.nombre = datos.nombre.trim();
    }

    // Actualizar descripción
    if (datos.descripcion !== undefined) {

      if (typeof datos.descripcion !== 'string') {
        const error = new Error(
          'La descripción debe ser un texto'
        );
        error.statusCode = 400;
        throw error;
      }

      producto.descripcion = datos.descripcion.trim();
    }

    // Actualizar categoría
    if (datos.categoriaId !== undefined) {

      await this.validarCategoria(datos.categoriaId);

      producto.categoriaId = datos.categoriaId;
    }

    // Actualizar precio
    if (datos.precio !== undefined) {

      if (typeof datos.precio !== 'string' ||
          !/^\d+(\.\d{1,2})?$/.test(datos.precio)) {
        const error = new Error(
          'El precio debe ser un texto decimal con máximo dos decimales'
        );
        error.statusCode = 400;
        throw error;
      }

      const [entero, decimal = ''] = datos.precio.split('.');
      const centimos = BigInt(entero) * 100n +
        BigInt(decimal.padEnd(2, '0'));

      if (centimos < 1n) {
        const error = new Error(
          'El precio debe ser mayor o igual a 0.01'
        );
        error.statusCode = 400;
        throw error;
      }

      producto.precio = datos.precio;
    }

    // PRODUCTOS NORMALES
    if (!producto.manejaVariantes) {

      if (datos.variantes !== undefined) {
        const error = new Error(
          'Un producto normal no debe tener variantes'
        );
        error.statusCode = 400;
        throw error;
      }

      if (datos.stock !== undefined) {

        if (!Number.isInteger(datos.stock) ||
            !Number.isSafeInteger(datos.stock) ||
            datos.stock < 0) {
          const error = new Error(
            'El stock debe ser un entero válido mayor o igual a cero'
          );
          error.statusCode = 400;
          throw error;
        }

        producto.stock = datos.stock;
      }

    } else {

      // PRODUCTOS CON VARIANTES
      if (datos.stock !== undefined) {
        const error = new Error(
          'Un producto con variantes no debe tener stock general'
        );
        error.statusCode = 400;
        throw error;
      }

      if (datos.variantes !== undefined) {

        if (!Array.isArray(datos.variantes) ||
            datos.variantes.length === 0) {
          const error = new Error(
            'Debe registrar al menos una variante'
          );
          error.statusCode = 400;
          throw error;
        }

        const skus = new Set();
        const variantes = [];

        for (const variante of datos.variantes) {

          if (!variante ||
              typeof variante !== 'object' ||
              Array.isArray(variante) ||
              typeof variante.sku !== 'string' ||
              !variante.sku.trim() ||
              typeof variante.talla !== 'string' ||
              !variante.talla.trim() ||
              !Number.isSafeInteger(variante.stock) ||
              variante.stock < 0) {

            const error = new Error(
              'Cada variante debe tener SKU, talla y stock válido'
            );
            error.statusCode = 400;
            throw error;
          }

          const sku = variante.sku.trim();

          if (skus.has(sku)) {
            const error = new Error(
              'No se permiten SKU duplicados'
            );
            error.statusCode = 409;
            throw error;
          }

          skus.add(sku);

          variantes.push({
            sku,
            talla: variante.talla.trim(),
            stock: variante.stock
          });
        }

        producto.variantes = variantes;
      }
    }

    // Guardar los cambios
    await producto.save();

    const resultado = producto.toObject();

    return {
      ...resultado,
      precio: resultado.precio.toString()
    };
  }

  // ==========================================
  // ACTIVAR O DESACTIVAR PRODUCTO
  // ==========================================

  static async cambiarEstadoProducto(id, activo) {

    // Validar el identificador
    if (!mongoose.isObjectIdOrHexString(id)) {
      const error = new Error(
        'El identificador del producto no es válido'
      );
      error.statusCode = 400;
      throw error;
    }

    // Validar que el estado sea booleano
    if (typeof activo !== 'boolean') {
      const error = new Error(
        'El estado debe ser true o false'
      );
      error.statusCode = 400;
      throw error;
    }

    // Buscar el producto
    const producto = await Product.findById(id);

    if (!producto) {
      const error = new Error(
        'El producto no existe'
      );
      error.statusCode = 404;
      throw error;
    }

    // Cambiar su estado
    producto.activo = activo;

    // Guardar en MongoDB
    await producto.save();

    const resultado = producto.toObject();

    return {
      ...resultado,
      precio: resultado.precio.toString()
    };
  }

  // ==========================================
  // ELIMINAR PRODUCTO DEFINITIVAMENTE
  // ==========================================

  static async eliminarProducto(id) {

    // Validar el identificador
    if (!mongoose.isObjectIdOrHexString(id)) {
      const error = new Error(
        'El identificador del producto no es válido'
      );
      error.statusCode = 400;
      throw error;
    }

    // Buscar el producto
    const producto = await Product.findById(id);

    if (!producto) {
      const error = new Error(
        'El producto no existe'
      );
      error.statusCode = 404;
      throw error;
    }

    // Eliminar definitivamente de MongoDB
    await Product.deleteOne({
      _id: producto._id
    });

    // Devolver la información del producto eliminado
    const resultado = producto.toObject();

    return {
      ...resultado,
      precio: resultado.precio.toString()
    };
  }


}

module.exports = ProductService;
