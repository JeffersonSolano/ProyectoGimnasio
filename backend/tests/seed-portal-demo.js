const bcrypt = require("bcryptjs");
const mongoose = require("mongoose");

const DatabaseConfig = require("../src/config/database");
const User = require("../src/models/user/user.model");
const Client = require("../src/models/client/client.model");
const Plan = require("../src/models/plan/plan.model");
const Subscription = require("../src/models/membership/membership.model");
const PaymentRequest = require(
  "../src/models/renewal_request/renewal_request.model"
);
const ComprobantesDemo = require("./comprobantes-demo");

const { Decimal128 } = mongoose.Types;

const [anio, mes, dia] = new Intl.DateTimeFormat("en-CA", {
  timeZone: "America/Costa_Rica"
}).format(new Date()).split("-").map(Number);

const diaRelativo = (dias) => new Date(Date.UTC(anio, mes - 1, dia + dias));

const momentoRelativo = (dias) =>
  new Date(Date.UTC(anio, mes - 1, dia + dias, 16, 30));

// Contraseña de las cuentas de demostración (solo para pruebas locales)
const PASSWORD_DEMO = "Demo1234";

// Crea la cuenta o, si existe sin contraseña, le asigna la de demostración
async function obtenerUsuario(datos) {
  const passwordHash = await bcrypt.hash(PASSWORD_DEMO, 12);
  const existente = await User.findOne({ correo: datos.correo })
    .select("+passwordHash");

  if (!existente) {
    return User.create({ ...datos, activo: true, passwordHash });
  }

  if (!existente.passwordHash) {
    existente.passwordHash = passwordHash;
    await existente.save();
  }

  return existente;
}

async function obtenerCliente(usuario, datos) {
  const existente = await Client.findOne({ usuarioId: usuario._id });
  if (existente) return existente;
  return Client.create({ usuarioId: usuario._id, estado: "activo", ...datos });
}

async function obtenerPlan(nombre, duracionMeses, precio, descripcion) {
  const existente = await Plan.findOne({ nombre });
  if (existente) return existente;
  return Plan.create({
    nombre,
    duracionMeses,
    precio: Decimal128.fromString(precio),
    descripcion,
    activo: true
  });
}

function suscripcion(cliente, plan, monto, inicio, fin, extra = {}) {
  return {
    clienteId: cliente._id,
    planId: plan._id,
    fechaInicio: diaRelativo(inicio),
    fechaVencimiento: diaRelativo(fin),
    fechaPago: momentoRelativo(inicio),
    montoPagado: Decimal128.fromString(monto),
    metodoPago: "sinpe",
    estadoPago: "confirmado",
    ...extra
  };
}

