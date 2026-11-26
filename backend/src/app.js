const express = require('express');
const cors = require('cors');
const ErrorMiddleware = require('./middleware/error/error.middleware');
const authRoutes = require('./routes/auth/auth.routes');
const userRoutes = require('./routes/user/user.routes');
const clientRoutes = require('./routes/client/client.routes');
const classScheduleRoutes = require('./routes/class_schedule/class_schedule.routes');
const planRoutes = require('./routes/plan/plan.routes');
const membershipRoutes = require('./routes/membership/membership.routes');

// Rutas del módulo de inventario (categorías de productos)
const productCategoryRoutes = require(
  './routes/inventory/product_category.routes'
);

// Rutas del módulo de inventario (productos)
const productRoutes = require(
  './routes/inventory/product.routes'
);
// Rutas del módulo de ventas
const saleRoutes = require(
  './routes/inventory/sale.routes'
);
// Rutas del módulo 3
const physicalProgressRoutes = require(
  './routes/physical_progress/physical_progress.routes'
);
const portalRoutes = require('./routes/portal/portal.routes');
const classTypeRoutes = require('./routes/class_type/class_type.routes');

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
app.use('/api/clientes', clientRoutes);
// Módulo de inventario: categorías de productos
app.use('/api/categorias', productCategoryRoutes);

// Módulo de inventario: productos
app.use('/api/productos', productRoutes);
// Módulo de ventas
app.use('/api/ventas', saleRoutes);
// Módulo 3: Revisiones de progreso físico
app.use('/api', physicalProgressRoutes);

// Módulo 3: Portal del cliente y solicitudes de pago
app.use('/api', portalRoutes);

// Módulo de clases: tipos de clase (HU-12)
app.use('/api/tipos-clase', classTypeRoutes);

// Módulo de clases: horarios semanales (HU-13)
app.use('/api/horarios', classScheduleRoutes);

// Módulo de planes y membresías (HU-08/HU-10)
app.use('/api/planes', planRoutes);
app.use('/api', membershipRoutes);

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
