--!strict
-- Chef d'orchestre : manches, joueurs, chapardage, encre, bocal, boutique.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local TweenService = game:GetService("TweenService")

local Commun = ReplicatedStorage:WaitForChild("Commun")
local Config = require(Commun.Config)
local Missions = require(Commun.Missions)
local Formes = require(script.Parent.Formes)
local Monde = require(script.Parent.Monde)
local Poulpe = require(script.Parent.Poulpe)
local Robot = require(script.Parent.Robot)
local C = Config.Reglages

type Profil = {
	perles: number,
	possede: { [string]: boolean },
	teinte: string,
	charge: boolean, -- false : sauvegarde illisible, on n'écrit rien
	porte: Model?,
	sprint: boolean,
	camoufleJusqua: number,
	camouflagePret: number,
	encrePrete: number,
	enBocal: boolean,
	tortille: number,
	tortilleLe: number,
}

local ENCRE = Color3.fromRGB(48, 38, 66)

-- ---------------------------------------------------------------- communication

local reseau = Instance.new("Folder")
reseau.Name = "Reseau"
local function distant(nom: string): RemoteEvent
	local r = Instance.new("RemoteEvent")
	r.Name = nom
	r.Parent = reseau
	return r
end
local rEtat, rAnnonce, rEffet = distant("Etat"), distant("Annonce"), distant("Effet")
local rEncre, rCamouflage, rPoser = distant("Encre"), distant("Camouflage"), distant("Poser")
local rSprint, rTortiller, rBoutique = distant("Sprint"), distant("Tortiller"), distant("Boutique")
reseau.Parent = ReplicatedStorage

-- ---------------------------------------------------------------- état

local modelePoulpe = Poulpe.fabriquer(Config.Teintes[1].couleur)
modelePoulpe.Parent = StarterPlayer

local profils: { [Player]: Profil } = {}
local monde: Monde.Monde
local robot: Robot.Robot
local missions: { Missions.Mission } = {}
local phase = "Attente"
local finA = 0
local missionsReussies = false

local function heure(): number
	return workspace:GetServerTimeNow()
end

local function envoyerEtat(joueur: Player?)
	local etat = { phase = phase, finA = finA, missions = missions, reussi = missionsReussies }
	if joueur then
		rEtat:FireClient(joueur, etat)
	else
		rEtat:FireAllClients(etat)
	end
end

local function racineDe(joueur: Player): BasePart?
	local perso = joueur.Character
	local racine = perso and perso:FindFirstChild("HumanoidRootPart")
	return if racine and racine:IsA("BasePart") then racine else nil
end

local function teinteDe(id: string): Config.Teinte
	for _, t in Config.Teintes do
		if t.id == id then
			return t
		end
	end
	return Config.Teintes[1]
end

local function estCamoufle(profil: Profil): boolean
	return heure() < profil.camoufleJusqua
end

local function actualiser(joueur: Player)
	local profil = profils[joueur]
	if not profil then
		return
	end
	local camoufle = estCamoufle(profil)
	local possede = {}
	for id in profil.possede do
		table.insert(possede, id)
	end
	joueur:SetAttribute("Perles", profil.perles)
	joueur:SetAttribute("Teinte", profil.teinte)
	joueur:SetAttribute("Possede", table.concat(possede, ","))
	joueur:SetAttribute("EnBocal", profil.enBocal)
	joueur:SetAttribute("Tortille", profil.tortille / C.TORTILLEMENTS)
	joueur:SetAttribute("Camoufle", camoufle)
	joueur:SetAttribute("CamouflagePret", profil.camouflagePret)
	joueur:SetAttribute("EncrePrete", profil.encrePrete)

	local genre = profil.porte and profil.porte:GetAttribute("Objet")
	local objet = if genre then Config.Objets[genre :: string] else nil
	joueur:SetAttribute("Porte", if objet then objet.nom else nil)

	local perso = joueur.Character
	local humanoide = perso and perso:FindFirstChildOfClass("Humanoid")
	if perso and humanoide then
		local vitesse = if camoufle then 5 elseif profil.sprint then C.VITESSE_SPRINT else C.VITESSE
		humanoide.WalkSpeed = vitesse * (if objet then objet.poids else 1)
		humanoide.JumpPower = C.SAUT
		Poulpe.habiller(perso, teinteDe(profil.teinte).couleur, camoufle)
	end
