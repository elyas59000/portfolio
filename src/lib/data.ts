export const profile = {
  firstName: "Elyas",
  lastName: "Rabhiu",
  role: "Développeur Fullstack · Lille",
  pitch:
    "Étudiant en 3ᵉ année de B.U.T Informatique, je dispose de compétences en conception et réalisation d'applications.",
  email: "elyas.rabhiu@gmail.com",
  github: "https://github.com/elyas59000",
  linkedin: "https://www.linkedin.com/in/elyas-rabhiu-89b72a382/",
  cv: "/cv.pdf",
  domain: "elyas-rabhiu.fr",
};

export const skills = [
  { num: "01", category: "Frontend", items: ["React", "Angular", "TypeScript", "HTML", "CSS", "JavaFX"] },
  {
    num: "02",
    category: "Backend",
    items: ["Java", "JEE", "Spring", "Spring Boot", "JPA", "Hibernate", "Laravel", "PHP (Eloquent)", "Node.js (Express)"],
  },
  { num: "03", category: "Bases de données", items: ["PostgreSQL", "H2", "MongoDB", "Redis", "Cassandra"] },
  {
    num: "04",
    category: "Système & DevOps",
    items: [
      "Linux (Debian/ZorinOS)",
      "Bash",
      "Configuration SSH",
      "Git / GitLab CI/CD",
      "Docker",
      "Podman",
      "Vagrant",
      "VirtualBox",
      "VMware",
      "C",
      "Go",
    ],
  },
  { num: "05", category: "IA & Data", items: ["Pandas", "Scikit-Learn", "Seaborn"] },
  { num: "06", category: "Outils", items: ["VS Code", "IntelliJ"] },
];

export type Project = {
  num: string;
  title: string;
  desc: string;
  tech: string[];
  repo: string;
  image: string;
  demo?: { href: string; label: string };
  /** Links to the internship page (with the flight transition). */
  stage?: boolean;
};

export const projects: Project[] = [
  {
    num: "01",
    title: "Backend de gestion « Supermoto-garage »",
    desc: "Conception et réalisation complète d'un système de gestion de garage structuré autour d'une base de données.",
    tech: ["Laravel", "PHP", "Eloquent ORM", "MySQL", "Architecture MVC", "Algorithme FIFO"],
    repo: "https://github.com/elyas59000/supermoto-garage",
    image: "/supermoto.png",
    stage: true,
  },
  {
    num: "02",
    title: "Tales of Danmaku — moteur de jeu web",
    desc: "Développement d'un jeu de type Shoot'em up (Bullet Hell) coopératif en temps réel, avec moteur de rendu 2D et synchronisation réseau.",
    tech: ["TypeScript", "Canvas HTML5", "CSS", "Node.js", "Socket.IO", "Docker"],
    repo: "https://github.com/elyas59000/tales-of-danmaku",
    image: "/maintitle.png",
  },
  {
    num: "03",
    title: "API RESTful backend « EcoDrop »",
    desc: "Développement d'une API backend sécurisée et multi-format (JSON/XML) pour la gestion et la gamification d'un réseau de recyclage.",
    tech: ["Java EE", "Architecture REST", "SQL avancé", "Sécurité RBAC", "Bruno"],
    repo: "https://github.com/elyas59000/SAE-REST",
    image: "/ecodrop.png",
  },
  {
    num: "04",
    title: "Déploiement serveur Matrix Synapse",
    desc: "Installation, sécurisation et maintenance opérationnelle d'un serveur de messagerie instantanée décentralisé sous environnement Linux.",
    tech: ["Debian CLI", "PostgreSQL", "Matrix Synapse", "Nginx", "Tunnels SSH"],
    repo: "https://github.com/elyas59000/SAE-DEPLOIEMENT-MATRIX",
    image: "/matrix.jpg",
  },
  {
    num: "05",
    title: "Jeu de labyrinthe",
    desc: "Développement d'un jeu intégrant des algorithmes de génération de labyrinthe aléatoire.",
    tech: ["Java", "JavaFX", "JUnit", "Git"],
    repo: "https://github.com/elyas59000/projet-labyrinthe",
    image: "/labyrinthe.png",
    demo: { href: "https://labyrintheweb.netlify.app/#", label: "Démo" },
  },
  {
    num: "06",
    title: "Moteur d'appariement par graphes",
    desc: "Application d'optimisation permettant d'associer automatiquement des étudiants à des universités européennes selon de multiples contraintes.",
    tech: ["Java", "JavaFX", "Algorithmique des graphes", "UML", "Figma"],
    repo: "https://github.com/elyas59000/SAE-appariement",
    image: "/sae-appariement.png",
    demo: {
      href: "https://www.figma.com/design/bF0yAhsahym878TCPDJnVv/maquette-du-projet-appariement?node-id=0-1&t=eDy4Y36cYSRr2FbW-1",
      label: "Maquette",
    },
  },
];

export const stage = {
  period: "10 avril — 30 juin 2026",
  city: "Pontianak, Kalimantan Ouest",
  structure: "Université Polnep (Politeknik Negeri Pontianak)",
  client: "Supermoto Home Garage",
  repo: "https://github.com/elyas59000/supermoto-garage",
  missions: [
    {
      title: "Analyse et conception",
      desc: "Entretiens avec le gérant, modélisation de la base de données, maquettes sur Figma.",
    },
    {
      title: "File d'attente FIFO",
      desc: "Ordre de passage basé sur l'heure d'arrivée, avec attribution automatique d'un numéro.",
    },
    {
      title: "Back-office",
      desc: "Gestion des services, des mécaniciens et des transactions, statistiques sur le tableau de bord.",
    },
    {
      title: "Affichage public",
      desc: "Avancement des réparations en temps réel et temps d'attente estimé, consultables sans connexion.",
    },
  ],
  stack: ["Laravel 11", "PHP", "MySQL", "Eloquent ORM", "Blade", "Laragon"],
};
