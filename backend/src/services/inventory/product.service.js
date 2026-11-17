
const Product = require('../../models/product/product.model');

// Obtener todos los productos
async function obtenerProductos() {

  const productos = await Product.find()
    .sort({ nombre: 1 })
    .lean();

  return productos.map(producto => ({
    ...producto,
    precio: producto.precio.toString()
  }));

}

module.exports = {
  obtenerProductos
};
