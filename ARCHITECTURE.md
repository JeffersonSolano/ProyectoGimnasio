# Sistema de Gestión de Gimnasio - Arquitectura

## Descripción general

El proyecto tiene dos aplicaciones que trabajan juntas:

- **`backend/`**: API con **Node.js + Express** que se conecta a **MongoDB**. Es el servidor: la única parte que accede a la base de datos.
- **`lib/`**: aplicación **Flutter** (móvil, web, desktop) que ven los usuarios. Se comunica con el backend por HTTP.

**Flutter nunca habla directamente con MongoDB**: siempre pasa por el backend, que es donde se aplican seguridad, validaciones y reglas de negocio.

## Estructura general

```
proyecto_gimnasio/
├── backend/                  # API del servidor (Node.js + Express + MongoDB)
│   ├── src/
│   │   ├── config/           # Conexión a MongoDB y variables de entorno
│   │   ├── controllers/      # Controladores HTTP por módulo
│   │   ├── models/           # Esquemas de MongoDB por entidad
│   │   ├── routes/           # Endpoints de la API por módulo
│   │   ├── services/         # Lógica de negocio por módulo
│   │   ├── middleware/       # Auth, autorización, validación, errores, uploads
│   │   └── utils/            # Utilidades reutilizables
│   ├── tests/                # Pruebas del backend
│   └── docs/                 # Documentación de la API
│
├── lib/                      # Aplicación Flutter
│   ├── core/                 # Tema, red, errores, rutas, constantes (transversal)
│   ├── features/             # Módulos funcionales (Clean Architecture)
│   ├── shared/               # Widgets y providers reutilizables
│   └── main.dart             # Punto de entrada
│
├── assets/                   # Imágenes, íconos y fuentes
├── test/                     # Pruebas de Flutter
└── android/ ios/ web/ ...    # Configuración por plataforma
```

## ¿Para qué sirve `features/`?

`lib/features/` contiene **una carpeta por cada funcionalidad del sistema**. Cada feature agrupa todo lo necesario para que esa funcionalidad exista: sus pantallas, sus estados, sus reglas y su forma de obtener datos.

Features actuales: `auth`, `client`, `plan`, `membership`, `payment`, `class_type`, `class_schedule`, `physical_progress`, `inventory`, `report`, `portal`.

**Ventajas:**

- El equipo puede trabajar en paralelo sin pisarse (una persona en `inventory/`, otra en `payment/`).
- Un error en una feature no rompe las demás.
- Agregar una funcionalidad nueva = crear una carpeta con la misma estructura, sin tocar las existentes.

Esto cumple **RNF-12** (separar interfaz, lógica y datos) y **RNF-13** (código organizado por módulos).

## Diferencia entre `features/` (Flutter) y `backend/` (Node.js)

Ambos trabajan sobre el mismo dominio (clientes, pagos, membresías...), pero en **capas distintas**:

| | `backend/` | `lib/features/` |
|---|---|---|
| Qué es | El servidor, la "fuente de verdad" | La app que ve el usuario |
| Dónde corre | Servidor | Dispositivo/navegador del usuario |
| Accede a MongoDB | Sí | No, nunca |
| Su trabajo | Recibir HTTP, validar, aplicar reglas de negocio, guardar datos | Mostrar pantallas, capturar datos, manejar estados visuales |
| Lenguaje | JavaScript (Node.js) | Dart (Flutter) |

**Analogía:** backend = cocina, Flutter = menú y mesero, MongoDB = nevera. El cliente nunca abre la nevera: pide al mesero, que lo confirma con la cocina.

## ¿Para qué sirven los controllers si ya existen las features?

Son capas diferentes del mismo flujo. Ejemplo: "registrar un cliente".

```
1. Recepcionista llena el formulario → ClientPage (presentation)
2. ClientBloc recibe el evento y emite estados (loading, error, éxito)
3. CreateClientUseCase decide la acción de negocio
4. ClientRepositoryImpl pide los datos al backend (POST /api/clients)
5. client.routes.js recibe la petición en la URL
6. Middleware verifica autenticación y rol (auth + authorization)
7. ClientController lee la petición HTTP y llama al servicio
8. ClientService aplica las reglas (código único de 8 dígitos, cuenta de acceso)
9. Client model guarda el documento en MongoDB
10. La respuesta vuelve hasta Flutter y se actualiza la pantalla
```

