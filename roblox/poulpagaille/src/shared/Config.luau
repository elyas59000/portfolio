--!strict
-- Tous les réglages du jeu sont ici.
local Config = {
	DUREE_MANCHE = 600, -- secondes
	PAUSE_ENTRE_MANCHES = 12,
	MISSIONS_PAR_MANCHE = 6,
	BONUS_VICTOIRE = 50,

	VITESSE = 16,
	VITESSE_SPRINT = 24,
	SAUT = 50,

	ENCRE_RECHARGE = 3,
	ENCRE_PORTEE = 70,
	CAMOUFLAGE_DUREE = 6,
	CAMOUFLAGE_RECHARGE = 10,

	RAYON_REPAIRE = 14,
	TORTILLEMENTS = 25, -- pressions nécessaires pour sortir seul du bocal

	ROBOT_PATROUILLE = 10,
	ROBOT_POURSUITE = 20,
	ROBOT_VUE = 50,
	ROBOT_ANGLE = 60, -- demi-angle du champ de vision, en degrés
	ROBOT_OUIE = 24, -- distance à laquelle il entend un poulpe qui sprinte
	ROBOT_CAPTURE = 5,
	ROBOT_ETOURDI = 4,

	Y_EAU = -2,
}

export type Teinte = { id: string, nom: string, couleur: Color3, prix: number }

local teintes: { Teinte } = {
	{ id = "corail", nom = "Corail", couleur = Color3.fromRGB(255, 111, 97), prix = 0 },
	{ id = "lagon", nom = "Lagon", couleur = Color3.fromRGB(38, 180, 178), prix = 40 },
	{ id = "citron", nom = "Citron", couleur = Color3.fromRGB(247, 208, 70), prix = 80 },
	{ id = "prune", nom = "Prune", couleur = Color3.fromRGB(134, 84, 168), prix = 120 },
	{ id = "menthe", nom = "Menthe", couleur = Color3.fromRGB(143, 219, 168), prix = 180 },
	{ id = "nacre", nom = "Nacre", couleur = Color3.fromRGB(240, 226, 232), prix = 300 },
}

export type Objet = { nom: string, valeur: number, poids: number }

-- poids : multiplicateur de vitesse du porteur
local objets: { [string]: Objet } = {
	cornet = { nom = "Cornet de glace", valeur = 5, poids = 1 },
	sardines = { nom = "Boîte de sardines", valeur = 6, poids = 1 },
	bouee = { nom = "Bouée", valeur = 8, poids = 0.9 },
	couronne = { nom = "Couronne de la Reine des Marées", valeur = 40, poids = 0.9 },
	ampoule = { nom = "Ampoule du phare", valeur = 40, poids = 0.75 },
	gramophone = { nom = "Gramophone", valeur = 30, poids = 0.6 },
}

return table.freeze({
	Reglages = table.freeze(Config),
	Teintes = teintes,
	Objets = objets,
})
