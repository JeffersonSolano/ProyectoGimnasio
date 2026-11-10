
# Sistema de Gestión de Gimnasio

Proyecto universitario desarrollado por un equipo de cuatro integrantes.

El sistema permitirá gestionar usuarios, clientes, membresías, pagos, clases grupales, progreso físico, productos, inventario y ventas.

## 1. Tecnologías utilizadas

- Frontend: Flutter (Dart).
- Backend: Node.js + Express.
- Base de datos: MongoDB Atlas.
- ODM: Mongoose.
- Control de versiones: Git y GitHub.
- Entorno de desarrollo: Visual Studio Code u otro editor compatible.

## 2. Arquitectura del sistema

El sistema utiliza una API REST compartida.

Flutter se comunica mediante HTTP con Express, mientras que Mongoose permite acceder a MongoDB Atlas.

Flujo de comunicación:

    Flutter
       |
       | HTTP / JSON
       v
    Node.js + Express
       |
       v
    Mongoose
       |
       v
    MongoDB Atlas

Flutter nunca accede directamente a MongoDB.

Las validaciones, autorizaciones y reglas de negocio se implementan en el backend.

Para conocer la organización detallada del código, consultar `ARCHITECTURE.md`.

## 3. Organización del proyecto

    ProyectoGimnasio/
    ├── backend/
    │   ├── src/
    │   │   ├── config/
    │   │   ├── controllers/
    │   │   ├── middleware/
    │   │   ├── models/
    │   │   ├── routes/
    │   │   ├── services/
    │   │   ├── utils/
    │   │   ├── app.js
    │   │   └── server.js
    │   ├── tests/
    │   ├── .env.example
    │   ├── package.json
    │   └── package-lock.json
    ├── lib/
    │   ├── core/
    │   ├── features/
    │   ├── shared/
    │   └── main.dart
    ├── pubspec.yaml
    ├── ARCHITECTURE.md
    └── README.md

## 4. Requisitos para desarrollar

Cada integrante debe contar con:

- Node.js y npm instalados.
- Flutter SDK configurado.
- Git instalado.
- Un editor de código, preferiblemente VS Code.
- Acceso al repositorio de GitHub.
- Credenciales individuales para MongoDB Atlas.

### Terminal de desarrollo

Los comandos pueden ejecutarse utilizando:

- Git Bash.
- PowerShell.
- CMD (Símbolo del sistema).
- Terminal integrada de Visual Studio Code.

No es obligatorio utilizar Git Bash.

En Windows, si PowerShell bloquea la ejecución de `npm`, puede utilizarse `npm.cmd` en su lugar.

## 5. Configuración del backend

### 5.1. Instalar dependencias

Abrir una terminal desde la raíz del proyecto y ejecutar:

```bash
cd backend
npm install
```

Esto instalará las dependencias definidas en `package.json`.

No es necesario ejecutar nuevamente `npm init` ni instalar Express o Mongoose por separado.

En PowerShell, si `npm` está bloqueado:

```powershell
npm.cmd install
```

### 5.2. Configurar MongoDB Atlas

Dentro de `backend/`, crear un archivo llamado `.env`.

Utilizar `.env.example` como referencia:

```dotenv
MONGODB_URI=mongodb+srv://TU_USUARIO:TU_CONTRASENA@TU_CLUSTER/
MONGODB_DB=gimnasio_moduloX
PORT=3000
```

Cada integrante utilizará sus propias credenciales y su base de datos asignada.

Bases disponibles:

| Integrante | Base de datos |
|---|---|
| Módulo 1 | gimnasio_modulo1 |
| Módulo 2 | gimnasio_modulo2 |
| Módulo 3 | gimnasio_modulo3 |
| Módulo 4 | gimnasio_modulo4 |
| Integración | gimnasio_integracion |

Las cinco bases ya cuentan con las once colecciones, índices y validadores iniciales.

La base `gimnasio_integracion` se utilizará para las pruebas conjuntas del equipo, con credenciales específicas para ese entorno.

### 5.3. Seguridad de credenciales

