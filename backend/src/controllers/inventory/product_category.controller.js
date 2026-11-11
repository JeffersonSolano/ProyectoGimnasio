
const ProductCategoryService = require(
  "../../services/inventory/product_category.service"
);

class ProductCategoryController {

  // Obtener todas las categorías
  static async obtenerCategorias(req, res, next) {
    try {
      const categorias =
        await ProductCategoryService.obtenerCategorias();

      return res.status(200).json({
        success: true,
        data: categorias
      });

    } catch (error) {
      next(error);
    }
  }

  // Crear una categoría
  static async crearCategoria(req, res, next) {
    try {
      const categoria =
        await ProductCategoryService.crearCategoria(req.body);

      return res.status(201).json({
        success: true,
        message: "Categoría creada correctamente",
        data: categoria
      });

    } catch (error) {
      next(error);
    }
  }

  // Actualizar una categoría
  static async actualizarCategoria(req, res, next) {
    try {
      const categoria =
        await ProductCategoryService.actualizarCategoria(
          req.params.id,
          req.body
        );

      return res.status(200).json({
        success: true,
        message: "Categoría actualizada correctamente",
        data: categoria
      });

    } catch (error) {
      next(error);
    }
  }


  // Activar o desactivar una categoría
  static async cambiarEstadoCategoria(req, res, next) {
    try {
      const categoria =
        await ProductCategoryService.cambiarEstadoCategoria(
          req.params.id,
          req.body?.activo
        );

      return res.status(200).json({
        success: true,
        message: categoria.activo
          ? "Categoría activada correctamente"
          : "Categoría desactivada correctamente",
        data: categoria
      });

    } catch (error) {
      next(error);
    }
  }



  // Eliminar una categoría
  static async eliminarCategoria(req, res, next) {
    try {
      const categoria =
        await ProductCategoryService.eliminarCategoria(
          req.params.id
        );

      return res.status(200).json({
        success: true,
        message: "Categoría eliminada correctamente",
        data: categoria
      });

    } catch (error) {
      next(error);
    }
  }



}

module.exports = ProductCategoryController;
