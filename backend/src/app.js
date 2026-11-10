
const express = require('express');

// Crear la aplicación Express
const app = express();

// Permitir recibir datos JSON en las peticiones
app.use(express.json());

// Ruta para comprobar que la API funciona
app.get('/api/health', (req, res) => {
  res.status(200).json({
    success: true,
    message: 'API del gimnasio funcionando correctamente'
  });
});

// Respuesta para rutas que no existen
app.use((req, res) => {
  res.status(404).json({
    success: false,
    message: 'Ruta no encontrada'
  });
});

// Exportar la aplicación
module.exports = app;
