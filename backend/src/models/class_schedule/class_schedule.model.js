
const mongoose = require('mongoose');

// Esquema de los horarios semanales de clases
const horarioSchema = new mongoose.Schema(
  {
    tipoClaseId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'ClassType',
      required: true
    },

    entrenadorId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true
    },

    diaSemana: {
      type: Number,
      required: true,
      min: 1,
      max: 7,
      validate: {
        validator: Number.isInteger,
        message: 'El día de la semana debe ser un número entero.'
      }
    },

    horaInicio: {
      type: String,
      required: true,
      match: [
        /^([01][0-9]|2[0-3]):[0-5][0-9]$/,
        'La hora de inicio debe tener el formato HH:mm.'
      ]
    },

    horaFin: {
      type: String,
      required: true,
      match: [
        /^([01][0-9]|2[0-3]):[0-5][0-9]$/,
        'La hora de finalización debe tener el formato HH:mm.'
      ]
    },

    activo: {
      type: Boolean,
      required: true
    },

    observaciones: {
      type: String
    }
  },
  {
    collection: 'horarios',
    autoIndex: false
  }
);

// La hora de finalización debe ser posterior al inicio
horarioSchema.path('horaFin').validate(
  function (hora) {
    if (!hora || !this.horaInicio) return false;

    return hora > this.horaInicio;
  },
  'La hora de finalización debe ser posterior a la hora de inicio.'
);

// Índices existentes en MongoDB Atlas
horarioSchema.index(
  {
    diaSemana: 1,
    horaInicio: 1
  },
  {
    name: 'horario_semanal'
  }
);

horarioSchema.index(
  {
    entrenadorId: 1,
    diaSemana: 1,
    horaInicio: 1
  },
  {
    name: 'horarios_por_entrenador'
  }
);

// Crear y exportar el modelo
module.exports = mongoose.model('ClassSchedule', horarioSchema);
