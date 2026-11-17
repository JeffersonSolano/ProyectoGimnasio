
const path = require("node:path");
const dotenv = require("dotenv");

// Leer el archivo backend/.env
dotenv.config({
  path: path.resolve(__dirname, "../../.env")
});

class EnvironmentConfig {

  static get mongoUri() {
    return process.env.MONGODB_URI;
  }

  static get mongoDatabase() {
    return process.env.MONGODB_DB;
  }

  static get jwtSecret() {
    return process.env.JWT_SECRET;
  }

  static get jwtExpiresIn() {
    return process.env.JWT_EXPIRES_IN || '8h';
  }

  static validate() {
    if (!this.mongoUri) {
      throw new Error(
        "Falta MONGODB_URI en el archivo .env"
      );
    }

    if (!this.mongoDatabase) {
      throw new Error(
        "Falta MONGODB_DB en el archivo .env"
      );
    }
  }
}

module.exports = EnvironmentConfig;