**No se duplican:** el *use case* de Flutter decide *qué* quiere el usuario; el *controller* del backend decide *cómo* responder la petición HTTP. Uno vive en la app del usuario; el otro, en el servidor.

**¿Por qué no poner todo en el controller?** Porque un controller que contiene consultas, validaciones y reglas se vuelve gigante e imposible de probar. Separando controller (HTTP), service (negocio), model (datos) y middleware (seguridad), cada clase tiene una sola responsabilidad.

## Estructura interna de cada feature de Flutter

Cada carpeta en `lib/features/` sigue **Clean Architecture** con tres capas:

```
lib/features/client/
├── data/                  # CAPA DE DATOS
│   ├── models/            # ClientModel: convierte JSON de la API en objetos Dart
│   ├── repositories/      # ClientRepositoryImpl: implementación concreta
│   └── sources/           # RemoteDataSource (API) y LocalDataSource (cache)
│
├── domain/                # CAPA DE DOMINIO (Dart puro, sin Flutter ni HTTP)
│   ├── entities/          # ClientEntity: qué ES un cliente en el negocio
│   ├── repositories/      # ClientRepository: QUÉ operaciones existen (interfaz)
│   └── usecases/          # CreateClientUseCase, GetClientUseCase, etc.
│
└── presentation/          # CAPA DE PRESENTACIÓN (lo que ve el usuario)
    ├── pages/             # ClientPage: la pantalla
    ├── widgets/           # Widgets específicos de la feature
    └── bloc/              # ClientBloc + ClientEvent + ClientState: manejo de estado
```

- **data/models**: DTOs que convierten JSON en objetos Dart.
- **data/sources**: de dónde salen los datos (API remota o almacenamiento local).
- **data/repositories**: puente entre dominio y fuentes; si cambia el backend, solo se toca esta clase.
- **domain/entities**: conceptos del negocio sin depender de HTTP ni Flutter.
- **domain/repositories**: contratos que definen las operaciones disponibles.
- **domain/usecases**: una acción de negocio por clase (registrar, consultar, eliminar).
- **presentation/bloc**: BLoC maneja el estado — *Event* (algo pasó), *Bloc* (decide qué hacer), *State* (cómo se ve la pantalla).

## Estructura interna del backend (Node.js)

Cada módulo sigue el patrón **MVC + Services**:

```
backend/src/controllers/client/client.controller.js   # HTTP ↔ lógica
backend/src/routes/client/client.routes.js             # URLs y middlewares
backend/src/services/client/client.service.js          # Reglas del negocio
backend/src/models/client/client.model.js              # Esquema en MongoDB
```

**Flujo de una petición:**

```
Petición HTTP → routes → middleware (auth, rol, validación)
            → controller → service → model → MongoDB
            → ResponseUtil → respuesta JSON
```

| Carpeta | Responsabilidad |
|---|---|
| `config/` | Conexión a MongoDB y variables de entorno (secretos nunca en el código) |
| `controllers/` | Traducen HTTP ↔ lógica; sin consultas a MongoDB |
| `routes/` | Solo declaran qué URL existe y quién la atiende |
| `services/` | Reglas del negocio: vencimientos, stock, códigos únicos, aprobaciones |
| `models/` | Esquemas Mongoose: campos y validaciones de cada documento |
| `middleware/auth` | Verifica el token JWT: "¿quién eres?" |
| `middleware/authorization` | Verifica el rol: "¿puedes hacer esto?" (RF-03, RNF-04, RNF-05) |
| `middleware/validation` | Valida los datos recibidos |
| `middleware/error` | Captura errores y responde de forma consistente |
| `middleware/upload` | Recibe comprobantes de pago adjuntos (RF-16) |
| `services/storage/` | Almacena comprobantes con acceso restringido (RNF-14) |
| `utils/` | Helpers: respuestas, paginación, fechas |

## Carpetas compartidas de Flutter

