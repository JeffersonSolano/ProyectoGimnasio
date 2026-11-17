
const express = require('express');

const router = express.Router();

const productController = require('../../controllers/inventory/product.controller');

// Obtener todos los productos
router.get('/', productController.obtenerProductos);

module.exports = router;
