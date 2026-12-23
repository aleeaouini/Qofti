# Qofti

Application mobile de livraison de fruits et légumes pour Jedaida (Tunisie).
Paiement en cash à la livraison.

## Contenu
| Dossier | Description | Technologie |
|---|---|---|
| `qofti_front` | Application client | Flutter |
| `qofti_back` | API REST | Node.js, Express, PostgreSQL |
| `qofti_admin` | Panneau d'administration web | React, TypeScript, Vite |

## Fonctionnalités
- Catalogue, recherche, catégories, détail produit
- Panier, codes promo gérés depuis l'admin
- Connexion par téléphone , plusieurs adresses avec position sur carte
- Commande avec créneau, suivi du statut, historique, avis
- Admin : commandes, produits et stock, codes promo, avis
- Prix, stock et promos calculés côté serveur

## Lancer le projet

### 1. API
```bash
cd qofti_back
cp .env.example .env   
docker compose up -d
npm install
npm run dev
```
Base de données (PowerShell) :
```powershell
Get-Content schema.sql | docker exec -i qofti-db psql -U qofti -d qofti
Get-ChildItem migrations\*.sql | Sort-Object Name | ForEach-Object {
  Get-Content -LiteralPath $_.FullName | docker exec -i qofti-db psql -U qofti -d qofti
}
```
### 2. Admin
```bash
cd qofti_admin
npm install
npm run dev     # http://localhost:5173
```
### 3. Application
```bash
cd qofti_front
flutter pub get
flutter run -d chrome
```
