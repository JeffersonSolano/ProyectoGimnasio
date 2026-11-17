const mongoose = require('mongoose');

// Tokens invalidados al cerrar sesión.
// El TTL de expiresAt los elimina automáticamente de MongoDB.
const authTokenSchema = new mongoose.Schema(
  {
    tokenHash: {
      type: String,
      required: true,
      unique: true
    },

    expiresAt: {
      type: Date,
      required: true
    }
  },
  {
    collection: 'tokens_invalidos'
  }
);

authTokenSchema.index({ expiresAt: 1 }, { expireAfterSeconds: 0 });

module.exports = mongoose.model('AuthToken', authTokenSchema);
