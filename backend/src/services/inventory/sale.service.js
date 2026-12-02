
const mongoose = require('mongoose');

const Product = require(
  '../../models/product/product.model'
);

const Sale = require(
  '../../models/sale/sale.model'
);

function crearError(mensaje, codigo = 400) {
  const error = new Error(mensaje);
  error.statusCode = codigo;
  return error;
}


 // ==========================================
 // CONVERTIR UN PRECIO A CÉNTIMOS
 // ==========================================

function convertirACentimos(precio) {
  const texto = precio.toString();

  if (!/^\d+(\.\d{1,2})?$/.test(texto)) {
    throw crearError(
      'El precio del producto no es válido',
      409
    );
  }

  const [entero, decimal = ''] = texto.split('.');

  return BigInt(entero) * 100n +
    BigInt(decimal.padEnd(2, '0'));
}


// ==========================================
// CONVERTIR CÉNTIMOS A PRECIO DECIMAL
// ==========================================

function convertirADecimal(centimos) {
  const entero = centimos / 100n;
  const decimal = (centimos % 100n)
    .toString()
    .padStart(2, '0');

  return `${entero}.${decimal}`;
}


/**
 * Valida una fecha AAAA-MM-DD y devuelve
 * el inicio del día en Costa Rica, expresado en UTC.
 */
function obtenerInicioDiaCostaRica(fecha) {
  if (
    typeof fecha !== 'string' ||
    !/^\d{4}-\d{2}-\d{2}$/.test(fecha)
  ) {
    throw crearError(
      'La fecha debe tener el formato AAAA-MM-DD'
    );
  }

  const [anio, mes, dia] = fecha.split('-').map(Number);

  const fechaVerificacion = new Date(0);
  fechaVerificacion.setUTCFullYear(anio, mes - 1, dia);

  if (
    fechaVerificacion.getUTCFullYear() !== anio ||
    fechaVerificacion.getUTCMonth() !== mes - 1 ||
    fechaVerificacion.getUTCDate() !== dia
  ) {
    throw crearError('La fecha indicada no es válida');
  }

  // Costa Rica: UTC-6, sin horario de verano.
  return new Date(
    fechaVerificacion.getTime() + 6 * 60 * 60 * 1000
  );
}



class SaleService {

  // ==========================================
  // VALIDAR LOS DATOS DE UNA VENTA
  // ==========================================

  static validarDatosVenta(datos) {

    if (!datos || typeof datos !== 'object' ||
        Array.isArray(datos)) {
      throw crearError(
        'Los datos de la venta no son válidos'
      );
    }

    // Validar método de pago
    const metodosPermitidos = [
      'efectivo',
      'sinpe',
      'tarjeta'
    ];

    if (!metodosPermitidos.includes(datos.metodoPago)) {
      throw crearError(
        'El método de pago no es válido'
      );
    }

    // Validar que existan productos
    if (!Array.isArray(datos.detalles) ||
        datos.detalles.length === 0) {
      throw crearError(
        'La venta debe contener al menos un producto'
      );
    }

    // Validar cada producto solicitado
    const productosSolicitados = new Set();

    for (const detalle of datos.detalles) {

      if (!detalle || typeof detalle !== 'object' ||
          Array.isArray(detalle)) {
        throw crearError(
          'Los datos de un producto no son válidos'
        );
      }

      if (!mongoose.isObjectIdOrHexString(
        detalle.productoId
      )) {
        throw crearError(
          'El identificador del producto no es válido'
        );
      }

      if (!Number.isSafeInteger(detalle.cantidad) ||
          detalle.cantidad < 1) {
        throw crearError(
          'La cantidad debe ser un entero mayor que cero'
        );
      }

      if (detalle.varianteSku !== undefined &&
          (typeof detalle.varianteSku !== 'string' ||
           !detalle.varianteSku.trim())) {
        throw crearError(
          'El SKU de la variante no es válido'
        );
      }

      const sku = detalle.varianteSku?.trim() || '';

      const clave = (
        detalle.productoId.toLowerCase() + ':' + sku
      );

      if (productosSolicitados.has(clave)) {
        throw crearError(
          'No se puede repetir el mismo producto y variante en una venta'
        );
      }

      productosSolicitados.add(clave);
    }

    return true;
  }


