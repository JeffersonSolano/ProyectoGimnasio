const ClientService = require('../../services/client/client.service');
const ResponseUtil = require('../../utils/response.util');

class ClientController {

  static async createClient(req, res, next) {
    try {
      const resultado = await ClientService.createClient(req.body);

      return ResponseUtil.success(
        res,
        resultado,
        'Cliente registrado correctamente. La cuenta de acceso fue creada.',
        201
      );
    } catch (error) {
      next(error);
    }
  }

  static async listClients(req, res, next) {
    try {
      const clientes = await ClientService.listClients(req.query.buscar);

      return ResponseUtil.success(
        res,
        clientes,
        'Clientes obtenidos correctamente.'
      );
    } catch (error) {
      next(error);
    }
  }

  static async getClient(req, res, next) {
    try {
      const cliente = await ClientService.getClient(req.params.id);

      return ResponseUtil.success(
        res,
        cliente,
        'Cliente obtenido correctamente.'
      );
    } catch (error) {
      next(error);
    }
  }

  static async deleteClient(req, res, next) {
    try {
      const resultado = await ClientService.deleteClient(req.params.id);

      return ResponseUtil.success(
        res,
        resultado,
        'Cliente y sus datos asociados eliminados correctamente.'
      );
    } catch (error) {
      next(error);
    }
  }

  static async updateClient(req, res, next) {
    try {
      const cliente = await ClientService.updateClient(
        req.params.id,
        req.body
      );

      return ResponseUtil.success(
        res,
        cliente,
        'Cliente actualizado correctamente.'
      );
    } catch (error) {
      next(error);
    }
  }
}

module.exports = ClientController;
