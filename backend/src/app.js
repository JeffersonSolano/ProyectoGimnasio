
const express = require('express');
const ErrorMiddleware = require('./middleware/error/error.middleware');

// Importar las rutas de categorías de productos
const productCategoryRoutes = require('./routes/inventory/product_category.routes');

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

// ==========================================
// REGISTRO DE RUTAS DE LOS MÓDULOS
// ==========================================

// Módulo 4: Categorías de productos
app.use('/api/categorias', productCategoryRoutes);

// Aquí los demás integrantes registrarán las rutas de sus módulos.
// Ejemplo futuro:
// app.use('/api/clientes', clientRoutes);

// ==========================================
// MANEJO DE ERRORES
// ==========================================

// Manejar rutas inexistentes
app.use(ErrorMiddleware.notFound);

// Manejar errores de la aplicación
app.use(ErrorMiddleware.handle);

// Exportar la aplicación
module.exports = app;
