// Carga backend/.env
require("./environment");

// Datos de pago del gimnasio que ve el cliente antes de enviar una
// solicitud de membresía (HU-09). El pago se hace fuera del sistema.
// Se pueden cambiar en backend/.env sin tocar el código.
class PaymentInfo {

  static get datos() {
    const env = process.env;

    return {
      sinpe: {
        numero: env.GIMNASIO_SINPE_NUMERO || "8888-0000",
        titular: env.GIMNASIO_SINPE_TITULAR || "Gimnasio Demo S.A."
      },
      transferencia: {
        banco: env.GIMNASIO_BANCO || "Banco de prueba",
        cuentaIban: env.GIMNASIO_CUENTA_IBAN || "CR00 0000 0000 0000 0000 00",
        titular: env.GIMNASIO_CUENTA_TITULAR || "Gimnasio Demo S.A.",
        cedulaJuridica: env.GIMNASIO_CEDULA_JURIDICA || "3-101-000000"
      }
    };
  }
}

module.exports = PaymentInfo;
