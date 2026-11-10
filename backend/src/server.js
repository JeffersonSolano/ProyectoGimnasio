
const DatabaseConfig = require("./config/database");

async function iniciarServidor() {
  try {
    // Establecer conexión con MongoDB Atlas.
    await DatabaseConfig.connect();

    console.log("Backend preparado correctamente.");

  } catch (error) {
    console.error("No se pudo iniciar el backend.");
    process.exitCode = 1;
  }
}

iniciarServidor();
