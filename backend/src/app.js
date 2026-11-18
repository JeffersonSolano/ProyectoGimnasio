const express = require('express');
const cors = require('cors');
const ErrorMiddleware = require('./middleware/error/error.middleware');
const authRoutes = require('./routes/auth/auth.routes');
const userRoutes = require('./routes/user/user.routes');

// Rutas del módulo de inventario (categorías de productos)
const productCategoryRoutes = require(
  './routes/inventory/product_category.routes'
);

// Rutas del módulo de inventario (productos)
const productRoutes = require(
  './routes/inventory/product.routes'
);

// Crear la aplicación Express
const app = express();

// ==========================================
// CONFIGURACIÓN GENERAL
// ==========================================

// Permitir peticiones desde la aplicación Flutter (web, escritorio y móvil)
app.use(cors());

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

// Autenticación y sesión (HU-02)
app.use('/api/auth', authRoutes);

// Usuarios/empleados (HU-01)
app.use('/api/usuarios', userRoutes);

// Módulo de inventario: categorías de productos
app.use('/api/categorias', productCategoryRoutes);

// Módulo de inventario: productos
app.use('/api/productos', productRoutes);

// Aquí los demás integrantes registren sus rutas.

// ==========================================
// MANEJO DE ERRORES
// ==========================================

// Manejar rutas inexistentes
app.use(ErrorMiddleware.notFound);

// Manejar errores de la aplicación
app.use(ErrorMiddleware.handle);

// Exportar la aplicación
module.exports = app;
