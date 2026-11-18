const bcrypt = require("bcryptjs");
const mongoose = require("mongoose");

const DatabaseConfig = require("../src/config/database");
const User = require("../src/models/user/user.model");
const Client = require("../src/models/client/client.model");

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

async function sembrar() {
  try {
    await DatabaseConfig.connect();

    if (mongoose.connection.name === "gimnasio_integracion") {
      throw new Error(
        "No se deben crear datos simulados en gimnasio_integracion"
      );
    }

    const entrenador = await obtenerUsuario({
      nombre: "Entrenador",
      apellidos: "Demo",
      correo: "entrenador.demo@gimnasio.local",
      rol: "entrenador"
    });

    const usuarioCliente = await obtenerUsuario({
      nombre: "Cliente",
      apellidos: "Demo",
      correo: "cliente.demo@gimnasio.local",
      rol: "cliente"
    });

    let cliente = await Client.findOne({ usuarioId: usuarioCliente._id });

    if (!cliente) {
      cliente = await Client.create({
        usuarioId: usuarioCliente._id,
        codigoCliente: "30000001",
        fechaNacimiento: new Date("1998-03-20"),
        estado: "activo",
        objetivos: "Reducir grasa corporal"
      });
    }

    console.log("\nDatos simulados listos (inicia sesión en la app):");
    console.log(`  Entrenador: ${entrenador.correo} / ${PASSWORD_DEMO}`);
    console.log(`  Cliente:    ${usuarioCliente.correo} / ${PASSWORD_DEMO}`);
    console.log("  Cliente (clienteId):", cliente._id.toString());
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
