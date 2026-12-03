
const mongoose = require("mongoose");

const ProgressReview = require(
  "../../models/physical_review/physical_review.model"
);

const Client = require("../../models/client/client.model");
const User = require("../../models/user/user.model");

const LIMITES = {
  peso: {
    min: 1,
    max: 500,
    mensaje: "El peso debe estar entre 1 y 500 kg"
  },
  altura: {
    min: 50,
    max: 260,
    mensaje: "La estatura debe registrarse en centímetros, entre 50 y 260 cm"
  },
  grasaCorporal: {
    min: 1,
    max: 80,
    mensaje: "El porcentaje de grasa corporal debe estar entre 1 y 80 %"
  },
  medida: {
    min: 1,
    max: 300
  }
};

const MAX_OBSERVACIONES = 1000;
const MAX_MEDIDAS = 20;

const PATRON_NOMBRE_MEDIDA =
  /^[a-záéíóúüñ][a-záéíóúüñ0-9 _-]{0,39}$/;

const CAMPOS_PERMITIDOS = [
  "fechaRevision",
  "peso",
  "altura",
  "grasaCorporal",
  "medidasCorporales",
  "observaciones"
];

const CAMPOS_MEDICION = [
  "peso",
  "altura",
  "grasaCorporal"
];

const ROLES_PERSONAL = ["administrador", "entrenador"];

function crearError(mensaje, statusCode) {
  const error = new Error(mensaje);
  error.statusCode = statusCode;
  return error;
}

function validarObjectId(id, mensaje) {
  if (!mongoose.isObjectIdOrHexString(id)) {
    throw crearError(mensaje, 400);
  }
}

function esObjetoPlano(valor) {
  return valor !== null &&
    typeof valor === "object" &&
    !Array.isArray(valor);
}

function convertirNumero(valor) {
  if (typeof valor === "number") return valor;

  if (typeof valor === "string" && valor.trim() !== "") {
    return Number(valor.trim().replace(",", "."));
  }

  return Number.NaN;
}

function redondear(valor) {
  return Math.round(valor * 100) / 100;
}

function validarNumero(valor, limites, mensaje, errores) {
  const numero = convertirNumero(valor);

  if (!Number.isFinite(numero) ||
      numero < limites.min ||
      numero > limites.max) {
    errores.push(mensaje);
    return undefined;
  }

  return redondear(numero);
}

function validarFecha(valor, errores) {
  const fecha = new Date(valor);

  if (valor === null ||
      typeof valor === "boolean" ||
      Number.isNaN(fecha.getTime())) {
    errores.push("La fecha de la revisión no es válida");
    return undefined;
  }

  // Fin del día en Costa Rica (UTC-6, sin horario de verano)
  const hoyCR = new Intl.DateTimeFormat("en-CA", {
    timeZone: "America/Costa_Rica"
  }).format(new Date());
  const finDeHoy = new Date(`${hoyCR}T23:59:59.999-06:00`);

  if (fecha > finDeHoy) {
    errores.push("La fecha de la revisión no puede ser futura");
    return undefined;
  }

  if (fecha.getFullYear() < 1900) {
    errores.push("La fecha de la revisión no es válida");
    return undefined;
  }

  return fecha;
}

function validarMedidas(valor, errores) {
  if (!esObjetoPlano(valor)) {
    errores.push(
      "Las medidas corporales deben enviarse como pares nombre-valor"
    );
    return undefined;
  }

  const entradas = Object.entries(valor);

  if (entradas.length > MAX_MEDIDAS) {
    errores.push(
      `Se permiten como máximo ${MAX_MEDIDAS} medidas corporales`
    );
    return undefined;
  }

  const medidas = {};

  for (const [nombreOriginal, medida] of entradas) {
    const nombre = nombreOriginal.trim().toLowerCase();

    if (!PATRON_NOMBRE_MEDIDA.test(nombre)) {
      errores.push(
        `El nombre de medida "${nombreOriginal}" no es válido ` +
        "(use solo letras, números y espacios, máximo 40 caracteres)"
      );
      continue;
    }

    if (medidas[nombre] !== undefined) {
      errores.push(`La medida "${nombre}" está repetida`);
      continue;
    }

    const numero = validarNumero(
      medida,
      LIMITES.medida,
      `La medida "${nombre}" debe estar entre ` +
        `${LIMITES.medida.min} y ${LIMITES.medida.max} cm`,
      errores
    );

    if (numero !== undefined) {
      medidas[nombre] = numero;
    }
  }

  return medidas;
}

