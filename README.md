# Portfolio — Elyas Rabhiu

Portfolio personnel (Next.js 16, export statique) déployé sur GitHub Pages.

- `/` : accueil (parcours chronologique, stack, projets, contact)
- `/stage/` : présentation du stage en Indonésie (Pontianak, Université Polnep)

Le bouton « Expérience professionnelle » du parcours lance une transition animée :
un avion fait le trajet Lille → Pontianak sur un globe dessin animé (`src/lib/flight2d.ts`,
carte du monde embarquée via `d3-geo` + `world-atlas`, aucune dépendance réseau).
Le retour fait le trajet inverse.

## Développement

```bash
npm install
npm run dev     # http://localhost:3000/portfolio
npm run build   # export statique dans ./out
```

## Structure

- `src/lib/data.ts` : contenus (profil, stack, projets, stage)
- `src/app/page.tsx` : page d'accueil
- `src/app/stage/page.tsx` : page du stage
- `src/components/FlightProvider.tsx` : orchestration de la transition entre les pages
- `src/components/Banner.tsx` : bannière « coucher de soleil » de la page du stage