- Nunca subir `.env` a GitHub.
- No escribir contraseñas directamente en el código.
- No compartir cadenas completas de conexión.
- No subir la carpeta `node_modules`.
- Utilizar datos ficticios durante el desarrollo.
- No utilizar cuentas administrativas de Atlas en el backend.

El archivo `.env.example` sí se comparte porque contiene únicamente valores de ejemplo.

### 5.4. Iniciar el servidor

Desde la carpeta `backend`:

```bash
node src/server.js
```

Si todo funciona correctamente, aparecerán mensajes similares a:

    Conectado a MongoDB: gimnasio_moduloX
    Servidor funcionando en http://localhost:3000
    API del gimnasio preparada correctamente.

El servidor debe permanecer ejecutándose mientras se realizan las pruebas.

Para detenerlo, utilizar `Ctrl + C`.

### 5.5. Comprobar la API

Abrir en el navegador:

http://localhost:3000/api/health

Respuesta esperada:

```json
{
  "success": true,
  "message": "API del gimnasio funcionando correctamente"
}
```

Si aparece esta respuesta, Express está recibiendo peticiones HTTP correctamente.

## 6. Modelos de MongoDB

El backend utiliza once modelos Mongoose compartidos.

| Modelo Mongoose | Colección MongoDB |
|---|---|
| User | usuarios |
| Client | clientes |
| Plan | planes |
| Subscription | suscripciones |
| PaymentRequest | solicitudesPago |
| ClassType | tiposClase |
| ClassSchedule | horarios |
| ProgressReview | revisionesProgreso |
| ProductCategory | categoriasProducto |
| Product | productos |
| Sale | ventas |

Los modelos se encuentran en `backend/src/models/`.

### Consideraciones importantes

- Las variantes de productos son subdocumentos dentro de `productos`.
- Los detalles de ventas son subdocumentos dentro de `ventas`.
- El historial de membresías se conserva en `suscripciones`.
- Los reportes se generan mediante consultas a los datos existentes.
- Los comprobantes de pago se almacenarán externamente.
- MongoDB conservará únicamente la referencia del comprobante mediante `comprobanteUrl`.

No deben crearse colecciones adicionales sin coordinación previa.

Los modelos compartidos ya contienen validaciones iniciales, pero las reglas de negocio deben implementarse en los servicios correspondientes.

## 7. Distribución de responsabilidades

El proyecto se divide en cuatro módulos funcionales.

### Módulo 1: Administración y membresías

Responsabilidades:

- Administración de usuarios.
- Autenticación y autorización.
- Registro y gestión de clientes.
- Planes de membresía.
- Suscripciones y renovaciones.
- Solicitudes de pago.
- Confirmación de pagos y vencimientos.

### Módulo 2: Clases grupales

Responsabilidades:

- Gestión de tipos de clases.
- Creación y modificación de horarios.
- Asignación de entrenadores a horarios.
- Validación de horarios superpuestos.
- Consulta de clases disponibles.

### Módulo 3: Progreso y portal del cliente

Responsabilidades:

- Registro de revisiones de progreso.
- Consulta del historial de mediciones.
- Observaciones de entrenadores.
- Visualización del progreso.
- Portal de consulta del cliente.

### Módulo 4: Inventario y ventas

Responsabilidades:

- Categorías de productos.
- Registro y gestión de productos.
- Productos con variantes.
- Control de existencias.
- Registro de ventas.
- Descuento seguro del inventario.
- Reportes correspondientes.

Cada integrante desarrollará el frontend Flutter y el backend correspondiente a su módulo.

Todos trabajarán sobre una sola API Express y compartirán los mismos modelos Mongoose.

## 8. Arquitectura interna del backend

El backend sigue una organización MVC + Services.

Flujo general:

    Petición HTTP
          |
          v
        Routes
          |
          v
      Middleware
          |
          v
      Controller
          |
          v
       Service
          |
          v
        Model
          |
          v
      MongoDB Atlas

Responsabilidades:

