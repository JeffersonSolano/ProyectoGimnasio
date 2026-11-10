
const mongoose = require("mongoose");
const EnvironmentConfig = require("./environment");

class DatabaseConfig {

  static async connect() {
    // Comprobar que existan las variables de conexión.
    EnvironmentConfig.validate();

    try {
      // Conectarnos a la base de datos asignada.
      await mongoose.connect(
        EnvironmentConfig.mongoUri,
        {
          dbName: EnvironmentConfig.mongoDatabase
        }
      );

      console.log(
        `Conectado a MongoDB: ${mongoose.connection.name}`
      );

    } catch (error) {
      console.error(
        "Error al conectar con MongoDB:",
        error.message
      );

      throw error;
    }
  }

}

module.exports = DatabaseConfig;
