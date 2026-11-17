
const mongoose = require("mongoose");

const DatabaseConfig = require("../src/config/database");

const ProductCategory = require(
  "../src/models/product_category/product_category.model"
);

const Product = require(
  "../src/models/product/product.model"
);

const API_URL = "http://localhost:3000/api/categorias";

async function ejecutarPrueba() {
  let categoriaId = null;
  let productoId = null;
  let pruebaExitosa = false;

  try {
    // 1. Conectarnos a MongoDB Atlas
    await DatabaseConfig.connect();

    // Evitar ejecutar la prueba en otra base de datos
    if (mongoose.connection.name !== "gimnasio_modulo4") {
      throw new Error(
        "Esta prueba solo puede ejecutarse en gimnasio_modulo4"
      );
    }

    // 2. Crear una categoría temporal
    const categoria = await ProductCategory.create({
      nombre: `PRUEBA_PROTECCION_${Date.now()}`,
      descripcion: "Categoría temporal para pruebas",
      activo: true
    });

    categoriaId = categoria._id;

    console.log("Categoría temporal creada.");

    // 3. Crear un producto asociado a la categoría
    const producto = await Product.create({
      nombre: "Agua de prueba",
      descripcion: "Producto temporal",
      categoriaId: categoria._id,
      precio: mongoose.Types.Decimal128.fromString("1000.00"),
      activo: true,
      manejaVariantes: false,
      stock: 10
    });

    productoId = producto._id;

    console.log("Producto temporal creado.");

    // 4. Intentar eliminar la categoría por medio de la API
    const respuesta = await fetch(
      `${API_URL}/${categoriaId}`,
      { method: "DELETE" }
    );

    const resultado = await respuesta.json();

    console.log("Código HTTP recibido:", respuesta.status);
    console.log("Respuesta de la API:", resultado.message);

    // 5. Comprobar que la API rechazó la eliminación
    if (respuesta.status !== 409) {
      throw new Error(
        "La API no rechazó correctamente la eliminación."
      );
    }

    // 6. Comprobar que la categoría sigue existiendo
    const categoriaConservada =
      await ProductCategory.findById(categoriaId);

    if (!categoriaConservada) {
      throw new Error(
        "La categoría fue eliminada incorrectamente."
      );
    }

    pruebaExitosa = true;

    console.log(
      "PRUEBA EXITOSA: La categoría quedó protegida."
    );

  } catch (error) {
    console.error("ERROR EN LA PRUEBA:", error.message);
    process.exitCode = 1;

  } finally {
    // 7. Limpiar solamente los documentos temporales
    try {
      if (productoId) {
        await Product.deleteOne({ _id: productoId });
        console.log("Producto temporal eliminado.");
      }

      if (categoriaId) {
        await ProductCategory.deleteOne({ _id: categoriaId });
        console.log("Categoría temporal eliminada.");
      }

    } catch (error) {
      console.error("ERROR AL LIMPIAR:", error.message);
      process.exitCode = 1;

    } finally {
      await mongoose.disconnect();
    }
  }

  if (pruebaExitosa && !process.exitCode) {
    console.log("Todas las comprobaciones finalizaron correctamente.");
  }
}

ejecutarPrueba();
