
const express = require("express");

const ProductController = require(
  "../../controllers/inventory/product.controller"
);

const AuthMiddleware = require(
  "../../middleware/auth/auth.middleware"
);

const AuthorizationMiddleware = require(
  "../../middleware/authorization/authorization.middleware"
);

const router = express.Router();

// ==========================================
// AUTENTICACIÓN Y AUTORIZACIÓN
// ==========================================

router.use(AuthMiddleware.authenticate);

router.use(
  AuthorizationMiddleware.requirePermission("products.manage")
);


// ==========================================
// RUTAS DE PRODUCTOS
// ==========================================

// GET: Obtener todos los productos
router.get(
  "/",
  ProductController.obtenerProductos
);

// POST: Crear un nuevo producto
router.post(
  "/",
  ProductController.crearProducto
);

// PUT: Actualizar un producto existente
router.put(
  "/:id",
  ProductController.actualizarProducto
);


// PATCH: Activar o desactivar un producto
router.patch(
  "/:id/estado",
  ProductController.cambiarEstadoProducto
);


//
// ==========================================
// ELIMINAR PRODUCTO
// ==========================================
//

// DELETE: Eliminar definitivamente un producto
router.delete(
  "/:id",
  ProductController.eliminarProducto
);


module.exports = router;
