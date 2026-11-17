const express = require("express");

const ProductCategoryController = require(
  "../../controllers/inventory/product_category.controller"
);
const AuthMiddleware = require(
  "../../middleware/auth/auth.middleware"
);
const AuthorizationMiddleware = require(
  "../../middleware/authorization/authorization.middleware"
);

const router = express.Router();

// Todas las operaciones de categorías requieren el permiso
// products.manage (administrador y recepcionista).
router.use(AuthMiddleware.authenticate);
router.use(AuthorizationMiddleware.requirePermission("products.manage"));

// GET: Obtener todas las categorías
router.get(
  "/",
  ProductCategoryController.obtenerCategorias
);

// POST: Crear una nueva categoría
router.post(
  "/",
  ProductCategoryController.crearCategoria
);

// PUT: Actualizar una categoría existente
router.put(
  "/:id",
  ProductCategoryController.actualizarCategoria
);

// PATCH: Activar o desactivar una categoría
router.patch(
  "/:id/estado",
  ProductCategoryController.cambiarEstadoCategoria
);

// DELETE: Eliminar una categoría sin productos asociados
router.delete(
  "/:id",
  ProductCategoryController.eliminarCategoria
);

module.exports = router;
