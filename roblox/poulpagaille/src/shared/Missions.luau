--!strict
-- Liste des bêtises et suivi de leur avancement (aucune dépendance au moteur).
export type Mission = {
	evenement: string,
	texte: string,
	indice: string,
	but: number,
	fait: number,
}

local Missions = {}

Missions.CATALOGUE = {
	{ evenement = "depot:cornet", texte = "Rapporter des cornets de glace", indice = "Glacier, au nord de la place", but = 3 },
	{ evenement = "depot:sardines", texte = "Rapporter des boîtes de sardines", indice = "Poissonnerie, au nord-est", but = 4 },
	{ evenement = "depot:bouee", texte = "Rapporter des bouées", indice = "Sur la plage et la jetée", but = 2 },
	{ evenement = "depot:couronne", texte = "Dérober la couronne", indice = "Musée : le levier ouvre la réserve 15 s", but = 1 },
	{ evenement = "depot:ampoule", texte = "Éteindre le phare pour de bon", indice = "L'ampoule est tout en haut", but = 1 },
	{ evenement = "depot:gramophone", texte = "Confisquer la musique", indice = "Kiosque à musique. C'est lourd !", but = 1 },
	{ evenement = "encre:transat", texte = "Encrer des transats", indice = "Sur la plage", but = 5 },
	{ evenement = "encre:affiche", texte = "Barbouiller les affiches du maire", indice = "Panneaux autour de la place", but = 3 },
	{ evenement = "encre:robot", texte = "Encrer Astik, le robot nettoyeur", indice = "Il n'aime pas ça", but = 3 },
	{ evenement = "cloche", texte = "Sonner la cloche du port", indice = "Près de la jetée. Très bruyant !", but = 1 },
	{ evenement = "frites", texte = "Engloutir des barquettes de frites", indice = "Tables du café", but = 6 },
	{ evenement = "chateau", texte = "Écrabouiller des châteaux de sable", indice = "Sur la plage", but = 4 },
	{ evenement = "artifice", texte = "Lancer le feu d'artifice en avance", indice = "Au bout de la jetée", but = 1 },
}

-- aleatoire(n) renvoie un entier entre 1 et n
function Missions.tirer(nombre: number, aleatoire: (number) -> number): { Mission }
	local pioche = table.clone(Missions.CATALOGUE)
	local liste: { Mission } = {}
	for _ = 1, math.min(nombre, #pioche) do
		local modele = table.remove(pioche, aleatoire(#pioche)) :: any
		table.insert(liste, {
			evenement = modele.evenement,
			texte = modele.texte,
			indice = modele.indice,
			but = modele.but,
			fait = 0,
		})
	end
	return liste
end

-- Renvoie la mission si l'événement l'a fait avancer, sinon nil.
function Missions.avancer(liste: { Mission }, evenement: string): Mission?
	for _, mission in liste do
		if mission.evenement == evenement and mission.fait < mission.but then
			mission.fait += 1
			return mission
		end
	end
	return nil
end

function Missions.toutesFinies(liste: { Mission }): boolean
	for _, mission in liste do
		if mission.fait < mission.but then
			return false
		end
	end
	return true
end

return Missions