function normalizarDatos(datos) {
  if (!esObjetoPlano(datos)) {
    throw crearError(
      "Debes enviar los datos de la revisión",
      400
    );
  }

  const errores = [];
  const resultado = {};

  for (const campo of Object.keys(datos)) {
    if (campo === "clienteId" || campo === "entrenadorId") {
      errores.push(
        "El cliente y el entrenador de la revisión no se pueden " +
        "enviar ni modificar en los datos"
      );
    } else if (!CAMPOS_PERMITIDOS.includes(campo)) {
      errores.push(`El campo "${campo}" no está permitido`);
    }
  }

  if (datos.fechaRevision !== undefined) {
    resultado.fechaRevision = validarFecha(datos.fechaRevision, errores);
  }

  for (const campo of CAMPOS_MEDICION) {
    const valor = datos[campo];

    if (valor === undefined) continue;

    if (valor === null || valor === "") {
      resultado[campo] = null;
      continue;
    }

    resultado[campo] = validarNumero(
      valor,
      LIMITES[campo],
      LIMITES[campo].mensaje,
      errores
    );
  }

  if (datos.medidasCorporales !== undefined) {
    resultado.medidasCorporales =
      datos.medidasCorporales === null
        ? null
        : validarMedidas(datos.medidasCorporales, errores);
  }

  if (datos.observaciones !== undefined) {
    if (datos.observaciones === null) {
      resultado.observaciones = null;
    } else if (typeof datos.observaciones !== "string") {
      errores.push("Las observaciones deben ser un texto");
    } else if (datos.observaciones.trim().length > MAX_OBSERVACIONES) {
      errores.push(
        `Las observaciones no pueden superar ${MAX_OBSERVACIONES} caracteres`
      );
    } else {
      resultado.observaciones = datos.observaciones.trim() || null;
    }
  }

  if (errores.length > 0) {
    throw crearError(errores.join(". "), 400);
  }

  return resultado;
}

function tieneInformacion(revision) {
  const medidas = revision.medidasCorporales;
  const cantidadMedidas = medidas instanceof Map
    ? medidas.size
    : Object.keys(medidas ?? {}).length;

  return CAMPOS_MEDICION.some((campo) => revision[campo] != null) ||
    cantidadMedidas > 0 ||
    Boolean(revision.observaciones);
}

function aplicarDatos(revision, datos) {
  for (const [campo, valor] of Object.entries(datos)) {
    if (valor === null) {
      revision.set(campo, undefined);
    } else if (campo === "medidasCorporales") {
      revision.set(
        campo,
        Object.keys(valor).length > 0 ? valor : undefined
      );
    } else {
      revision.set(campo, valor);
    }
  }
}

async function obtenerResumenCliente(clienteId) {
  const cliente = await Client.findById(clienteId)
    .select("usuarioId codigoCliente estado")
    .populate("usuarioId", "nombre apellidos")
    .lean();

  if (!cliente) {
    throw crearError("El cliente no existe", 404);
  }

  return {
    _id: cliente._id,
    usuarioId: cliente.usuarioId?._id ?? cliente.usuarioId,
    codigoCliente: cliente.codigoCliente,
    nombre: cliente.usuarioId?.nombre ?? "",
    apellidos: cliente.usuarioId?.apellidos ?? "",
    estado: cliente.estado
  };
}