end

local function gagner(joueur: Player, perles: number)
	local profil = profils[joueur]
	if profil then
		profil.perles += perles
		actualiser(joueur)
	end
end

-- ---------------------------------------------------------------- missions

local function evenement(nom: string)
	if phase ~= "Jeu" then
		return
	end
	local mission = Missions.avancer(missions, nom)
	if mission then
		envoyerEtat()
		if mission.fait == mission.but then
			rAnnonce:FireAllClients("Bêtise accomplie : " .. mission.texte, "succes")
			for joueur in profils do
				gagner(joueur, 10)
			end
		end
	end
end

-- ---------------------------------------------------------------- chapardage

local function figer(modele: Model, ancre: boolean)
	for _, p in modele:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = ancre
		elseif p:IsA("ProximityPrompt") then
			p.Enabled = ancre
		end
	end
end

local function poser(joueur: Player)
	local profil = profils[joueur]
	local objet = profil and profil.porte
	if not objet then
		return
	end
	profil.porte = nil
	if objet.Parent and objet.PrimaryPart then
		local lien = objet.PrimaryPart:FindFirstChild("Lien")
		if lien then
			lien:Destroy()
		end
		figer(objet, true)
		local racine = racineDe(joueur)
		local depart = if racine then (racine.CFrame * CFrame.new(0, 1, -2.5)).Position else objet.PrimaryPart.Position
		local exclus: { Instance } = { objet }
		for autre in profils do
			if autre.Character then
				table.insert(exclus, autre.Character)
			end
		end
		if robot then
			table.insert(exclus, robot.modele)
		end
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = exclus
		params.IgnoreWater = true
		local sol = workspace:Raycast(depart, Vector3.new(0, -100, 0), params)
		local y = if sol then sol.Position.Y else 0
		local pivot = objet.PrimaryPart
		local demi = if pivot:IsA("Part") and pivot.Shape == Enum.PartType.Cylinder then pivot.Size.X / 2 else pivot.Size.Y / 2
		local rotation = objet:GetAttribute("Rotation") :: CFrame
		objet:PivotTo(CFrame.new(depart.X, y + demi, depart.Z) * rotation)
	end
	actualiser(joueur)
end

local function prendre(joueur: Player, objet: Model)
	local profil, racine, base = profils[joueur], racineDe(joueur), objet.PrimaryPart
	if not profil or not racine or not base or profil.enBocal or objet:GetAttribute("Pris") then
		return
	end
	if profil.porte then
		poser(joueur)
	end
	objet:SetAttribute("Pris", true)
	if not objet:GetAttribute("Rotation") then
		objet:SetAttribute("Rotation", base.CFrame.Rotation)
	end
	objet:PivotTo(racine.CFrame * CFrame.new(0, 3.6, 0.2) * (objet:GetAttribute("Rotation") :: CFrame))
	local lien = Instance.new("WeldConstraint")
	lien.Name = "Lien"
	lien.Part0, lien.Part1 = racine, base
	lien.Parent = base
	figer(objet, false)
	profil.porte = objet
	objet:SetAttribute("Pris", nil)
	profil.camoufleJusqua = 0
	rEffet:FireAllClients("Prise", racine.Position)
	actualiser(joueur)
end

local function deposer(joueur: Player, profil: Profil)
	local objet = profil.porte
	if not objet then
		return
	end
	local genre = objet:GetAttribute("Objet") :: string
	local infos = Config.Objets[genre]
	profil.porte = nil
	objet:Destroy()
	gagner(joueur, infos.valeur)
	rAnnonce:FireAllClients(`{joueur.DisplayName} rapporte : {infos.nom} (+{infos.valeur} perles)`, "info")
	rEffet:FireAllClients("Depot", monde.repaire)
	evenement("depot:" .. genre)