  // ==========================================
  // REGISTRAR VENTA Y DESCONTAR EXISTENCIAS
  // ==========================================

  static async registrarVenta(datos, usuarioId) {

    // Validar los datos recibidos
    this.validarDatosVenta(datos);

    if (!mongoose.isObjectIdOrHexString(usuarioId)) {
      throw crearError(
        'El usuario que registra la venta no es válido',
        401
      );
    }

    // Iniciar una sesión para la transacción
    const session = await mongoose.startSession();

    try {
      let ventaRegistrada;

      await session.withTransaction(async () => {

        const detallesVenta = [];
        let totalCentimos = 0n;

        for (const detalle of datos.detalles) {

          // Buscar el producto real en MongoDB
          const producto = await Product.findById(
            detalle.productoId
          ).session(session);

          if (!producto) {
            throw crearError(
              'Uno de los productos no existe',
              404
            );
          }

          if (!producto.activo) {
            throw crearError(
              `El producto ${producto.nombre} está inactivo`,
              409
            );
          }

          const cantidad = detalle.cantidad;
          const sku = detalle.varianteSku?.trim();

          let filtroStock;
          let actualizacionStock;
          let precioSeleccionado;

          // PRODUCTO CON VARIANTES
          if (producto.manejaVariantes) {

            if (!sku) {
              throw crearError(
                `Debe seleccionar una variante de ${producto.nombre}`
              );
            }

            const variante = producto.variantes?.find(
              item => item.sku === sku
            );

            if (!variante) {
              throw crearError(
                `La variante ${sku} no existe`,
                404
              );
            }

            // Obtener el precio de la variante seleccionada
            precioSeleccionado = variante.precio;

            filtroStock = {
              _id: producto._id,
              activo: true,
              manejaVariantes: true,
              variantes: {
                $elemMatch: {
                  sku: sku,
                  stock: { $gte: cantidad }
                }
              }
            };

            actualizacionStock = {
              $inc: {
                'variantes.$.stock': -cantidad
              }
            };

          } else {

            // PRODUCTO SIN VARIANTES
            if (sku) {
              throw crearError(
                `${producto.nombre} no maneja variantes`
              );
            }

            // Obtener el precio general del producto simple
            precioSeleccionado = producto.precio;

            filtroStock = {
              _id: producto._id,
              activo: true,
              manejaVariantes: false,
              stock: { $gte: cantidad }
            };

            actualizacionStock = {
              $inc: {
                stock: -cantidad
              }
            };
          }

          // Descontar stock solamente si es suficiente
          const resultado = await Product.updateOne(
            filtroStock,
            actualizacionStock,
            { session }
          );

          if (resultado.modifiedCount !== 1) {
            throw crearError(
              `No hay existencias suficientes de ${producto.nombre}`,
              409
            );
          }

         // Calcular el precio de la presentación seleccionada
          const precioCentimos = convertirACentimos(
            precioSeleccionado
          );

          const subtotalCentimos =
            precioCentimos * BigInt(cantidad);

          totalCentimos += subtotalCentimos;

          // Guardar los datos históricos del producto
          detallesVenta.push({
            productoId: producto._id,
            nombreProducto: producto.nombre,
            cantidad,
            precioUnitario: convertirADecimal(
              precioCentimos
            ),
            subtotal: convertirADecimal(
              subtotalCentimos
            ),
            ...(sku ? { varianteSku: sku } : {})
          });
        }

        // Crear la venta dentro de la transacción
        const ventas = await Sale.create(
          [{
            fechaVenta: new Date(),
            registradoPor: usuarioId,
            metodoPago: datos.metodoPago,
            detalles: detallesVenta,
            total: convertirADecimal(totalCentimos)
          }],
          { session }
        );

        ventaRegistrada = ventas[0];
      });

      // Preparar respuesta JSON
      const resultado = ventaRegistrada.toObject();

      return {
        ...resultado,
        total: resultado.total.toString(),
        detalles: resultado.detalles.map(detalle => ({
          ...detalle,
          precioUnitario: detalle.precioUnitario.toString(),
          subtotal: detalle.subtotal.toString()
        }))
      };

    } finally {
      // Cerrar la sesión de MongoDB
      await session.endSession();
    }
  }

