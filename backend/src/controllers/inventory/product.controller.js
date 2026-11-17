
const productService = require('../../services/inventory/product.service');

// Obtener todos los productos
async function obtenerProductos(req, res, next) {

  try {

    const productos = await productService.obtenerProductos();

    return res.status(200).json(productos);

  } catch (error) {

    next(error);

  }

}

module.exports = {
  obtenerProductos
};