end

-- ---------------------------------------------------------------- bocal

local function compterPrisonniers(): number
	local n = 0
	for _, profil in profils do
		if profil.enBocal then
			n += 1
		end
	end
	return n
end

local function actualiserBocal()
	local invite = monde.modele:FindFirstChild("InviteBocal", true)
	if invite and invite:IsA("ProximityPrompt") then
		invite.Enabled = compterPrisonniers() > 0
	end
end

local function teleporter(joueur: Player, cf: CFrame)
	local perso = joueur.Character
	local racine = racineDe(joueur)
	if perso and racine then
		racine.AssemblyLinearVelocity = Vector3.zero
		perso:PivotTo(cf)
	end
end

local function capturer(joueur: Player)
	local profil = profils[joueur]
	if not profil or profil.enBocal then
		return
	end
	poser(joueur)
	profil.enBocal = true
	profil.tortille = 0
	profil.camoufleJusqua = 0
	teleporter(joueur, monde.bocal)
	actualiserBocal()
	actualiser(joueur)
	rAnnonce:FireAllClients(`Astik a mis {joueur.DisplayName} en bocal !`, "danger")
end

local function liberer(joueur: Player)
	local profil = profils[joueur]
	if profil and profil.enBocal then
		profil.enBocal = false
		teleporter(joueur, monde.sortieBocal)
		actualiserBocal()
		actualiser(joueur)
		rAnnonce:FireAllClients(joueur.DisplayName .. " s'est fait la belle !", "succes")
	end
end

-- ---------------------------------------------------------------- interactions du décor

local actions: { [string]: (Player, ProximityPrompt) -> () } = {
	Prendre = function(joueur, invite)
		local objet = invite:FindFirstAncestorWhichIsA("Model")
		if objet and objet:GetAttribute("Objet") then
			prendre(joueur, objet)
		end
	end,
	Frites = function(joueur, invite)
		local barquette = invite:FindFirstAncestorWhichIsA("Model")
		if barquette then
			barquette:Destroy()
			gagner(joueur, 1)
			evenement("frites")
		end
	end,
	Chateau = function(joueur, invite)
		local chateau = invite:FindFirstAncestorWhichIsA("Model")
		if chateau then
			rEffet:FireAllClients("Sable", chateau:GetPivot().Position)
			chateau:Destroy()
			gagner(joueur, 2)
			evenement("chateau")
		end
	end,
	Cloche = function(_, invite)
		invite.Enabled = false
		local ou = (invite.Parent :: BasePart).Position
		rEffet:FireAllClients("Cloche", ou)
		robot:entendre(Vector3.new(ou.X, 3, ou.Z))
		evenement("cloche")
		task.delay(5, function()
			invite.Enabled = true
		end)
	end,
	Levier = function()
		local porte = monde.porteReserve
		if porte:GetAttribute("Ouverte") then
			return
		end
		porte:SetAttribute("Ouverte", true)
		local ferme = porte.CFrame
		local glisse = TweenInfo.new(0.8, Enum.EasingStyle.Quad)
		TweenService:Create(porte, glisse, { CFrame = ferme * CFrame.new(0, 7.8, 0) }):Play()
		rAnnonce:FireAllClients("La réserve du musée est ouverte pour 15 secondes !", "info")
		task.delay(15, function()
			if porte.Parent then
				TweenService:Create(porte, glisse, { CFrame = ferme }):Play()
				task.wait(1)
				porte:SetAttribute("Ouverte", nil)
			end
		end)
	end,
	Artifice = function(joueur, invite)
		invite.Enabled = false
		local ou = (invite.Parent :: BasePart).Position
		rAnnonce:FireAllClients(joueur.DisplayName .. " a lancé le feu d'artifice !", "info")
		evenement("artifice")
		for i = 1, 8 do
			task.delay(i * 0.6, function()
				rEffet:FireAllClients("Artifice", ou + Vector3.new(math.random(-25, 25), math.random(45, 70), math.random(-20, 20)))
			end)
		end
	end,
	Liberer = function(joueur)
		local profil = profils[joueur]
		if profil and not profil.enBocal then
			for prisonnier, autre in profils do
				if autre.enBocal then
					liberer(prisonnier)
					gagner(joueur, 5)
				end
			end
		end
	end,
}