  // ==========================================
  // CONSULTAR HISTORIAL DE VENTAS
  // ==========================================

  static async obtenerVentas(pagina = 1, limite = 20) {

    const numeroPagina = Number(pagina);
    const numeroLimite = Number(limite);

    if (!Number.isSafeInteger(numeroPagina) ||
        numeroPagina < 1 ||
        !Number.isSafeInteger(numeroLimite) ||
        numeroLimite < 1 ||
        numeroLimite > 100) {
      throw crearError(
        'La paginación no es válida'
      );
    }

    const saltar = (numeroPagina - 1) * numeroLimite;

    if (!Number.isSafeInteger(saltar)) {
      throw crearError(
        'La página solicitada es demasiado grande'
      );
    }

    const [ventas, totalVentas] = await Promise.all([
      Sale.find()
        .sort({ fechaVenta: -1, _id: -1 })
        .skip(saltar)
        .limit(numeroLimite)
        .lean(),

      Sale.countDocuments()
    ]);

    const ventasFormateadas = ventas.map(venta => ({
      ...venta,
      total: venta.total.toString(),
      detalles: venta.detalles.map(detalle => ({
        ...detalle,
        precioUnitario: detalle.precioUnitario.toString(),
        subtotal: detalle.subtotal.toString()
      }))
    }));

    return {
      ventas: ventasFormateadas,
      paginacion: {
        pagina: numeroPagina,
        limite: numeroLimite,
        totalVentas,
        totalPaginas: Math.ceil(totalVentas / numeroLimite)
      }
    };
  }

  // ==========================================
  // OBTENER REPORTE DIARIO DE VENTAS
  // ==========================================

  static async obtenerReporteDiario(fecha) {

    // Validar formato de fecha: AAAA-MM-DD
    if (typeof fecha !== 'string' ||
        !/^\d{4}-\d{2}-\d{2}$/.test(fecha)) {
      throw crearError(
        'La fecha debe tener el formato AAAA-MM-DD'
      );
    }

    const [anio, mes, dia] = fecha.split('-').map(Number);

    // Validar que la fecha exista realmente
    const fechaVerificacion = new Date(0);
    fechaVerificacion.setUTCFullYear(anio, mes - 1, dia);

    if (fechaVerificacion.getUTCFullYear() !== anio ||
        fechaVerificacion.getUTCMonth() !== mes - 1 ||
        fechaVerificacion.getUTCDate() !== dia) {
      throw crearError('La fecha indicada no es válida');
    }

    // Costa Rica utiliza UTC-6.
    // Las 00:00 en Costa Rica equivalen a las 06:00 UTC.
    const inicio = new Date(
      fechaVerificacion.getTime() + 6 * 60 * 60 * 1000
    );

    const fin = new Date(
      inicio.getTime() + 24 * 60 * 60 * 1000
    );

    // Buscar únicamente las ventas del día seleccionado
    const ventas = await Sale.find({
      fechaVenta: {
        $gte: inicio,
        $lt: fin
      }
    })
      .sort({ fechaVenta: 1, _id: 1 })
      .lean();

    // Acumuladores para los importes
    let totalCentimos = 0n;

    const ingresos = {
      efectivo: 0n,
      sinpe: 0n,
      tarjeta: 0n
    };

    const productosVendidos = new Map();

    for (const venta of ventas) {

      // Sumar importe de la venta
      const importe = convertirACentimos(venta.total);

      totalCentimos += importe;
      ingresos[venta.metodoPago] += importe;

      // Contabilizar productos vendidos
      for (const detalle of venta.detalles) {

        const sku = detalle.varianteSku || '';

        const clave = `${detalle.productoId}:${sku}`;

        if (!productosVendidos.has(clave)) {
          productosVendidos.set(clave, {
            productoId: detalle.productoId,
            nombreProducto: detalle.nombreProducto,
            varianteSku: sku || null,
            cantidadVendida: 0
          });
        }

        const producto = productosVendidos.get(clave);

        producto.cantidadVendida += detalle.cantidad;
      }
    }

    // Preparar el resultado
    return {
      fecha,

      cantidadVentas: ventas.length,

      totalVendido: convertirADecimal(totalCentimos),

      ingresosPorMetodo: {
        efectivo: convertirADecimal(ingresos.efectivo),
        sinpe: convertirADecimal(ingresos.sinpe),
        tarjeta: convertirADecimal(ingresos.tarjeta)
      },

      productosVendidos: Array.from(
        productosVendidos.values()
      )
    };
  }


