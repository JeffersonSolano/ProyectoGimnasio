
const fs = require('fs');
const path = require('path');
const mongoose = require('mongoose');

const carpetaModelos = path.resolve(__dirname, '../src/models');

// Cargar los modelos Mongoose
for (const carpeta of fs.readdirSync(carpetaModelos, {
  withFileTypes: true
})) {
  if (carpeta.isDirectory() === false) continue;

  const rutaCarpeta = path.join(carpetaModelos, carpeta.name);

  for (const archivo of fs.readdirSync(rutaCarpeta)) {
    if (archivo.endsWith('.model.js')) {
      require(path.join(rutaCarpeta, archivo));
    }
  }
}

// Comprobar referencias
let errores = 0;
let referencias = 0;

for (const nombre of mongoose.modelNames()) {
  const modelo = mongoose.model(nombre);

  modelo.schema.eachPath((campo, tipo) => {
    const ref = tipo.options?.ref;

    if (ref) {
      referencias++;

      if (mongoose.modelNames().includes(ref)) {
        console.log(`CORRECTO: ${nombre}.${campo} -> ${ref}`);
      } else {
        console.error(`ERROR: ${nombre}.${campo} -> ${ref}`);
        errores++;
      }
    }
  });
}

console.log('\nModelos cargados:', mongoose.modelNames().length);
console.log('Referencias revisadas:', referencias);
console.log('Errores encontrados:', errores);

if (errores > 0) {
  process.exitCode = 1;
}