local function brancher(modele: Model)
	for _, d in modele:GetDescendants() do
		if d:IsA("ProximityPrompt") then
			local action = actions[d:GetAttribute("Action") :: string]
			d.Triggered:Connect(function(joueur)
				local profil = profils[joueur]
				if d.Enabled and profil and not profil.enBocal and phase == "Jeu" then
					action(joueur, d)
				end
			end)
		end
	end
end

-- ---------------------------------------------------------------- pouvoirs

local function tacher(cible: Instance)
	for _, p in cible:GetDescendants() do
		if p:IsA("BasePart") then
			p.Color = ENCRE
		elseif p:IsA("TextLabel") then
			p.Text = "SPLOTCH"
			p.TextColor3 = Color3.fromRGB(143, 219, 168)
		end
	end
end

rEncre.OnServerEvent:Connect(function(joueur: Player, vise: unknown)
	local profil, racine = profils[joueur], racineDe(joueur)
	if typeof(vise) ~= "Vector3" or not (vise.Magnitude < 1e5) then -- refuse aussi NaN
		return
	end
	if not profil or not racine or profil.enBocal or phase ~= "Jeu" or heure() < profil.encrePrete then
		return
	end
	local depart = racine.Position + Vector3.new(0, 1, 0)
	local ecart = vise - depart
	if ecart.Magnitude < 0.5 then
		return
	end
	profil.encrePrete = heure() + C.ENCRE_RECHARGE
	profil.camoufleJusqua = 0
	actualiser(joueur)

	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { joueur.Character :: any }
	params.IgnoreWater = true
	-- Sphère : tir un peu généreux, agréable au doigt et à la manette.
	local touche = workspace:Spherecast(depart, 0.8, ecart.Unit * C.ENCRE_PORTEE, params)
	local arrivee = if touche then touche.Position else depart + ecart.Unit * C.ENCRE_PORTEE
	local duree = (arrivee - depart).Magnitude / 110

	local goutte = Formes.boule(workspace, "Encre", 1.3, depart.X, depart.Y, depart.Z, ENCRE)
	goutte.CanCollide, goutte.CanQuery = false, false
	TweenService:Create(goutte, TweenInfo.new(duree, Enum.EasingStyle.Linear), { Position = arrivee }):Play()
	task.delay(duree, function()
		goutte:Destroy()
		rEffet:FireAllClients("Splotch", arrivee)
		if not touche then
			return
		end
		local cible: Instance? = touche.Instance
		while cible and cible ~= workspace do
			if robot and cible == robot.modele then
				if robot.etat ~= "Etourdi" then
					robot:etourdir()
					gagner(joueur, 3)
					evenement("encre:robot")
				end
				return
			end
			local genre = cible:GetAttribute("Encrable")
			if genre then
				cible:SetAttribute("Encrable", nil)
				tacher(cible)
				cible:SetAttribute("Teinte", ENCRE)
				cible:SetAttribute("Encre", true)
				gagner(joueur, 2)
				evenement("encre:" .. genre :: string)
				return
			end
			cible = cible.Parent
		end
	end)
end)

rCamouflage.OnServerEvent:Connect(function(joueur: Player)
	local profil = profils[joueur]
	if not profil or profil.enBocal or phase ~= "Jeu" then
		return
	end
	local t = heure()
	if t < profil.camoufleJusqua then
		profil.camoufleJusqua = 0
	elseif t >= profil.camouflagePret then
		poser(joueur)
		profil.camoufleJusqua = t + C.CAMOUFLAGE_DUREE
		profil.camouflagePret = t + C.CAMOUFLAGE_DUREE + C.CAMOUFLAGE_RECHARGE
	end
	actualiser(joueur)
end)

rPoser.OnServerEvent:Connect(poser)