  // ==========================================
  // OBTENER REPORTE DE VENTAS POR PERIODO
  // ==========================================

  static async obtenerReportePeriodo(fechaInicio, fechaFin) {

    // Validar las dos fechas utilizando horario de Costa Rica
    const inicio = obtenerInicioDiaCostaRica(fechaInicio);
    const inicioUltimoDia = obtenerInicioDiaCostaRica(fechaFin);

    // La fecha final no puede ser anterior a la inicial
    if (inicioUltimoDia.getTime() < inicio.getTime()) {
      throw crearError(
        'La fecha final no puede ser anterior a la inicial'
      );
    }

    // Limite exclusivo: medianoche del dia posterior
    const fin = new Date(
      inicioUltimoDia.getTime() + 24 * 60 * 60 * 1000
    );

    // Consultar ventas del periodo completo
    const ventas = await Sale.find({
      fechaVenta: {
        $gte: inicio,
        $lt: fin
      }
    })
      .sort({ fechaVenta: 1, _id: 1 })
      .lean();

    // Acumular importes sin perder precision monetaria
    let totalCentimos = 0n;

    const ingresos = {
      efectivo: 0n,
      sinpe: 0n,
      tarjeta: 0n
    };

    const productosVendidos = new Map();

    for (const venta of ventas) {
      const importe = convertirACentimos(venta.total);

      totalCentimos += importe;
      ingresos[venta.metodoPago] += importe;

      // Agrupar productos y sus variantes
      for (const detalle of venta.detalles) {
        const sku = detalle.varianteSku || '';
        const clave = `${detalle.productoId}:${sku}`;

        if (!productosVendidos.has(clave)) {
          productosVendidos.set(clave, {
            productoId: detalle.productoId,
            nombreProducto: detalle.nombreProducto,
            varianteSku: sku || null,
            cantidadVendida: 0
          });
        }

        const producto = productosVendidos.get(clave);

        producto.cantidadVendida += detalle.cantidad;
      }
    }

    // Devolver los resultados del periodo
    return {
      fechaInicio,
      fechaFin,

      cantidadVentas: ventas.length,

      totalVendido: convertirADecimal(totalCentimos),

      ingresosPorMetodo: {
        efectivo: convertirADecimal(ingresos.efectivo),
        sinpe: convertirADecimal(ingresos.sinpe),
        tarjeta: convertirADecimal(ingresos.tarjeta)
      },

      productosVendidos: Array.from(
        productosVendidos.values()
      )
    };
  }



}

module.exports = SaleService;
