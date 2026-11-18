const crypto = require("node:crypto");
const cloudinary = require("cloudinary").v2;

const ComprobanteStorage = require(
  "../src/services/portal/comprobante.storage"
);

// Comprobantes de ejemplo para los datos de demostración.
// Se suben a Cloudinary igual que los reales (privados) y se devuelve el
// identificador que va en comprobanteUrl.

function configurado() {
  const { CLOUDINARY_CLOUD_NAME, CLOUDINARY_API_KEY, CLOUDINARY_API_SECRET } =
    process.env;
  if (!CLOUDINARY_CLOUD_NAME || !CLOUDINARY_API_KEY || !CLOUDINARY_API_SECRET) {
    return false;
  }
  cloudinary.config({
    cloud_name: CLOUDINARY_CLOUD_NAME,
    api_key: CLOUDINARY_API_KEY,
    api_secret: CLOUDINARY_API_SECRET,
    secure: true
  });
  return true;
}

function carpeta(clienteId) {
  const base = (process.env.CLOUDINARY_FOLDER || "gimnasio").replace(/\/+$/, "");
  return `${base}/comprobantes/${clienteId}`;
}

function escapar(texto) {
  return String(texto)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;");
}

// Imagen tipo captura de SINPE / transferencia (se convierte a PNG al subir)
function svgComprobante(d) {
  const filas = [
    ["Monto", d.monto],
    ["Fecha", d.fecha],
    ["Método", d.metodo],
    ["Referencia", d.referencia],
    ["Destino", "Gimnasio (cuenta de prueba)"]
  ];

  return `<svg xmlns="http://www.w3.org/2000/svg" width="480" height="560">
  <rect width="480" height="560" fill="#f4f6fb"/>
  <rect x="24" y="24" width="432" height="512" rx="18" fill="#ffffff" stroke="#d6dbe6"/>
  <circle cx="240" cy="96" r="34" fill="#16a34a"/>
  <path d="M224 96 l11 11 l22 -24" stroke="#fff" stroke-width="7" fill="none"/>
  <text x="240" y="168" font-family="Arial" font-size="24" font-weight="bold" text-anchor="middle" fill="#111827">${escapar(d.titulo)}</text>
  <text x="240" y="196" font-family="Arial" font-size="15" text-anchor="middle" fill="#6b7280">Comprobante de prueba</text>
  ${filas.map(([etiqueta, valor], i) => `
  <text x="56" y="${252 + i * 52}" font-family="Arial" font-size="15" fill="#6b7280">${escapar(etiqueta)}</text>
  <text x="424" y="${252 + i * 52}" font-family="Arial" font-size="16" font-weight="bold" text-anchor="end" fill="#111827">${escapar(valor)}</text>
  <line x1="56" y1="${270 + i * 52}" x2="424" y2="${270 + i * 52}" stroke="#eef0f4"/>`).join("")}
  <text x="240" y="512" font-family="Arial" font-size="13" text-anchor="middle" fill="#9ca3af">Documento de demostración - sin validez</text>
</svg>`;
}

// PDF de una página con texto (con su tabla xref correcta)
function pdfComprobante(d) {
  const lineas = [
    [20, d.titulo],
    [12, "Comprobante de prueba"],
    [12, ""],
    [12, `Monto: ${d.monto}`],
    [12, `Fecha: ${d.fecha}`],
    [12, `Metodo: ${d.metodo}`],
    [12, `Referencia: ${d.referencia}`],
    [12, "Destino: Gimnasio (cuenta de prueba)"],
    [12, ""],
    [10, "Documento de demostracion - sin validez"]
  ];

  const texto = lineas
    .map(([tam, linea], i) =>
      `BT /F1 ${tam} Tf 60 ${740 - i * 28} Td ` +
      `(${linea.replace(/[\\()]/g, "\\$&")}) Tj ET`)
    .join("\n");

  const objetos = [
    "<< /Type /Catalog /Pages 2 0 R >>",
    "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
    "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] " +
      "/Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>",
    "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
    `<< /Length ${Buffer.byteLength(texto, "latin1")} >>\nstream\n${texto}\nendstream`
  ];

  let pdf = "%PDF-1.4\n";
  const posiciones = [];
  objetos.forEach((obj, i) => {
    posiciones.push(Buffer.byteLength(pdf, "latin1"));
    pdf += `${i + 1} 0 obj\n${obj}\nendobj\n`;
  });

  const xref = Buffer.byteLength(pdf, "latin1");
  pdf += `xref\n0 ${objetos.length + 1}\n0000000000 65535 f \n`;
  pdf += posiciones.map((p) => `${String(p).padStart(10, "0")} 00000 n \n`).join("");
  pdf += `trailer\n<< /Size ${objetos.length + 1} /Root 1 0 R >>\n`;
  pdf += `startxref\n${xref}\n%%EOF\n`;

  return Buffer.from(pdf, "latin1");
}

function subir(buffer, opciones) {
  return new Promise((resolver, rechazar) => {
    cloudinary.uploader
      .upload_stream(opciones, (error, r) => (error ? rechazar(error) : resolver(r)))
      .end(buffer);
  });
}

class ComprobantesDemo {}

ComprobantesDemo.configurado = configurado;

// formato: "png" (imagen) o "pdf"
ComprobantesDemo.subir = async function (clienteId, formato, datos) {
  const opciones = {
    folder: carpeta(clienteId),
    public_id: crypto.randomUUID(),
    type: "authenticated",
    resource_type: "image"
  };

  const buffer = formato === "pdf"
    ? pdfComprobante(datos)
    : Buffer.from(svgComprobante(datos));

  if (formato !== "pdf") opciones.format = "png";

  const r = await subir(buffer, opciones);
  return `${r.public_id}.${formato}`;
};

// Borra los archivos de solicitudes que se van a reemplazar
ComprobantesDemo.eliminar = async function (identificadores) {
  for (const id of identificadores) {
    await ComprobanteStorage.eliminar(id);
  }
};

module.exports = ComprobantesDemo;
