
const EnvironmentConfig = require('./config/environment');
const DatabaseConfig = require('./config/database');
const app = require('./app');

//Puerto donde funciona la API
const PORT = process.env.PORT || 3000;

async function iniciarServidor() {
  try {
    // Conectar primero con MongoDB Atlas
    await DatabaseConfig.connect();

    // Iniciar servidor HTTP
    app.listen(PORT, () => {
      console.log(`Servidor funcionando en http://localhost:${PORT}`);
      console.log('API del gimnasio preparada correctamente.');
    });

  } catch (error) {
    console.error('No se pudo iniciar el backend:', error.message);
    process.exitCode = 1;
  }
}

iniciarServidor();