rSprint.OnServerEvent:Connect(function(joueur: Player, actif: unknown)
	local profil = profils[joueur]
	if profil then
		profil.sprint = actif == true
		actualiser(joueur)
	end
end)

rTortiller.OnServerEvent:Connect(function(joueur: Player)
	local profil = profils[joueur]
	local t = os.clock()
	if profil and profil.enBocal and t - profil.tortilleLe > 0.08 then
		profil.tortilleLe = t
		profil.tortille += 1
		joueur:SetAttribute("Tortille", profil.tortille / C.TORTILLEMENTS)
		if profil.tortille >= C.TORTILLEMENTS then
			liberer(joueur)
		end
	end
end)

rBoutique.OnServerEvent:Connect(function(joueur: Player, id: unknown)
	local profil = profils[joueur]
	if not profil or type(id) ~= "string" then
		return
	end
	local teinte = teinteDe(id)
	if teinte.id ~= id then
		return
	end
	if not profil.possede[id] then
		if profil.perles < teinte.prix then
			rAnnonce:FireClient(joueur, "Pas assez de perles !", "danger")
			return
		end
		profil.perles -= teinte.prix
		profil.possede[id] = true
	end
	profil.teinte = id
	actualiser(joueur)
end)

-- ---------------------------------------------------------------- sauvegarde

local magasin: DataStore? = nil
do
	local ok, resultat = pcall(function()
		return DataStoreService:GetDataStore("Poulpagaille_v1")
	end)
	if ok then
		magasin = resultat
	else
		warn("Sauvegarde désactivée (publie le jeu et active l'accès aux API dans Studio) :", resultat)
	end
end

local function charger(joueur: Player): Profil
	local profil: Profil = {
		perles = 0,
		possede = { [Config.Teintes[1].id] = true },
		teinte = Config.Teintes[1].id,
		charge = false,
		porte = nil,
		sprint = false,
		camoufleJusqua = 0,
		camouflagePret = 0,
		encrePrete = 0,
		enBocal = false,
		tortille = 0,
		tortilleLe = 0,
	}
	if magasin then
		local store = magasin
		local ok, donnees = pcall(function()
			return store:GetAsync("joueur_" .. joueur.UserId)
		end)
		profil.charge = ok
		if ok and type(donnees) == "table" then
			profil.perles = tonumber(donnees.perles) or 0
			profil.teinte = donnees.teinte or profil.teinte
			for _, id in donnees.possede or {} do
				profil.possede[id] = true
			end
		elseif not ok then
			warn("Chargement impossible :", donnees)
		end
	end
	return profil
end

local function sauvegarder(joueur: Player, profil: Profil)
	if not magasin or not profil.charge then
		return
	end
	local store = magasin
	local possede = {}
	for id in profil.possede do
		table.insert(possede, id)
	end
	local ok, erreur = pcall(function()
		store:SetAsync("joueur_" .. joueur.UserId, { perles = profil.perles, teinte = profil.teinte, possede = possede })
	end)
	if not ok then
		warn("Sauvegarde impossible :", erreur)
	end
end

-- ---------------------------------------------------------------- joueurs

local prochaineApparition = 0
local function placer(joueur: Player)
	prochaineApparition = prochaineApparition % #monde.apparitions + 1
	teleporter(joueur, monde.apparitions[prochaineApparition])
end

local function apparaitre(joueur: Player)
	if joueur.Parent ~= Players then
		return
	end
	joueur:LoadCharacter()
	local perso = joueur.Character
	local humanoide = perso and perso:FindFirstChildOfClass("Humanoid")
	if not perso or not humanoide then
		return
	end
	local profil = profils[joueur]
	if profil and profil.enBocal then
		teleporter(joueur, monde.bocal)
	else
		placer(joueur)
	end
	actualiser(joueur)
	humanoide.Died:Once(function()
		poser(joueur)
		task.wait(3)
		if joueur.Character == perso then
			apparaitre(joueur)
		end
	end)
end

local function arriver(joueur: Player)
	if profils[joueur] then
		return
	end
	local profil = charger(joueur)
	if joueur.Parent ~= Players or profils[joueur] then
		return
	end
	profils[joueur] = profil
	apparaitre(joueur)
	envoyerEtat(joueur)