- `routes/`: definición de endpoints HTTP.
- `controllers/`: recepción de peticiones y respuestas.
- `services/`: implementación de reglas de negocio.
- `models/`: esquemas y validaciones Mongoose.
- `middleware/`: seguridad, validación y manejo de errores.
- `config/`: conexión con MongoDB y variables de entorno.
- `utils/`: funcionalidades reutilizables.

### Registro de rutas

Los nuevos módulos deben registrar sus rutas en:

`backend/src/app.js`

Las rutas deben colocarse antes de los middlewares de manejo de errores.

Cada integrante será responsable de implementar sus propios endpoints.

### Middleware compartido

Actualmente está implementado el manejo básico de errores.

La autenticación, autorización, validación de peticiones y carga de archivos deberán completarse e integrarse durante el desarrollo de los módulos correspondientes.

## 9. Arquitectura de Flutter

Flutter utiliza una organización por funcionalidades dentro de `lib/features/`.

Cada funcionalidad se divide en:

    feature/
    ├── data/
    │   ├── models/
    │   ├── repositories/
    │   └── sources/
    ├── domain/
    │   ├── entities/
    │   ├── repositories/
    │   └── usecases/
    └── presentation/
        ├── pages/
        ├── widgets/
        └── bloc/

Las pantallas de Flutter se comunican con el backend utilizando HTTP.

Flutter no debe contener credenciales de MongoDB ni conectarse directamente a Atlas.

## 10. Pruebas disponibles

Desde la carpeta `backend`:

### Consulta de categorías

```bash
node tests/test-category.js
```

### Verificación de referencias entre modelos

```bash
node tests/test-model-references.js
```

Esta prueba comprueba que las referencias de Mongoose apunten a modelos registrados.

### Integración con MongoDB Atlas

```bash
node tests/test-plan-integration.js
```

Esta prueba realiza una inserción temporal, consulta el documento y ejecuta su limpieza.

Está restringida a `gimnasio_modulo4` y no debe ejecutarse contra otras bases sin adaptar y revisar el código.

Si la limpieza falla, puede quedar un documento temporal que deberá revisarse.

Estas pruebas iniciales no sustituyen las pruebas funcionales e integrales de cada módulo.

## 11. Trabajo colaborativo con Git

Cada integrante debe trabajar en una rama propia para desarrollar su módulo.

Recomendaciones:

1. Actualizar el repositorio antes de comenzar a trabajar.
2. Crear una rama para el desarrollo de su módulo.
3. Realizar commits de los avances.
4. Revisar los cambios antes de integrarlos.
5. Coordinar las modificaciones a archivos compartidos.
6. Evitar subir archivos privados o dependencias instaladas.

No modificar los modelos Mongoose compartidos sin comunicarlo al equipo.

La integración a `main` se realizará de forma coordinada, después de comprobar que los cambios funcionan correctamente.

## 12. Estado actual del proyecto

### Infraestructura inicial implementada

- Conexión Node.js con MongoDB Atlas.
- Once modelos Mongoose compartidos.
- Trece referencias de modelos verificadas.
- Servidor Express funcional.
- Endpoint `/api/health`.
- Middleware básico de manejo de errores.
- Configuración mediante variables de entorno.
- Pruebas iniciales de modelos y conexión.
- Prueba real de integración del modelo Plan.

### Funcionalidades pendientes

- Autenticación y autorización completa.
- Endpoints específicos de los módulos.
- Controladores y servicios funcionales.
- Validaciones completas de reglas de negocio.
- Integración del frontend Flutter con la API.
- Almacenamiento privado de comprobantes.
- Pruebas funcionales y de integración completas.
- Integración final de los módulos desarrollados por el equipo.

## 13. Consideraciones finales

La infraestructura inicial proporciona una base compartida para el desarrollo de los cuatro módulos.

Cada integrante deberá implementar las funcionalidades de su módulo respetando los modelos, la arquitectura y las reglas de negocio acordadas.

Cualquier modificación de la infraestructura común debe coordinarse para mantener la compatibilidad entre los módulos.
