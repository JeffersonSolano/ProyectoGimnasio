
const express = require('express');
const ErrorMiddleware = require('./middleware/error/error.middleware');

// Crear la aplicación Express
const app = express();

// Permitir recibir datos JSON
app.use(express.json());

// Ruta para comprobar el funcionamiento de la API
app.get('/api/health', (req, res) => {
  res.status(200).json({
    success: true,
    message: 'API del gimnasio funcionando correctamente'
  });
});

// Aquí cada integrante registrará las rutas de su módulo.
// Ejemplo futuro:
// app.use('/api/clientes', clientRoutes);

// Manejar rutas inexistentes
app.use(ErrorMiddleware.notFound);

// Manejar errores de la aplicación
app.use(ErrorMiddleware.handle);

// Exportar la aplicación
module.exports = app;
