import FlyButton from "@/components/FlyButton";
import { asset } from "@/lib/asset";
import { profile, projects, skills, stage } from "@/lib/data";

function MiniGlobe() {
  return (
    <div className="xp-globe" aria-hidden="true">
      <div className="xp-globe-inner">
        <div className="xp-orbit" />
        <div className="xp-earth">
          <span className="xp-land a" />
          <span className="xp-land b" />
        </div>
        <div className="xp-flag">
          <span className="pole" />
          <span className="cloth" />
        </div>
      </div>
    </div>
  );
}

function TimelineDot({ variant, line }: { variant: "ink" | "orange" | "paper"; line: "first" | "mid" | "last" }) {
  return (
    <div className="tl-rail" aria-hidden="true">
      <div className={`tl-line ${line}`} />
      <div className={`tl-dot ${variant}`} />
    </div>
  );
}

export default function Home() {
  return (
    <div>
      <nav className="nav">
        <div className="nav-inner">
          <a href="#top" className="logo">
            elyas<span className="accent">.</span>r
          </a>
          <div className="nav-links">
            <a href="#parcours">Parcours</a>
            <a href="#stack">Stack</a>
            <a href="#projets">Projets</a>
            <a href={asset(profile.cv)} target="_blank" rel="noreferrer" className="nav-cv">
              CV
            </a>
          </div>
        </div>
      </nav>

      <header id="top" className="hero">
        <div>
          <h1 className="hero-title">
            {profile.firstName}
            <br />
            {profile.lastName}
            <span className="accent">.</span>
          </h1>
        </div>
        <div className="hero-side">
          <div className="eyebrow teal">{profile.role}</div>
          <p className="hero-pitch">{profile.pitch}</p>
          <div className="pill-row">
            <a href={profile.github} target="_blank" rel="noreferrer" className="pill-link">
              GitHub
            </a>
            <a href={profile.linkedin} target="_blank" rel="noreferrer" className="pill-link">
              LinkedIn
            </a>
            <a href={`mailto:${profile.email}`} className="pill-link">
              E-mail
            </a>
          </div>
        </div>
      </header>

      <section className="band">
        <div className="band-inner">
          <div className="label">
            Objectif
            <br />
            professionnel
          </div>
          <p className="band-text">
            Actuellement à la recherche d&apos;une opportunité en alternance ou d&apos;un stage technique. Mon objectif
            est de mettre à profit mes compétences acquises durant mes 3 dernières années de B.U.T informatique. Par la
            suite, j&apos;envisage d&apos;évoluer vers un métier de <mark className="hl-teal">DevOps</mark> ou d&apos;
            <mark className="hl-orange">ingénieur logiciel</mark> avec une possible poursuite d&apos;études en bac +5.
          </p>
        </div>
      </section>

      <section id="parcours" className="section parcours">
        <div className="section-head">
          <h2 className="h2">Parcours</h2>
          <span className="section-note">aujourd&apos;hui → 2021</span>
        </div>

        <div className="timeline">
          <div className="tl-date">2026 — 2027</div>
          <TimelineDot variant="ink" line="first" />
          <div className="tl-body">
            <h3 className="h3">
              BUT Informatique — 3ᵉ année <span className="badge">En cours</span>
            </h3>
            <div className="tl-place">IUT A — Université de Lille</div>
            <p className="tl-desc">En recherche d&apos;alternance ou de stage technique.</p>
          </div>

          <div className="tl-date">2025 — 2026</div>
          <TimelineDot variant="orange" line="mid" />
          <div className="tl-body tl-stack">
            <div>
              <h3 className="h3">BUT Informatique — 2ᵉ année</h3>
              <div className="tl-place flush">IUT A — Université de Lille</div>
            </div>
            <FlyButton to="stage" className="xp-btn" label="Expérience professionnelle : stage en Indonésie">
              <MiniGlobe />
              <span className="xp-text">
                <span className="xp-title">Expérience professionnelle</span>
                <span className="xp-sub">
                  Université Polnep · Pontianak, Indonésie <span className="xp-date">{stage.period}</span>
                </span>
              </span>
              <span className="xp-arrow" aria-hidden="true">
                →
              </span>
            </FlyButton>
          </div>

          <div className="tl-date">2024 — 2025</div>
          <TimelineDot variant="paper" line="mid" />
          <div className="tl-body">
            <h3 className="h3">BUT Informatique — 1ʳᵉ année</h3>
            <div className="tl-place">IUT A — Université de Lille</div>
            <p className="tl-desc">
              Spécialisation Réalisation d&apos;Applications. Approfondissement en architecture logicielle, gestion de
              bases de données relationnelles et automatisation de déploiements.
            </p>
          </div>

          <div className="tl-date">2021 — 2024</div>
          <TimelineDot variant="paper" line="last" />
          <div className="tl-body last">
            <h3 className="h3">Baccalauréat Général</h3>
            <div className="tl-place">Lycée Montebello</div>
            <p className="tl-desc">
              Spécialités Mathématiques et NSI (Numérique et Sciences Informatiques). Mention Assez Bien.
            </p>
          </div>
        </div>
      </section>

      <section id="stack" className="section stack">
        <h2 className="h2 mb40">Stack</h2>
        <div className="stack-grid">
          {skills.map((s) => (
            <div key={s.num} className="stack-col">
              <div className="stack-cat">
                {s.num} — {s.category}
              </div>
              <div className="chips">
                {s.items.map((it) => (
                  <span key={it} className="chip">
                    {it}
                  </span>
                ))}
              </div>
            </div>
          ))}
        </div>
      </section>

      <section id="projets" className="projects">
        <div className="projects-inner">
          <div className="section-head mb48">
            <h2 className="h2">Projets</h2>
            <span className="section-note dim">Réalisations techniques</span>
          </div>
          <div>
            {projects.map((p) => (
              <article key={p.num} className="project">
                <div className="project-num">{p.num}</div>
                <div className="project-img">
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img src={asset(p.image)} alt={p.title} loading="lazy" />
                </div>
                <div className="project-body">
                  <h3 className="h3">{p.title}</h3>
                  <p className="project-desc">{p.desc}</p>
                  <div className="tags">
                    {p.tech.map((t) => (
                      <span key={t} className="tag">
                        {t}
                      </span>
                    ))}
                  </div>
                  <div className="project-links">
                    <a href={p.repo} target="_blank" rel="noreferrer">
                      Code ↗
                    </a>
                    {p.demo && (
                      <a href={p.demo.href} target="_blank" rel="noreferrer">
                        {p.demo.label} ↗
                      </a>
                    )}
                    {p.stage && (
                      <FlyButton to="stage" className="project-stage-link">
                        Voir le stage →
                      </FlyButton>
                    )}
                  </div>
                </div>
              </article>
            ))}
          </div>
        </div>
      </section>

      <footer className="footer">
        <div className="label mb20">Contact</div>
        <h2 className="footer-title">
          Prêt à<br />
          collaborer ?
        </h2>
        <a href={`mailto:${profile.email}`} className="footer-mail">
          {profile.email}
        </a>
        <div className="footer-bottom">
          <span>© 2026 Elyas Rabhiu</span>
          <span>{profile.domain}</span>
        </div>
      </footer>
    </div>
  );
}