function verificarAccesoCliente(cliente, usuario) {
  if (ROLES_PERSONAL.includes(usuario.rol)) return;

  if (usuario.rol === "cliente" &&
      String(cliente.usuarioId) === usuario.id) {
    return;
  }

  throw crearError(
    "No tienes permiso para consultar el progreso de este cliente",
    403
  );
}

function consultarRevisionCompleta(id) {
  return ProgressReview.findById(id)
    .populate("entrenadorId", "nombre apellidos")
    .lean();
}

class PhysicalProgressService {

  static async obtenerHistorial(clienteId, usuario) {
    validarObjectId(
      clienteId,
      "El identificador del cliente no es válido"
    );

    const cliente = await obtenerResumenCliente(clienteId);
    verificarAccesoCliente(cliente, usuario);

    const revisiones = await ProgressReview.find({
      clienteId: cliente._id
    })
      .sort({ fechaRevision: -1, _id: -1 })
      .populate("entrenadorId", "nombre apellidos")
      .lean();

    return {
      cliente,
      revisiones
    };
  }

  static async crearRevision(clienteId, datos, usuario) {
    validarObjectId(
      clienteId,
      "El identificador del cliente no es válido"
    );

    const datosValidos = normalizarDatos(datos);

    const cliente = await obtenerResumenCliente(clienteId);

    if (cliente.estado !== "activo") {
      throw crearError(
        "No se pueden registrar revisiones físicas a clientes inactivos",
        400
      );
    }

    const revision = new ProgressReview({
      clienteId: cliente._id,
      entrenadorId: usuario.id
    });

    aplicarDatos(revision, datosValidos);

    if (!tieneInformacion(revision)) {
      throw crearError(
        "Registra al menos una medición o una observación",
        400
      );
    }

    await revision.save();

    return consultarRevisionCompleta(revision._id);
  }

  static async obtenerRevision(id, usuario) {
    validarObjectId(
      id,
      "El identificador de la revisión no es válido"
    );

    const revision = await consultarRevisionCompleta(id);

    if (!revision) {
      throw crearError("La revisión no existe", 404);
    }

    if (!ROLES_PERSONAL.includes(usuario.rol)) {
      const cliente = await obtenerResumenCliente(revision.clienteId);
      verificarAccesoCliente(cliente, usuario);
    }

    return revision;
  }

  static async actualizarRevision(id, datos, usuario) {
    validarObjectId(
      id,
      "El identificador de la revisión no es válido"
    );

    const datosValidos = normalizarDatos(datos);

    if (datosValidos.fechaRevision === null) {
      throw crearError("La fecha de la revisión es obligatoria", 400);
    }

    const revision = await ProgressReview.findById(id);

    if (!revision) {
      throw crearError("La revisión no existe", 404);
    }

    if (usuario.rol !== "administrador" &&
        String(revision.entrenadorId) !== usuario.id) {
      throw crearError(
        "Solo el entrenador que registró la revisión o un " +
        "administrador puede modificarla",
        403
      );
    }

    aplicarDatos(revision, datosValidos);

    if (!tieneInformacion(revision)) {
      throw crearError(
        "La revisión debe conservar al menos una medición o una observación",
        400
      );
    }

    await revision.save();

    return consultarRevisionCompleta(revision._id);
  }
}

PhysicalProgressService.eliminarRevision = async function (id, usuario) {
  validarObjectId(
    id,
    "El identificador de la revisión no es válido"
  );

  const revision = await ProgressReview.findById(id)
    .select("entrenadorId clienteId fechaRevision")
    .lean();

  if (!revision) {
    throw crearError("La revisión no existe", 404);
  }

  if (usuario.rol !== "administrador" &&
      String(revision.entrenadorId) !== usuario.id) {
    throw crearError(
      "Solo el entrenador que registró la revisión o un " +
      "administrador puede eliminarla",
      403
    );
  }

  await ProgressReview.deleteOne({ _id: revision._id });

  return {
    _id: revision._id,
    clienteId: revision.clienteId,
    fechaRevision: revision.fechaRevision
  };
};

