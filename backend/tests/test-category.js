
const mongoose = require("mongoose");

const DatabaseConfig = require("../src/config/database");

const ProductCategory = require(
  "../src/models/product_category/product_category.model"
);

async function probarModelo() {
  try {
    // 1. Conectarnos a nuestra base de MongoDB Atlas.
    await DatabaseConfig.connect();

    // 2. Consultar las categorías existentes.
    const categorias = await ProductCategory.find().lean();

    // 3. Mostrar el resultado.
    console.log("Modelo utilizado:", ProductCategory.modelName);
    console.log("Colección consultada:", ProductCategory.collection.name);
    console.log("Categorías encontradas:", categorias.length);

    console.log("Consulta realizada correctamente.");

  } catch (error) {
    console.error("Error durante la prueba:", error.message);
    process.exitCode = 1;

  } finally {
    // 4. Cerrar la conexión al terminar.
    await mongoose.disconnect();
  }
}

probarModelo();