async function sembrar() {
  try {
    await DatabaseConfig.connect();

    if (mongoose.connection.name === "gimnasio_integracion") {
      throw new Error(
        "No se deben crear datos simulados en gimnasio_integracion"
      );
    }

    const recepcionista = await obtenerUsuario({
      nombre: "Recepción",
      apellidos: "Demo",
      correo: "recepcion.demo@gimnasio.local",
      rol: "recepcionista"
    });

    const usuarioVigente = await obtenerUsuario({
      nombre: "Cliente",
      apellidos: "Demo",
      correo: "cliente.demo@gimnasio.local",
      rol: "cliente"
    });
    const usuarioVencida = await obtenerUsuario({
      nombre: "Cliente",
      apellidos: "Vencida",
      correo: "cliente.vencida@gimnasio.local",
      rol: "cliente"
    });
    const usuarioUltimoDia = await obtenerUsuario({
      nombre: "Cliente",
      apellidos: "Último Día",
      correo: "cliente.ultimodia@gimnasio.local",
      rol: "cliente"
    });

    const clienteVigente = await obtenerCliente(usuarioVigente, {
      codigoCliente: "30000001",
      fechaNacimiento: new Date("1998-03-20"),
      objetivos: "Reducir grasa corporal"
    });
    const clienteVencida = await obtenerCliente(usuarioVencida, {
      codigoCliente: "30000002",
      fechaNacimiento: new Date("1992-07-08"),
      telefono: "8888-2222",
      objetivos: "Ganar masa muscular"
    });
    const clienteUltimoDia = await obtenerCliente(usuarioUltimoDia, {
      codigoCliente: "30000003",
      fechaNacimiento: new Date("2000-11-30"),
      telefono: "8888-3333"
    });

    const mensual = await obtenerPlan(
      "Plan Mensual", 1, "20000.00", "Acceso completo durante un mes"
    );
    const trimestral = await obtenerPlan(
      "Plan Trimestral", 3, "55000.00", "Acceso completo durante tres meses"
    );

    // Reemplazar los datos de membresía de los clientes de demostración
    const demo = [clienteVigente._id, clienteVencida._id, clienteUltimoDia._id];
    if (!ComprobantesDemo.configurado()) {
      throw new Error(
        "Faltan las variables de Cloudinary en backend/.env " +
        "(se necesitan para los comprobantes de ejemplo)"
      );
    }

    // Borrar de Cloudinary los comprobantes de las solicitudes anteriores
    const anteriores = await PaymentRequest.find({ clienteId: { $in: demo } })
      .select("comprobanteUrl")
      .lean();
    await ComprobantesDemo.eliminar(anteriores.map((s) => s.comprobanteUrl));

    await Subscription.deleteMany({ clienteId: { $in: demo } });
    await PaymentRequest.deleteMany({ clienteId: { $in: demo } });

    const fechaTexto = (dias) =>
      momentoRelativo(dias).toLocaleDateString("es-CR", {
        timeZone: "UTC", day: "2-digit", month: "2-digit", year: "numeric"
      });

    // Comprobantes de ejemplo (dos imágenes y un PDF)
    const archivoRechazada = await ComprobantesDemo.subir(
      clienteVigente._id, "png", {
        titulo: "Transferencia enviada",
        monto: "₡55 000,00",
        fecha: fechaTexto(-14),
        metodo: "Transferencia",
        referencia: "TRF-000123"
      }
    );
    const archivoAprobada = await ComprobantesDemo.subir(
      clienteVigente._id, "pdf", {
        titulo: "Comprobante SINPE Movil",
        monto: "CRC 55 000,00",
        fecha: fechaTexto(-11),
        metodo: "SINPE Movil",
        referencia: "SINPE-778812"
      }
    );
    const archivoPendiente = await ComprobantesDemo.subir(
      clienteVigente._id, "png", {
        titulo: "SINPE Móvil exitoso",
        monto: "₡20 000,00",
        fecha: fechaTexto(-1),
        metodo: "SINPE Móvil",
        referencia: "SINPE-901245"
      }
    );

    // Cliente Demo: solicitudes rechazada → aprobada → pendiente
    await PaymentRequest.create({
      clienteId: clienteVigente._id,
      planId: trimestral._id,
      monto: Decimal128.fromString("55000.00"),
      metodoPago: "transferencia",
      comprobanteUrl: archivoRechazada,
      estado: "rechazada",
      fechaSolicitud: momentoRelativo(-14),
      fechaRevision: momentoRelativo(-13),
      revisadoPor: recepcionista._id,
      motivoRechazo: "El comprobante no es legible. Adjunta una imagen más clara."
    });

    const aprobada = await PaymentRequest.create({
      clienteId: clienteVigente._id,
      planId: trimestral._id,
      monto: Decimal128.fromString("55000.00"),
      metodoPago: "sinpe",
      comprobanteUrl: archivoAprobada,
      estado: "aprobada",
      fechaSolicitud: momentoRelativo(-11),
      fechaRevision: momentoRelativo(-10),
      revisadoPor: recepcionista._id
    });

    await PaymentRequest.create({
      clienteId: clienteVigente._id,
      planId: mensual._id,
      monto: Decimal128.fromString("20000.00"),
      metodoPago: "sinpe",
      comprobanteUrl: archivoPendiente,
      estado: "pendiente",
      fechaSolicitud: momentoRelativo(-1)
    });

    await Subscription.insertMany([
      // Membresía anterior (ya terminó)
      suscripcion(clienteVigente, mensual, "20000.00", -120, -90, {
        metodoPago: "efectivo"
      }),
      // Membresía actual pagada con la solicitud aprobada
      suscripcion(clienteVigente, trimestral, "55000.00", -10, 20, {
        solicitudPagoId: aprobada._id
      }),
      // Cliente Vencida: terminó hace 5 días
      suscripcion(clienteVencida, mensual, "20000.00", -35, -5, {
        metodoPago: "tarjeta"
      }),
      // Cliente Último Día: vence hoy
      suscripcion(clienteUltimoDia, mensual, "20000.00", -30, 0, {
        metodoPago: "efectivo"
      })
    ]);

    const filas = [
      ["Cliente Demo (vigente)", usuarioVigente, clienteVigente],
      ["Cliente Vencida", usuarioVencida, clienteVencida],
      ["Cliente Último Día", usuarioUltimoDia, clienteUltimoDia]
    ];

    console.log("\nDatos del portal listos (inicia sesión en la app):");
    for (const [nombre, usuario, cliente] of filas) {
      console.log(`\n  ${nombre}`);
      console.log(`    ${usuario.correo} / ${PASSWORD_DEMO}`);
      console.log(`    clienteId: ${cliente._id}`);
    }
    console.log(`\n  Recepcionista: ${recepcionista.correo} / ${PASSWORD_DEMO}`);

    console.log("\nEjecutar Flutter con:");
    console.log("  flutter run -d chrome --web-port 8080");

  } catch (error) {
    console.error("Error al crear los datos simulados:", error.message);
    process.exitCode = 1;

  } finally {
    await mongoose.disconnect();
  }
}

sembrar();
