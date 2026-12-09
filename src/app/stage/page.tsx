import type { Metadata } from "next";
import Banner from "@/components/Banner";
import FlyButton from "@/components/FlyButton";
import { asset } from "@/lib/asset";
import { stage } from "@/lib/data";

export const metadata: Metadata = {
  title: "Stage en Indonésie | Elyas Rabhiu",
  description:
    "Stage de BUT Informatique à Pontianak (Indonésie) : conception d'un système d'information de gestion pour l'atelier Supermoto Home Garage.",
};

const facts = [
  { k: "Ville", v: stage.city },
  { k: "Structure", v: stage.structure },
  { k: "Période", v: stage.period },
  { k: "Client", v: stage.client },
];

export default function Stage() {
  return (
    <div>
      <nav className="nav">
        <div className="nav-inner">
          <FlyButton to="home" className="nav-back">
            ← Retour au parcours
          </FlyButton>
          <span className="logo">
            elyas<span className="accent">.</span>r
          </span>
        </div>
      </nav>

      <Banner />
      <div className="page-icon-wrap">
        <div className="page-icon" role="img" aria-label="Drapeau de l'Indonésie">
          <span className="red" />
          <span className="white" />
        </div>
      </div>

      <header className="stage-hero">
        <div className="stage-intro">
          <div>
            <div className="eyebrow teal small mb18">Stage · BUT Informatique 2ᵉ année · 2026</div>
            <h1 className="stage-title">
              Indonésie<span className="accent">.</span>
            </h1>
            <p className="stage-lead">
              Conception et développement d&apos;un système d&apos;information de gestion (S.I.G) web pour un atelier
              de moto à Pontianak.
            </p>
            <a href={stage.repo} target="_blank" rel="noreferrer" className="underline-link">
              Code du projet ↗
            </a>
          </div>
          <dl className="facts">
            {facts.map((f) => (
              <div key={f.k} className="fact">
                <dt>{f.k}</dt>
                <dd>{f.v}</dd>
              </div>
            ))}
          </dl>
        </div>
        <figure className="stage-photo">
          <div className="stage-photo-frame">
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={asset("/home-garage.jpg")} alt="Atelier Supermoto Home Garage à Pontianak" />
          </div>
          <figcaption>Supermoto Home Garage, Pontianak</figcaption>
        </figure>
      </header>

      <section className="stage-details">
        <div className="stage-details-inner">
          <div className="row">
            <div className="label">
              <span className="accent">01</span> — Contexte
            </div>
            <div className="ctx">
              <p className="lead-display">
                Supermoto Home Garage est un atelier de Pontianak spécialisé dans l&apos;entretien des motos
                supermotard. Son fonctionnement était entièrement manuel.
              </p>
              <p className="body-text">
                Les clients attendaient sans connaître leur position dans la file, et les prestations passaient
                oralement des mécaniciens au gérant : certaines n&apos;étaient jamais enregistrées ni facturées.
                L&apos;objectif était de remplacer ce fonctionnement par une application web de gestion.
              </p>
            </div>
          </div>

          <div className="row">
            <div className="label">
              <span className="accent">02</span> — Missions
            </div>
            <ol className="missions">
              {stage.missions.map((m, i) => (
                <li key={m.title}>
                  <span className="m-idx">{String.fromCharCode(97 + i)}.</span>
                  <div>
                    <span className="m-title">{m.title}</span>
                    <span className="m-desc">{m.desc}</span>
                  </div>
                </li>
              ))}
            </ol>
          </div>

          <div className="row">
            <div className="label">
              <span className="accent">03</span> — Stack
            </div>
            <div className="stage-stack">
              <div className="chips">
                {stage.stack.map((s) => (
                  <span key={s} className="chip outlined">
                    {s}
                  </span>
                ))}
              </div>
              <div className="stack-note">Méthode en cascade · Tests fonctionnels en boîte noire</div>
            </div>
          </div>
        </div>
      </section>

      <section className="retiens">
        <div className="row">
          <div className="label">
            <span className="accent">04</span> — Ce que j&apos;en retiens
          </div>
          <p className="lead-display">
            Une expérience enrichissante qui m&apos;a fait développer mon autonomie : j&apos;ai réalisé ce stage avec un
            framework (Laravel) et un langage (PHP) que je ne connaissais pas, tout en communiquant en anglais.
          </p>
        </div>
      </section>

      <footer className="stage-footer">
        <div className="stage-footer-inner">
          <div>
            <div className="eyebrow light-teal mb16">Merci, en indonésien</div>
            <div className="thanks">
              Terima
              <br />
              kasih<span className="accent-l">.</span>
            </div>
          </div>
          <FlyButton to="home" className="home-btn">
            Rentrer à Lille ←
          </FlyButton>
        </div>
      </footer>
    </div>
  );
}
