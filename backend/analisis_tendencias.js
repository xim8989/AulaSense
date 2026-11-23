
//
// AULASENSE - ANALISIS DE TENDENCIAS
// Analiza el historial de mediciones ambientales
// mediante reglas matematicas.
// No utiliza servicios externos.
//

const VARIABLES = {
  temperatura: {
    nombre: 'Temperatura',
    unidad: '°C',
    umbral: 0.5
  },
  humedad: {
    nombre: 'Humedad',
    unidad: '%',
    umbral: 3
  },
  iluminacion: {
    nombre: 'Iluminación',
    unidad: 'lux',
    umbral: 30
  }
};

// Analiza una variable utilizando los últimos registros.
function analizarVariable(registros, variable) {
  const configuracion = VARIABLES[variable];

  const primero = registros[0][variable];
  const ultimo = registros[registros.length - 1][variable];

  const diferencia = Number((ultimo - primero).toFixed(2));

  let tendencia = 'Estable';

  if (diferencia >= configuracion.umbral) {
    tendencia = 'Aumentando';
  } else if (diferencia <= -configuracion.umbral) {
    tendencia = 'Disminuyendo';
  }

  let recomendacion = '';

  if (variable === 'temperatura') {
    if (tendencia === 'Aumentando') {
      recomendacion =
        'La temperatura está aumentando. Revisa la ventilación y las fuentes de calor del salón.';
    } else if (tendencia === 'Disminuyendo') {
      recomendacion =
        'La temperatura está disminuyendo. Comprueba que el ambiente continúe siendo confortable.';
    } else {
      recomendacion =
        'La temperatura se mantiene relativamente estable.';
    }
  }

  if (variable === 'humedad') {
    if (tendencia === 'Aumentando') {
      recomendacion =
        'La humedad está aumentando. Revisa la ventilación y posibles fuentes de humedad.';
    } else if (tendencia === 'Disminuyendo') {
      recomendacion =
        'La humedad está disminuyendo. Vigila que no alcance niveles demasiado bajos.';
    } else {
      recomendacion =
        'La humedad se mantiene relativamente estable.';
    }
  }

  if (variable === 'iluminacion') {
    if (tendencia === 'Aumentando') {
      recomendacion =
        'La iluminación está aumentando. Comprueba que no existan reflejos o deslumbramiento.';
    } else if (tendencia === 'Disminuyendo') {
      recomendacion =
        'La iluminación está disminuyendo. Revisa que siga siendo suficiente para estudiar.';
    } else {
      recomendacion =
        'La iluminación se mantiene relativamente estable.';
    }
  }

  return {
    variable,
    nombre: configuracion.nombre,
    unidad: configuracion.unidad,
    valorInicial: primero,
    valorFinal: ultimo,
    diferencia,
    tendencia,
    recomendacion
  };
}

// Analiza las tendencias de una zona.
function analizarTendencias(zona, historial) {
  const registros = historial
    .filter((registro) => {
      return (
        String(registro.zona || '').toUpperCase() === zona &&
        Number.isFinite(registro.temperatura) &&
        Number.isFinite(registro.humedad) &&
        Number.isFinite(registro.iluminacion) &&
        Number.isFinite(Date.parse(registro.fecha))
      );
    })
    .sort((a, b) => {
      return new Date(a.fecha) - new Date(b.fecha);
    })
    .slice(-5);

  if (registros.length < 2) {
    return {
      zona,
      disponible: false,
      totalRegistros: registros.length,
      mensaje:
        'Se necesitan al menos dos mediciones para analizar tendencias.',
      tendencias: []
    };
  }

  const tendencias = [
    analizarVariable(registros, 'temperatura'),
    analizarVariable(registros, 'humedad'),
    analizarVariable(registros, 'iluminacion')
  ];

  return {
    zona,
    disponible: true,
    totalRegistros: registros.length,
    fechaInicio: registros[0].fecha,
    fechaFin: registros[registros.length - 1].fecha,
    mensaje:
      'Análisis de tendencias realizado con los últimos registros disponibles.',
    tendencias
  };
}

module.exports = {
  analizarTendencias
};