- **`lib/core/`**: todo lo transversal — `constants/` (URLs de la API), `theme/` (`AppTheme`, `AppColors`), `network/` (`ApiClient`, `ApiResponse`), `errors/` (jerarquía de excepciones), `routes/` (`AppRoutes`), `utils/`.
- **`lib/shared/`**: componentes visuales reutilizables — `widgets/` (`AppButton`, `AppTextField`, `AppLoadingIndicator`), `components/` (`AppCard`, `AppDialog`, `AppSnackbar`), `providers/` (`ThemeProvider`, `LocaleProvider`).

**Regla práctica:** si un widget se usa en más de una feature → `shared/`; si solo lo usa una feature → `features/<nombre>/presentation/widgets/`.

## Principios

1. **Responsabilidad única**: cada clase y carpeta tiene una sola razón para cambiar.
2. **Seguridad en el servidor**: los roles se verifican en el backend (RNF-04, RNF-05), no solo ocultando botones en Flutter.
3. **Dominio puro en Flutter**: `domain/` no importa Flutter ni HTTP; es fácil de probar.
4. **Consistencia**: backend y Flutter usan los mismos nombres de módulo y estructura equivalente.
5. **Escalabilidad**: feature nueva = carpeta nueva con `data/domain/presentation`; módulo nuevo del backend = `controller + service + routes + models`.


## Infraestructura compartida implementada

El proyecto utiliza una única API REST desarrollada con Node.js y Express.

La conexión con MongoDB Atlas se administra mediante Mongoose y variables de entorno.

### Configuración del backend

Los archivos principales son:

- `backend/src/config/environment.js`: carga y valida las variables de entorno.
- `backend/src/config/database.js`: establece la conexión con MongoDB Atlas.
- `backend/src/app.js`: configura Express y registra las rutas y middlewares.
- `backend/src/server.js`: inicia la conexión y el servidor HTTP.

La configuración privada se almacena en `backend/.env`, que no debe incluirse en Git.

### Modelos Mongoose definitivos

El sistema utiliza exactamente once modelos principales:

| Modelo | Colección MongoDB |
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

Las variantes de productos y los detalles de ventas son subdocumentos dentro de sus respectivos modelos.

No se requieren colecciones independientes para reportes, historial de membresías o asignaciones permanentes de entrenadores.

### Bases de datos de desarrollo

MongoDB Atlas contiene cinco bases de datos:

- `gimnasio_modulo1`
- `gimnasio_modulo2`
- `gimnasio_modulo3`
- `gimnasio_modulo4`
- `gimnasio_integracion`

Cada integrante utiliza su propia base de datos durante el desarrollo.

La base `gimnasio_integracion` está destinada a comprobar el funcionamiento conjunto de los módulos.

Todas comparten la estructura inicial de once colecciones, índices y validadores.

### Manejo de errores

El archivo `backend/src/middleware/error/error.middleware.js` proporciona:

- Respuestas HTTP 404 para rutas inexistentes.
- Manejo centralizado de errores.
- Respuestas JSON consistentes.
- Protección frente a la exposición de errores internos.

Los nuevos endpoints deben registrarse en `app.js` antes de los middlewares de errores.

### Almacenamiento de comprobantes

Los comprobantes de pago se almacenarán en un servicio externo de archivos con acceso restringido.

MongoDB únicamente conservará su referencia mediante el campo `comprobanteUrl`.

El backend deberá validar el archivo y controlar el acceso a los comprobantes.

### Responsabilidades del equipo

Cada integrante desarrollará las rutas, controladores, servicios y pantallas Flutter correspondientes a su módulo.

Los once modelos Mongoose y la configuración inicial de Express son compartidos.

Las modificaciones a la infraestructura común deben coordinarse para evitar conflictos.

### Estado de implementación

La infraestructura inicial incluye:

- Conexión funcional con MongoDB Atlas.
- Once modelos Mongoose.
- Verificación de trece referencias entre modelos.
- Servidor Express funcional.
- Endpoint de comprobación `/api/health`.
- Manejo básico de errores.
- Pruebas iniciales de modelos e integración.

La implementación de autenticación, autorización, reglas de negocio y endpoints específicos corresponde a las siguientes etapas de desarrollo.