const SERIES_PRINCIPALES = [
  { clave: "peso", nombre: "Peso", unidad: "kg" },
  { clave: "grasaCorporal", nombre: "Grasa corporal", unidad: "%" },
  { clave: "imc", nombre: "IMC", unidad: "" },
  { clave: "altura", nombre: "Estatura", unidad: "cm" }
];

function calcularImc(revision) {
  if (revision.peso == null || !revision.altura) return null;
  const metros = revision.altura / 100;
  return redondear(revision.peso / (metros * metros));
}

function construirSeries(revisiones) {
  const series = SERIES_PRINCIPALES.map((serie) => ({
    ...serie,
    puntos: []
  }));
  const medidas = new Map();

  for (const revision of revisiones) {
    const punto = (valor) => ({
      revisionId: revision._id,
      fecha: revision.fechaRevision,
      valor
    });

    for (const serie of series) {
      const valor = serie.clave === "imc"
        ? calcularImc(revision)
        : revision[serie.clave];

      if (valor != null) serie.puntos.push(punto(valor));
    }

    for (const [nombre, valor] of Object.entries(
      revision.medidasCorporales ?? {}
    )) {
      if (valor == null) continue;

      if (!medidas.has(nombre)) {
        medidas.set(nombre, {
          clave: `medida:${nombre}`,
          nombre: nombre.charAt(0).toUpperCase() + nombre.slice(1),
          unidad: "cm",
          puntos: []
        });
      }

      medidas.get(nombre).puntos.push(punto(valor));
    }
  }

  const otrasMedidas = [...medidas.values()]
    .sort((a, b) => a.nombre.localeCompare(b.nombre, "es"));

  return [...series, ...otrasMedidas]
    .filter((serie) => serie.puntos.length > 0);
}

PhysicalProgressService.obtenerGrafica = async function (clienteId, usuario) {
  validarObjectId(
    clienteId,
    "El identificador del cliente no es válido"
  );

  const cliente = await obtenerResumenCliente(clienteId);
  verificarAccesoCliente(cliente, usuario);

  const revisiones = await ProgressReview.find({
    clienteId: cliente._id
  })
    .select("fechaRevision peso altura grasaCorporal medidasCorporales")
    .sort({ fechaRevision: 1, _id: 1 })
    .lean();

  return {
    cliente,
    totalRevisiones: revisiones.length,
    series: construirSeries(revisiones)
  };
};

// ==========================================================
// Búsqueda de clientes para el personal (entrenador o administrador)
//
// Se busca por código de cliente o por nombre y apellidos, sin
// distinguir mayúsculas ni tildes. Solo se devuelve un resumen
// (sin datos de contacto ni de salud).
// ==========================================================

const MIN_BUSQUEDA = 2;
const MAX_BUSQUEDA = 60;
const MAX_RESULTADOS = 10;
const MAX_RECIENTES = 5;
const MAX_LISTADO = 500;

const VARIANTES_LETRA = {
  a: "aáàäâ",
  e: "eéèëê",
  i: "iíìïî",
  o: "oóòöô",
  u: "uúùüû",
  n: "nñ"
};

function quitarTildes(texto) {
  return texto.normalize("NFD").replace(/[̀-ͯ]/g, "");
}

// Patrón seguro: los caracteres especiales se escapan y cada vocal
// acepta sus variantes con tilde ("maria" encuentra "María")
function patronSinTildes(palabra) {
  const patron = [...quitarTildes(palabra.toLowerCase())]
    .map((letra) => {
      if (VARIANTES_LETRA[letra]) return `[${VARIANTES_LETRA[letra]}]`;
      return letra.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    })
    .join("");

  return new RegExp(patron, "i");
}