end

Players.PlayerRemoving:Connect(function(joueur)
	local profil = profils[joueur]
	if profil then
		poser(joueur)
		profils[joueur] = nil
		actualiserBocal()
		sauvegarder(joueur, profil)
	end
end)

game:BindToClose(function()
	local restants = 0
	for joueur, profil in profils do
		restants += 1
		task.spawn(function()
			sauvegarder(joueur, profil)
			restants -= 1
		end)
	end
	local limite = os.clock() + 20
	while restants > 0 and os.clock() < limite do
		task.wait(0.1)
	end
end)

-- ---------------------------------------------------------------- manches

local function preparerManche()
	for joueur, profil in profils do
		profil.porte = nil
		profil.enBocal = false
		profil.camoufleJusqua = 0
	end
	if monde then
		-- Les objets portés sont soudés aux joueurs mais restent rangés dans le monde.
		monde.modele:Destroy()
		robot:detruire()
	end
	monde = Monde.construire()
	monde.modele.Parent = workspace
	brancher(monde.modele)
	robot = Robot.nouveau(monde.robot, monde.patrouille, monde.repaire)

	missions = Missions.tirer(C.MISSIONS_PAR_MANCHE, function(n)
		return math.random(1, n)
	end)
	missionsReussies = false
	finA = heure() + C.DUREE_MANCHE
	phase = "Jeu"
	for joueur in profils do
		placer(joueur)
		actualiser(joueur)
	end
	envoyerEtat()
end

local function tic(camoufles: { [Player]: boolean })
	local cibles: { Robot.Cible } = {}
	for joueur, profil in profils do
		local racine = racineDe(joueur)
		local camoufle = estCamoufle(profil)
		if camoufles[joueur] ~= camoufle then
			camoufles[joueur] = camoufle
			actualiser(joueur) -- fin du camouflage
		end
		if racine and not profil.enBocal then
			local ecart = racine.Position - monde.repaire
			if profil.porte and Vector3.new(ecart.X, 0, ecart.Z).Magnitude < C.RAYON_REPAIRE - 3 then
				deposer(joueur, profil)
			end
			table.insert(cibles, {
				cle = joueur,
				racine = racine,
				bruyant = profil.sprint and racine.AssemblyLinearVelocity.Magnitude > 18,
				camoufle = camoufle,
			})
		end
	end
	local attrape = robot:penser(cibles)
	if attrape then
		capturer(attrape.cle)
	end
end

local function boucle()
	while true do
		preparerManche()
		local camoufles: { [Player]: boolean } = {}
		while heure() < finA and not Missions.toutesFinies(missions) do
			local ok, erreur = pcall(tic :: any, camoufles)
			if not ok then
				warn("Erreur de jeu :", erreur)
			end
			task.wait(0.15)
		end
		missionsReussies = Missions.toutesFinies(missions)
		phase = "Fin"
		finA = heure() + C.PAUSE_ENTRE_MANCHES
		robot.humanoide:MoveTo(robot.racine.Position)
		for joueur, profil in profils do
			if missionsReussies then
				gagner(joueur, C.BONUS_VICTOIRE)
			end
			task.spawn(sauvegarder, joueur, profil)
		end
		envoyerEtat()
		task.wait(C.PAUSE_ENTRE_MANCHES)
	end
end

-- La carte visible dans Studio n'est qu'un aperçu : on la reconstruit à chaque manche.
local apercu = workspace:FindFirstChild("Apercu")
if apercu then
	apercu:Destroy()
end
-- Modèles importés avec l'importateur 3D de Studio : on les range pour le client.
for _, i in workspace:GetChildren() do
	if string.lower(string.sub(i.Name, 1, 7)) == "modeles" then
		i.Name = "ModelesImportes"
		i.Parent = ReplicatedStorage
	end
end
Monde.ambiance()
task.spawn(boucle)
Players.PlayerAdded:Connect(arriver)
for _, joueur in Players:GetPlayers() do
	task.spawn(arriver, joueur)
end
