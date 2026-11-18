
const ProductService = require(
  '../../services/inventory/product.service'
);

const ResponseUtil = require(
  '../../utils/response.util'
);


// ==========================================
// OBTENER TODOS LOS PRODUCTOS
// ==========================================

async function obtenerProductos(req, res, next) {

  try {

    const productos = await ProductService.obtenerProductos();

    return ResponseUtil.success(
      res,
      productos,
      'Productos obtenidos correctamente'
    );

  } catch (error) {

    next(error);

  }

}


// ==========================================
// CREAR UN PRODUCTO
// ==========================================

async function crearProducto(req, res, next) {

  try {

    const producto = await ProductService.crearProducto(
      req.body
    );

    return ResponseUtil.success(
      res,
      producto,
      'Producto creado correctamente',
      201
    );

  } catch (error) {

    next(error);

  }

}


// ==========================================
// ACTUALIZAR UN PRODUCTO
// ==========================================

async function actualizarProducto(req, res, next) {

  try {

    const producto = await ProductService.actualizarProducto(
      req.params.id,
      req.body
    );

    return ResponseUtil.success(
      res,
      producto,
      'Producto actualizado correctamente'
    );

  } catch (error) {

    next(error);

  }

}


// ==========================================
// ACTIVAR O DESACTIVAR PRODUCTO
// ==========================================

async function cambiarEstadoProducto(req, res, next) {

  try {

    const producto = await ProductService.cambiarEstadoProducto(
      req.params.id,
      req.body.activo
    );

    return ResponseUtil.success(
      res,
      producto,
      'Estado del producto actualizado correctamente'
    );

  } catch (error) {

    next(error);

  }

}


// ==========================================
// ELIMINAR PRODUCTO DEFINITIVAMENTE
// ==========================================

async function eliminarProducto(req, res, next) {

  try {

    const producto = await ProductService.eliminarProducto(
      req.params.id
    );

    return ResponseUtil.success(
      res,
      producto,
      'Producto eliminado correctamente'
    );

  } catch (error) {

    next(error);

  }

}


// ==========================================
// EXPORTAR CONTROLADORES
// ==========================================

module.exports = {
  obtenerProductos,
  crearProducto,
  actualizarProducto,
  cambiarEstadoProducto,
  eliminarProducto
};