function resumenBusqueda(cliente) {
  return {
    _id: cliente._id,
    codigoCliente: cliente.codigoCliente,
    nombre: cliente.usuarioId?.nombre ?? "",
    apellidos: cliente.usuarioId?.apellidos ?? "",
    estado: cliente.estado
  };
}

function ordenarPorNombre(a, b) {
  return `${a.nombre} ${a.apellidos}`.localeCompare(
    `${b.nombre} ${b.apellidos}`,
    "es"
  );
}

// GET /api/progreso/clientes?buscar=texto
// Sin texto (o vacío) devuelve el listado completo de clientes.
PhysicalProgressService.buscarClientes = async function (texto) {
  const busqueda = String(texto ?? "").trim().replace(/\s+/g, " ");

  if (busqueda === "") {
    const clientes = await Client.find()
      .populate("usuarioId", "nombre apellidos")
      .limit(MAX_LISTADO)
      .lean();

    return clientes.map(resumenBusqueda).sort(ordenarPorNombre);
  }

  if (busqueda.length < MIN_BUSQUEDA) {
    throw crearError(
      `Escribe al menos ${MIN_BUSQUEDA} caracteres para buscar`,
      400
    );
  }

  if (busqueda.length > MAX_BUSQUEDA) {
    throw crearError(
      `La búsqueda no puede superar ${MAX_BUSQUEDA} caracteres`,
      400
    );
  }

  let clientes;

  if (/^\d+$/.test(busqueda)) {
    // Código completo (8 dígitos) o el inicio del código
    const filtro = busqueda.length === 8
      ? { codigoCliente: busqueda }
      : { codigoCliente: { $regex: `^${busqueda}` } };

    clientes = await Client.find(filtro)
      .populate("usuarioId", "nombre apellidos")
      .limit(MAX_RESULTADOS)
      .lean();

  } else {
    // Cada palabra debe aparecer en el nombre o en los apellidos
    const condiciones = busqueda.split(" ").map((palabra) => {
      const patron = patronSinTildes(palabra);
      return { $or: [{ nombre: patron }, { apellidos: patron }] };
    });

    const usuarios = await User.find({ rol: "cliente", $and: condiciones })
      .select("_id")
      .limit(50)
      .lean();

    clientes = await Client.find({
      usuarioId: { $in: usuarios.map((u) => u._id) }
    })
      .populate("usuarioId", "nombre apellidos")
      .limit(MAX_RESULTADOS)
      .lean();
  }

  return clientes.map(resumenBusqueda).sort(ordenarPorNombre);
};

// GET /api/progreso/clientes/recientes
// Clientes a los que este entrenador registró revisiones últimamente
PhysicalProgressService.clientesRecientes = async function (usuario) {
  const recientes = await ProgressReview.aggregate([
    { $match: { entrenadorId: new mongoose.Types.ObjectId(usuario.id) } },
    { $sort: { fechaRevision: -1 } },
    {
      $group: {
        _id: "$clienteId",
        ultimaRevision: { $first: "$fechaRevision" }
      }
    },
    { $sort: { ultimaRevision: -1 } },
    { $limit: MAX_RECIENTES }
  ]);

  const clientes = await Client.find({
    _id: { $in: recientes.map((r) => r._id) }
  })
    .populate("usuarioId", "nombre apellidos")
    .lean();

  const porId = new Map(clientes.map((c) => [c._id.toString(), c]));

  // Se conserva el orden (más reciente primero); se omiten los
  // clientes que ya no existen
  return recientes
    .filter((r) => porId.has(r._id.toString()))
    .map((r) => ({
      ...resumenBusqueda(porId.get(r._id.toString())),
      ultimaRevision: r.ultimaRevision
    }));
};

PhysicalProgressService.construirSeries = construirSeries;

PhysicalProgressService.normalizarDatos = normalizarDatos;

PhysicalProgressService.patronSinTildes = patronSinTildes;

module.exports = PhysicalProgressService;
