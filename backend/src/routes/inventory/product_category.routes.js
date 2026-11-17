
const express = require("express");

const ProductCategoryController = require(
  "../../controllers/inventory/product_category.controller"
);

const router = express.Router();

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
