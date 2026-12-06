import { readFile } from 'node:fs/promises';

const [projectId, option, ...extra] = process.argv.slice(2);
const emulator = option === '--emulator';
if (!projectId || (option && !emulator) || extra.length > 0) {
  console.error('Usage : node scripts/seed_catalogue.mjs PROJET [--emulator]');
  process.exit(1);
}

const host = emulator ? 'http://127.0.0.1:8080' : 'https://firestore.googleapis.com';
const token = emulator ? 'owner' : process.env.MIAGED_ACCESS_TOKEN?.trim();
if (!token) {
  console.error('Renseignez MIAGED_ACCESS_TOKEN avec un jeton OAuth Google Cloud.');
  process.exit(1);
}

const articles = [
  ['01-tshirt-ecru', 'T-shirt blanc', 'Haut', 'M', 'Fil & Forme', 16],
  ['02-pull-creme', 'Pull en maille crème', 'Haut', 'M', 'Maison Sauge', 34],
  ['03-jean-bleu', 'Jean droit bleu', 'Pantalon', '40', 'Atelier Nord', 38],
  ['04-veste-jean', 'Veste en jean délavé', 'Veste', 'L', 'Atelier Nord', 52],
  ['05-robe-verte', 'Robe vert menthe', 'Robe', 'S', 'Maison Sauge', 32],
  ['06-tshirt-noir', 'T-shirt noir', 'Haut', 'L', 'Fil & Forme', 14],
  ['07-chemise-blanche', 'Chemise blanche', 'Haut', 'M', 'Maison Sauge', 28],
  ['08-veste-noire', 'Veste noire', 'Veste', 'L', 'Atelier Nord', 48],
  ['09-manteau-bicolore', 'Manteau camel', 'Manteau', 'M', 'Maison Sauge', 65],
  ['10-chemise-oxford', 'Chemise en coton', 'Haut', 'S', 'Fil & Forme', 26],
  ['11-sweat-capuche', 'Sweat à capuche noir', 'Haut', 'XL', 'Atelier Nord', 29],
  ['12-jean-clair', 'Jean brut', 'Pantalon', '42', 'Atelier Nord', 42],
];

const database = `projects/${projectId}/databases/(default)`;
const now = Date.now();

try {
  const writes = await Promise.all(
    articles.map(async ([id, title, category, size, brand, price], index) => {
      const image = await readFile(new URL(`photos/${id}.jpg`, import.meta.url));
      if (image.length > 250 * 1024 || image[0] !== 0xff || image[1] !== 0xd8) {
        throw new Error(`Photo JPEG invalide ou trop volumineuse : ${id}`);
      }
      return {
        update: {
          name: `${database}/documents/clothes/demo-${id}`,
          fields: {
            title: { stringValue: title },
            category: { stringValue: category },
            size: { stringValue: size },
            brand: { stringValue: brand },
            price: { integerValue: String(price) },
            image: { bytesValue: image.toString('base64') },
            ownerUid: { stringValue: 'catalogue-demo' },
            createdAt: { timestampValue: new Date(now - index * 1000).toISOString() },
          },
        },
      };
    }),
  );
  const response = await fetch(`${host}/v1/${database}/documents:commit`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ writes }),
    signal: AbortSignal.timeout(30_000),
  });
  if (!response.ok) {
    const body = await response.json().catch(() => ({}));
    throw new Error(body.error?.message ?? `Erreur HTTP ${response.status}`);
  }
  console.log(`${articles.length} vêtements initialisés dans ${projectId}.`);
} catch (error) {
  console.error(`Importation impossible. ${error.message}`);
  process.exitCode = 1;
}
