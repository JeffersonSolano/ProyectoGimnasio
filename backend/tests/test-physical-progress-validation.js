const assert = require("node:assert/strict");

const PhysicalProgressService = require(
  "../src/services/physical_progress/physical_progress.service"
);

const normalizar = PhysicalProgressService.normalizarDatos;

let fallos = 0;

function prueba(nombre, fn) {
  try {
    fn();
    console.log(`CORRECTO: ${nombre}`);
  } catch (error) {
    fallos++;
    console.error(`ERROR: ${nombre}\n   ${error.message}`);
  }
}

function esperarError(datos, fragmento) {
  assert.throws(
    () => normalizar(datos),
    (error) => error.statusCode === 400 &&
      error.message.includes(fragmento),
    `Se esperaba un error con "${fragmento}"`
  );
}

prueba("revisión completa válida", () => {
  const datos = normalizar({
    fechaRevision: "2026-01-15",
    peso: 72.456,
    altura: "170",
    grasaCorporal: "18,5",
    medidasCorporales: { Cintura: 80, "brazo derecho": 32.5 },
    observaciones: "  Buen avance  "
  });

  assert.equal(datos.peso, 72.46);
  assert.equal(datos.altura, 170);
  assert.equal(datos.grasaCorporal, 18.5);
  assert.deepEqual(datos.medidasCorporales, {
    cintura: 80,
    "brazo derecho": 32.5
  });
  assert.equal(datos.observaciones, "Buen avance");
  assert.ok(datos.fechaRevision instanceof Date);
});

prueba("revisión parcial (solo peso)", () => {
  assert.deepEqual(normalizar({ peso: 80 }), { peso: 80 });
});

prueba("null o vacío elimina una medición", () => {
  assert.deepEqual(
    normalizar({ altura: null, grasaCorporal: "" }),
    { altura: null, grasaCorporal: null }
  );
});

prueba("rechaza cuerpo vacío o no objeto", () => {
  esperarError(undefined, "Debes enviar los datos");
  esperarError([1, 2], "Debes enviar los datos");
});

prueba("rechaza peso negativo", () => {
  esperarError({ peso: -5 }, "peso");
});

prueba("rechaza estatura en metros", () => {
  esperarError({ altura: 1.7 }, "centímetros");
});

prueba("rechaza grasa mayor a 80", () => {
  esperarError({ grasaCorporal: 120 }, "grasa corporal");
});

prueba("rechaza texto no numérico", () => {
  esperarError({ peso: "setenta" }, "peso");
});

prueba("rechaza fecha futura", () => {
  const manana = new Date();
  manana.setDate(manana.getDate() + 2);
  esperarError({ fechaRevision: manana.toISOString() }, "futura");
});

prueba("rechaza fecha inválida", () => {
  esperarError({ fechaRevision: "no-es-fecha" }, "fecha");
});

prueba("rechaza medidas con nombre inválido", () => {
  esperarError({ medidasCorporales: { "$where": 10 } }, "no es válido");
  esperarError({ medidasCorporales: { "a.b": 10 } }, "no es válido");
});

prueba("rechaza medidas fuera de rango", () => {
  esperarError({ medidasCorporales: { cintura: 0 } }, "cintura");
});

prueba("rechaza medidas repetidas", () => {
  esperarError(
    { medidasCorporales: { Cintura: 80, cintura: 81 } },
    "repetida"
  );
});

prueba("rechaza cambiar cliente o entrenador", () => {
  esperarError({ clienteId: "abc", peso: 70 }, "no se pueden");
  esperarError({ entrenadorId: "abc" }, "no se pueden");
});

prueba("rechaza campos desconocidos", () => {
  esperarError({ imc: 22 }, "imc");
});

prueba("rechaza observaciones demasiado largas", () => {
  esperarError({ observaciones: "x".repeat(1001) }, "1000");
});

prueba("acumula varios errores en un solo mensaje", () => {
  assert.throws(
    () => normalizar({ peso: -1, altura: 1 }),
    (error) => error.message.includes("peso") &&
      error.message.includes("estatura")
  );
});

prueba("series de gráfica: IMC, medidas y omisión de vacíos", () => {
  const series = PhysicalProgressService.construirSeries([
    { _id: "1", fechaRevision: new Date("2026-01-01"), peso: 80,
      altura: 200, medidasCorporales: { cintura: 90 } },
    { _id: "2", fechaRevision: new Date("2026-02-01"), peso: 78 },
    { _id: "3", fechaRevision: new Date("2026-03-01"),
      observaciones: "sin medidas" }
  ]);

  const claves = series.map((s) => s.clave);
  assert.deepEqual(claves, ["peso", "imc", "altura", "medida:cintura"]);
  assert.equal(series[0].puntos.length, 2);
  assert.equal(series[1].puntos[0].valor, 20);
  assert.equal(series[3].nombre, "Cintura");
});

prueba("series de gráfica sin revisiones", () => {
  assert.deepEqual(PhysicalProgressService.construirSeries([]), []);
});

// ------------------- Búsqueda de clientes -------------------

const patron = PhysicalProgressService.patronSinTildes;

prueba("búsqueda sin distinguir tildes ni mayúsculas", () => {
  assert.ok(patron("maria").test("María José"));
  assert.ok(patron("MARÍA").test("maria"));
  assert.ok(patron("nunez").test("Núñez Pérez"));
  assert.ok(patron("perez").test("Núñez Pérez"));
  assert.equal(patron("mario").test("María"), false);
});

prueba("búsqueda con caracteres especiales es segura", () => {
  assert.equal(patron(".*").test("Cualquier nombre"), false);
  assert.ok(patron(".*").test("texto .* literal"));
  assert.equal(patron("a(b").test("a(b"), true);
  assert.doesNotThrow(() => patron("[(*+?"));
});

console.log(`\nPruebas con errores: ${fallos}`);

if (fallos > 0) {
  process.exitCode = 1;
}
