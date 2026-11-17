
const express = require('express');
const cors = require('cors');
const ErrorMiddleware = require('./middleware/error/error.middleware');
const authRoutes = require('./routes/auth/auth.routes');
const userRoutes = require('./routes/user/user.routes');

// Crear la aplicación Express
const app = express();

// Permitir recibir datos JSON
app.use(express.json());

// Permitir peticiones desde la aplicación Flutter (web, escritorio y móvil)
app.use(cors());

// Ruta para comprobar el funcionamiento de la API
app.get('/api/health', (req, res) => {
  res.status(200).json({
    success: true,
    message: 'API del gimnasio funcionando correctamente'
  });
});

// Rutas de autenticación y sesión (HU-02)
app.use('/api/auth', authRoutes);

// Rutas del módulo de usuarios/empleados (HU-01)
app.use('/api/usuarios', userRoutes);

// Aquí cada integrante registrará las rutas de su módulo.
// Ejemplo futuro:
// app.use('/api/clientes', clientRoutes);

// Manejar rutas inexistentes
app.use(ErrorMiddleware.notFound);

// Manejar errores de la aplicación
app.use(ErrorMiddleware.handle);

// Exportar la aplicación
module.exports = app;
