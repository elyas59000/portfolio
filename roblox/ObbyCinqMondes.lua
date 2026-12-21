--[[
╔══════════════════════════════════════════════════════════════════════╗
║            OBBY DES 5 MONDES — Script unique (ServerScriptService)   ║
╠══════════════════════════════════════════════════════════════════════╣
║  Tout est généré par code au lancement :                             ║
║   • Lobby flottant + 5 portails + boutique + panneau d'aide          ║
║   • 5 mondes (Prairie, Désert, Glace, Volcan, Ciel/Espace)           ║
║     de 16 niveaux chacun (15 niveaux + 1 niveau final spécial)       ║
║   • Obstacles : sauts, plateformes mobiles / rotatives / qui tombent ║
║     / qui disparaissent, trampolines, tapis roulants, lasers, pics,  ║
║     murs mobiles, sol glissant, geysers de lave                      ║
║   • Checkpoints, pièces, leaderboard, sauvegarde DataStore           ║
║   • Éclairage Future, Bloom, Atmosphere, particules                  ║
║   • Anti-triche basique (vitesse, téléportation, checkpoints)        ║
║                                                                      ║
║  Commande chat : /lobby  → revenir au lobby                          ║
╚══════════════════════════════════════════════════════════════════════╝
]]

--==========================================================================
-- PARTIE 1/6 : SERVICES, CONFIGURATION ET THÈMES DES MONDES
--==========================================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local TextChatService = game:GetService("TextChatService")
local StarterPlayer = game:GetService("StarterPlayer")

-- Réglages généraux (tu peux les modifier)
local CONFIG = {
	NOM_DATASTORE = "ObbyCinqMondes_v1", -- change le nom pour remettre toutes les sauvegardes à zéro
	NIVEAUX = 16, -- 15 niveaux + 1 niveau final
	SAUVEGARDE_AUTO = 120, -- secondes entre deux sauvegardes automatiques
	DEBLOQUER_TOUT_EN_STUDIO = true, -- dans Studio, tous les mondes sont ouverts (pratique pour tester)
	SUPPRIMER_BASEPLATE = true, -- supprime la Baseplate grise et le SpawnLocation du modèle de base
	TEMPS_REAPPARITION = 2, -- secondes avant de réapparaître après une mort
	VITESSE_MARCHE = 16,
	PUISSANCE_SAUT = 50,
	VITESSE_MAX = 75, -- anti-triche : vitesse horizontale max tolérée (studs/s)
	MONTEE_MAX = 120, -- anti-triche : vitesse de montée max tolérée (studs/s)
	LOBBY_Y = 100, -- hauteur du lobby
	MONDE_Y = 120, -- hauteur des 4 premiers mondes
	CIEL_Y = 300, -- hauteur du monde Ciel/Espace
	ESPACEMENT = 360, -- distance entre deux mondes (axe X)
	Z_DEPART = 260, -- les mondes commencent à Z = 260 et avancent vers +Z
	RECOMPENSE_MONDE = 100, -- pièces gagnées en finissant un monde (x numéro du monde)
	VALEUR_PIECE = 5, -- valeur d'une pièce ramassée
	GRAVITE_ESPACE = 0.4, -- part de la gravité annulée dans le monde Ciel/Espace (0.4 = 40 % plus léger)
}
local EST_STUDIO = RunService:IsStudio()

-- Raccourci couleur
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- Thèmes des 5 mondes : couleurs harmonieuses, matériaux, obstacles, particules
local MONDES = {
	{
		nom = "Prairie",
		emoji = "🌿",
		difficulte = "Facile",
		sol = rgb(112, 200, 82),
		sol2 = rgb(158, 224, 102),
		matSol = Enum.Material.Grass,
		matSol2 = Enum.Material.Grass,
		bord = rgb(133, 92, 60),
		matBord = Enum.Material.Ground,
		accent = rgb(255, 208, 72),
		danger = rgb(240, 72, 96),
		tapis = rgb(255, 150, 90),
		fond = rgb(70, 170, 235), -- eau
		matFond = Enum.Material.Glass,
		transFond = 0.15,
		particule = {
			couleur = rgb(255, 190, 225),
			taille = 0.45,
			rate = 6,
			vitesse = 3,
			accel = Vector3.new(2, -1.5, 0),
			direction = Enum.NormalId.Bottom,
			lumiere = 0.2,
			duree = 10,
			hauteur = 45,
		},
		obstacles = { "sauts", "trampoline", "mobile", "tapis", "tombantes", "pics", "rotative", "disparaissantes", "murs", "lasers" },
	},
	{
		nom = "Désert",
		emoji = "🏜️",
		difficulte = "Moyen",
		sol = rgb(238, 204, 140),
		sol2 = rgb(226, 182, 112),
		matSol = Enum.Material.Sand,
		matSol2 = Enum.Material.Sandstone,
		bord = rgb(196, 124, 72),
		matBord = Enum.Material.Sandstone,
		accent = rgb(64, 196, 204),
		danger = rgb(214, 56, 56),
		tapis = rgb(176, 104, 64),
		fond = rgb(214, 168, 98), -- sables mouvants
		matFond = Enum.Material.Sand,
		transFond = 0,
		particule = {
			couleur = rgb(240, 210, 150),
			taille = 0.35,
			rate = 10,
			vitesse = 6,
			accel = Vector3.new(10, 0, 0),
			direction = Enum.NormalId.Top,
			lumiere = 0,
			duree = 6,
			hauteur = 4,
		},
		obstacles = { "sauts", "tapis", "pics", "tombantes", "murs", "mobile", "rotative", "lasers", "disparaissantes", "trampoline" },
	},
	{
		nom = "Glace",
		emoji = "❄️",
		difficulte = "Difficile",
		sol = rgb(176, 224, 252),
		sol2 = rgb(232, 246, 255),
		matSol = Enum.Material.Glacier,
		matSol2 = Enum.Material.Snow,
		bord = rgb(84, 144, 214),
		matBord = Enum.Material.Ice,
		accent = rgb(120, 232, 255),
		danger = rgb(255, 84, 168),
		tapis = rgb(110, 120, 230),
		fond = rgb(44, 124, 204), -- eau glacée
		matFond = Enum.Material.Glass,
		transFond = 0.25,
		particule = {
			couleur = rgb(255, 255, 255),
			taille = 0.4,
			rate = 28,
			vitesse = 4,
			accel = Vector3.new(1, -2, 0),
			direction = Enum.NormalId.Bottom,
			lumiere = 0.3,
			duree = 10,
			hauteur = 45,
		},
		obstacles = { "glisse", "sauts", "mobile", "glisse", "tombantes", "rotative", "disparaissantes", "pics", "lasers", "murs" },
	},
	{
		nom = "Volcan",
		emoji = "🌋",
		difficulte = "Expert",
		sol = rgb(74, 46, 50),
		sol2 = rgb(96, 52, 44),
		matSol = Enum.Material.Basalt,
		matSol2 = Enum.Material.Basalt,
		bord = rgb(255, 112, 34),
		matBord = Enum.Material.CrackedLava,
		accent = rgb(255, 176, 48),
		danger = rgb(255, 72, 24),
		tapis = rgb(150, 60, 40),
		fond = rgb(210, 66, 12), -- lave
		matFond = Enum.Material.Neon,
		transFond = 0,
		particule = {
			couleur = rgb(255, 140, 40),
			taille = 0.35,
			rate = 14,
			vitesse = 8,
			accel = Vector3.new(0, 3, 0),
			direction = Enum.NormalId.Top,
			lumiere = 1,
			duree = 7,
			hauteur = -38,
		},
		obstacles = { "lave", "sauts", "tombantes", "murs", "lave", "rotative", "lasers", "pics", "mobile", "disparaissantes" },
	},
	{
		nom = "Ciel & Espace",
		emoji = "🚀",
		difficulte = "Légendaire",
		sol = rgb(246, 240, 255),
		sol2 = rgb(204, 184, 255),
		matSol = Enum.Material.SmoothPlastic,
		matSol2 = Enum.Material.SmoothPlastic,
		bord = rgb(118, 74, 214),
		matBord = Enum.Material.Neon,
		accent = rgb(100, 240, 255),
		danger = rgb(255, 70, 200),
		tapis = rgb(90, 80, 200),
		fond = nil, -- pas de sol : c'est le vide spatial
		particule = {
			couleur = rgb(255, 255, 255),
			taille = 0.5,
			rate = 14,
			vitesse = 0,
			accel = Vector3.zero,
			direction = Enum.NormalId.Top,
			lumiere = 1,
			duree = 3,
			hauteur = 0,
			volume = true,
		},
		obstacles = { "disparaissantes", "trampoline", "mobile", "lasers", "rotative", "sauts", "murs", "tombantes", "tapis", "pics" },
	},
}

-- Objets de la boutique (achetés avec les pièces, gardés pour toujours)
local BOUTIQUE = {
	{ id = "trainee", nom = "Traînée arc-en-ciel", desc = "Une traînée colorée", prix = 150, couleur = rgb(255, 120, 200) },
	{ id = "vitesse", nom = "Bottes de vitesse", desc = "Vitesse +30 %", prix = 300, couleur = rgb(80, 200, 255) },
	{ id = "aura", nom = "Aura étoilée", desc = "Des étincelles autour de toi", prix = 400, couleur = rgb(255, 222, 90) },
	{ id = "saut", nom = "Ressorts magiques", desc = "Saut +15 %", prix = 600, couleur = rgb(120, 255, 140) },
	{ id = "doublePieces", nom = "Pièces x2", desc = "Double toutes tes pièces", prix = 1000, couleur = rgb(255, 170, 40) },
}

-- Tables globales du jeu
local mobiles = {} -- objets qui oscillent (plateformes, murs, geysers)
local rotateurs = {} -- objets qui tournent (disques, barres)
local clignotants = {} -- plateformes qui disparaissent + lasers
local piecesAnim = {} -- pièces à ramasser
local checkpoints = {} -- checkpoints[monde][niveau] = CFrame d'apparition
local yMort = {} -- hauteur sous laquelle on meurt (vide) pour chaque monde
local mondesActifs = {} -- mondes où il y a au moins un joueur (on n'anime que ceux-là)
local mondePret = {} -- true quand un monde a fini d'être généré
local donnees = {} -- données sauvegardées de chaque joueur
local etat = {} -- état temporaire de chaque joueur (monde actuel, anti-triche, HUD...)
local LOBBY_SPAWN = CFrame.new(0, CONFIG.LOBBY_Y + 4, 6)

--==========================================================================
-- PARTIE 2/6 : OUTILS DE CONSTRUCTION, ÉCLAIRAGE ET INTERFACE
--==========================================================================
local racine = Instance.new("Folder")
racine.Name = "ObbyCinqMondes"
racine.Parent = workspace

local function lerp(a, b, t)
	return a + (b - a) * t
end

-- Crée une part ancrée et lisse
local function bloc(parent, taille, cf, couleur, materiau, forme)
	local p = Instance.new("Part")
	if forme then
		p.Shape = forme
	end
	p.Anchored = true
	p.Size = taille
	p.CFrame = cf
	p.Color = couleur
	p.Material = materiau or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Boule
local function boule(parent, diametre, pos, couleur, materiau)
	return bloc(parent, Vector3.new(diametre, diametre, diametre), CFrame.new(pos), couleur, materiau, Enum.PartType.Ball)
end

-- Cylindre vertical (l'axe d'un cylindre Roblox est X : on le tourne de 90°)
local function cylindre(parent, diametre, hauteur, pos, couleur, materiau)
	return bloc(
		parent,
		Vector3.new(hauteur, diametre, diametre),
		CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)),
		couleur,
		materiau,
		Enum.PartType.Cylinder
	)
end

-- Rend une part purement décorative (pas de collision, plus léger pour le mobile)
local function decor(p)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	return p
end

-- Courbes pour les particules
local function seq(a, b)
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end

-- Crée un ParticleEmitter avec une table de propriétés
local function emetteur(parent, props)
	local pe = Instance.new("ParticleEmitter")
	for nom, valeur in pairs(props) do
		pe[nom] = valeur
	end
	pe.Parent = parent
	return pe
end

-- Texte flottant au-dessus d'une part
local function etiquette(adornee, texte, couleur, largeur, hauteur, decalageY, distanceMax)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(largeur, hauteur) -- en studs
	bb.StudsOffset = Vector3.new(0, decalageY or 0, 0)
	bb.MaxDistance = distanceMax or 140
	bb.LightInfluence = 0
	bb.Adornee = adornee
	local tl = Instance.new("TextLabel")
	tl.BackgroundTransparency = 1
	tl.Size = UDim2.fromScale(1, 1)
	tl.Font = Enum.Font.FredokaOne
	tl.TextScaled = true
	tl.Text = texte
	tl.TextColor3 = couleur or Color3.new(1, 1, 1)
	local contour = Instance.new("UIStroke")
	contour.Thickness = 2
	contour.Color = rgb(40, 24, 70)
	contour.Parent = tl
	tl.Parent = bb
	bb.Parent = adornee
	return bb, tl
end

-- Éclairage "Future" + effets visuels
local function configurerEclairage()
	local ok = pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)
	if not ok then
		warn("[Obby] Mets Lighting > Technology sur 'Future' dans Studio (non modifiable par script).")
	end
	-- On enlève les anciens effets pour éviter les doublons
	for _, enfant in ipairs(Lighting:GetChildren()) do
		if enfant:IsA("PostEffect") or enfant:IsA("Atmosphere") or enfant:IsA("Sky") then
			enfant:Destroy()
		end
	end
	Lighting.ClockTime = 15.2
	Lighting.GeographicLatitude = 30
	Lighting.Brightness = 3
	Lighting.Ambient = rgb(92, 82, 120)
	Lighting.OutdoorAmbient = rgb(150, 140, 176)
	Lighting.ColorShift_Top = rgb(255, 232, 200)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.25
	Lighting.ExposureCompensation = 0.1

	local ciel = Instance.new("Sky")
	ciel.StarCount = 3000
	ciel.SunAngularSize = 14
	ciel.MoonAngularSize = 9
	ciel.CelestialBodiesShown = true
	ciel.Parent = Lighting

	local atmo = Instance.new("Atmosphere")
	atmo.Density = 0.28
	atmo.Offset = 0.2
	atmo.Color = rgb(206, 214, 255)
	atmo.Decay = rgb(128, 140, 214)
	atmo.Glare = 0.4
	atmo.Haze = 1.2
	atmo.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.7
	bloom.Size = 30
	bloom.Threshold = 1.25
	bloom.Parent = Lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.15
	cc.Contrast = 0.08
	cc.Brightness = 0.02
	cc.TintColor = rgb(255, 250, 246)
	cc.Parent = Lighting

	local rayons = Instance.new("SunRaysEffect")
	rayons.Intensity = 0.06
	rayons.Spread = 0.6
	rayons.Parent = Lighting

	-- Nuages dynamiques
	local nuages = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	nuages.Cover = 0.55
	nuages.Density = 0.6
	nuages.Color = rgb(255, 250, 255)
	nuages.Parent = workspace.Terrain
end

-- Interface (HUD) créée par le serveur dans le PlayerGui du joueur
local function creerHUD(joueur)
	local pg = joueur:WaitForChild("PlayerGui", 15)
	local e = etat[joueur]
	if not pg or not e then
		return
	end
	local ancien = pg:FindFirstChild("HUD_Obby")
	if ancien then
		ancien:Destroy()
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "HUD_Obby"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	-- Barre du haut (monde, niveau, pièces, morts)
	local cadre = Instance.new("Frame")
	cadre.AnchorPoint = Vector2.new(0.5, 0)
	cadre.Position = UDim2.new(0.5, 0, 0, 6)
	cadre.Size = UDim2.new(0.55, 0, 0, 44)
	cadre.BackgroundColor3 = rgb(44, 26, 86)
	cadre.BackgroundTransparency = 0.2
	cadre.Parent = gui
	local coin = Instance.new("UICorner")
	coin.CornerRadius = UDim.new(0, 14)
	coin.Parent = cadre
	local contour = Instance.new("UIStroke")
	contour.Color = rgb(255, 210, 90)
	contour.Thickness = 2
	contour.Parent = cadre
	local limite = Instance.new("UISizeConstraint")
	limite.MinSize = Vector2.new(270, 36)
	limite.MaxSize = Vector2.new(640, 52)
	limite.Parent = cadre

	local info = Instance.new("TextLabel")
	info.BackgroundTransparency = 1
	info.Position = UDim2.new(0, 10, 0, 5)
	info.Size = UDim2.new(1, -20, 1, -10)
	info.Font = Enum.Font.FredokaOne
	info.TextScaled = true
	info.TextColor3 = Color3.new(1, 1, 1)
	info.Text = "Chargement..."
	info.Parent = cadre

	-- Message de notification (checkpoint, achat, etc.)
	local notif = Instance.new("TextLabel")
	notif.AnchorPoint = Vector2.new(0.5, 0)
	notif.Position = UDim2.new(0.5, 0, 0, 60)
	notif.Size = UDim2.new(0.8, 0, 0, 42)
	notif.BackgroundTransparency = 1
	notif.Font = Enum.Font.FredokaOne
	notif.TextScaled = true
	notif.TextColor3 = rgb(255, 240, 150)
	notif.Visible = false
	local tailleMax = Instance.new("UITextSizeConstraint")
	tailleMax.MaxTextSize = 34
	tailleMax.Parent = notif
	local contourTexte = Instance.new("UIStroke")
	contourTexte.Thickness = 2.5
	contourTexte.Color = rgb(40, 20, 70)
	contourTexte.Parent = notif
	notif.Parent = gui

	gui.Parent = pg
	e.hudInfo = info
	e.hudNotif = notif
	e.jetonNotif = 0
end

-- Affiche un message temporaire à un joueur
local function notifier(joueur, texte, couleur, duree)
	local e = etat[joueur]
	if not e or not e.hudNotif then
		return
	end
	e.jetonNotif += 1
	local jeton = e.jetonNotif
	e.hudNotif.Text = texte
	e.hudNotif.TextColor3 = couleur or rgb(255, 240, 150)
	e.hudNotif.Visible = true
	task.delay(duree or 3, function()
		if e.jetonNotif == jeton and e.hudNotif then
			e.hudNotif.Visible = false
		end
	end)
end

-- Met à jour la barre du haut
local function majHUD(joueur)
	local e, d = etat[joueur], donnees[joueur]
	if not e or not e.hudInfo or not d then
		return
	end
	local lieu
	if e.monde > 0 then
		local th = MONDES[e.monde]
		lieu = string.format("%s %s • Niveau %d/%d", th.emoji, th.nom, d.cp[e.monde], CONFIG.NIVEAUX)
	else
		lieu = "🏠 Lobby"
	end
	e.hudInfo.Text = string.format("%s    🪙 %d    💀 %d", lieu, d.pieces, d.morts)
end

--==========================================================================
-- PARTIE 3/6 : DONNÉES, SAUVEGARDE, ACTIONS DU JEU
--==========================================================================
-- DataStore (protégé par pcall : si l'accès API est désactivé, le jeu marche quand même)
local magasin = nil
do
	local ok, resultat = pcall(function()
		return DataStoreService:GetDataStore(CONFIG.NOM_DATASTORE)
	end)
	if ok then
		magasin = resultat
	else
		warn("[Obby] DataStore indisponible (active 'Enable Studio Access to API Services') : " .. tostring(resultat))
	end
end

local function donneesParDefaut()
	return {
		pieces = 0,
		morts = 0,
		progres = { 0, 0, 0, 0, 0 }, -- meilleur niveau atteint dans chaque monde
		cp = { 1, 1, 1, 1, 1 }, -- checkpoint actuel dans chaque monde
		completes = { false, false, false, false, false },
		objets = {}, -- objets achetés
		chargementOK = true,
		derniereSauvegarde = 0,
	}
end

-- Charge les données d'un joueur (3 essais)
local function chargerDonnees(joueur)
	local d = donneesParDefaut()
	if not magasin then
		d.chargementOK = false -- pas de DataStore : on joue sans sauvegarder
		return d
	end
	local cle = "Joueur_" .. joueur.UserId
	local ok, resultat
	for _ = 1, 3 do
		ok, resultat = pcall(function()
			return magasin:GetAsync(cle)
		end)
		if ok then
			break
		end
		task.wait(1.5)
	end
	if not ok then
		warn("[Obby] Échec du chargement pour " .. joueur.Name .. " : " .. tostring(resultat))
		d.chargementOK = false -- on ne sauvegardera pas pour ne pas écraser ses vraies données
		return d
	end
	if type(resultat) == "table" then
		d.pieces = math.max(0, math.floor(tonumber(resultat.pieces) or 0))
		d.morts = math.max(0, math.floor(tonumber(resultat.morts) or 0))
		for w = 1, #MONDES do
			local p = type(resultat.progres) == "table" and tonumber(resultat.progres[w]) or 0
			local c = type(resultat.cp) == "table" and tonumber(resultat.cp[w]) or 1
			d.progres[w] = math.clamp(math.floor(p or 0), 0, CONFIG.NIVEAUX)
			d.cp[w] = math.clamp(math.floor(c or 1), 1, CONFIG.NIVEAUX)
			d.completes[w] = type(resultat.completes) == "table" and resultat.completes[w] == true
		end
		if type(resultat.objets) == "table" then
			for _, objet in ipairs(BOUTIQUE) do
				if resultat.objets[objet.id] == true then
					d.objets[objet.id] = true
				end
			end
		end
	end
	return d
end

-- Sauvegarde (avec limite de fréquence et 3 essais)
local function sauvegarder(joueur, force)
	local d = donnees[joueur]
	if not magasin or not d or not d.chargementOK then
		return
	end
	if not force and os.clock() - d.derniereSauvegarde < 7 then
		return
	end
	d.derniereSauvegarde = os.clock()
	local copie = {
		pieces = d.pieces,
		morts = d.morts,
		progres = table.clone(d.progres),
		cp = table.clone(d.cp),
		completes = table.clone(d.completes),
		objets = table.clone(d.objets),
	}
	local cle = "Joueur_" .. joueur.UserId
	for essai = 1, 3 do
		local ok, err = pcall(function()
			magasin:UpdateAsync(cle, function()
				return copie
			end)
		end)
		if ok then
			return
		end
		warn(string.format("[Obby] Sauvegarde ratée (%d/3) pour %s : %s", essai, joueur.Name, tostring(err)))
		task.wait(2)
	end
end

-- Leaderboard : Stage, Morts, Pièces
local function calculerStage(d)
	local total = 0
	for w = 1, #MONDES do
		total += d.progres[w]
	end
	return total
end

local function creerLeaderstats(joueur, d)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local stage = Instance.new("IntValue")
	stage.Name = "Stage"
	stage.Value = calculerStage(d)
	stage.Parent = ls
	local morts = Instance.new("IntValue")
	morts.Name = "Morts"
	morts.Value = d.morts
	morts.Parent = ls
	local pieces = Instance.new("IntValue")
	pieces.Name = "Pièces"
	pieces.Value = d.pieces
	pieces.Parent = ls
	ls.Parent = joueur
end

local function majStats(joueur)
	local d = donnees[joueur]
	local ls = joueur:FindFirstChild("leaderstats")
	if not d or not ls then
		return
	end
	ls.Stage.Value = calculerStage(d)
	ls.Morts.Value = d.morts
	ls["Pièces"].Value = d.pieces
	majHUD(joueur)
end

-- Applique les objets achetés au personnage
local function appliquerObjets(joueur)
	local d = donnees[joueur]
	local perso = joueur.Character
	local hum = perso and perso:FindFirstChildOfClass("Humanoid")
	local hrp = perso and perso:FindFirstChild("HumanoidRootPart")
	if not d or not hum or not hrp then
		return
	end
	hum.UseJumpPower = true
	hum.WalkSpeed = d.objets.vitesse and 21 or CONFIG.VITESSE_MARCHE
	hum.JumpPower = d.objets.saut and 57 or CONFIG.PUISSANCE_SAUT

	if d.objets.trainee and not hrp:FindFirstChild("TraineeObby") then
		local a0 = Instance.new("Attachment")
		a0.Name = "TraineeHaut"
		a0.Position = Vector3.new(0, 0.9, 0)
		a0.Parent = hrp
		local a1 = Instance.new("Attachment")
		a1.Name = "TraineeBas"
		a1.Position = Vector3.new(0, -0.9, 0)
		a1.Parent = hrp
		local trainee = Instance.new("Trail")
		trainee.Name = "TraineeObby"
		trainee.Attachment0 = a0
		trainee.Attachment1 = a1
		trainee.Lifetime = 0.5
		trainee.LightEmission = 0.6
		trainee.Transparency = seq(0.1, 1)
		trainee.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb(255, 80, 120)),
			ColorSequenceKeypoint.new(0.25, rgb(255, 200, 60)),
			ColorSequenceKeypoint.new(0.5, rgb(100, 255, 120)),
			ColorSequenceKeypoint.new(0.75, rgb(80, 180, 255)),
			ColorSequenceKeypoint.new(1, rgb(200, 100, 255)),
		})
		trainee.Parent = hrp
	end

	if d.objets.aura and not hrp:FindFirstChild("AuraObby") then
		local pe = emetteur(hrp, {
			Rate = 10,
			Lifetime = NumberRange.new(0.8, 1.4),
			Speed = NumberRange.new(1, 2),
			SpreadAngle = Vector2.new(180, 180),
			Size = seq(0.35, 0),
			LightEmission = 1,
			Color = ColorSequence.new(rgb(255, 222, 90), rgb(255, 140, 220)),
		})
		pe.Name = "AuraObby"
	end
end

-- Gravité réduite dans le monde Ciel/Espace (force vers le haut sur le joueur)
local function appliquerGravite(joueur)
	local e = etat[joueur]
	local perso = joueur.Character
	local hrp = perso and perso:FindFirstChild("HumanoidRootPart")
	if not e or not hrp then
		return
	end
	local force = hrp:FindFirstChild("GraviteEspace")
	if e.monde == 5 then
		if not force then
			local att = hrp:FindFirstChild("RootAttachment")
			if not att then
				att = Instance.new("Attachment")
				att.Name = "RootAttachment"
				att.Parent = hrp
			end
			local vf = Instance.new("VectorForce")
			vf.Name = "GraviteEspace"
			vf.Attachment0 = att
			vf.RelativeTo = Enum.ActuatorRelativeTo.World
			vf.ApplyAtCenterOfMass = true
			vf.Force = Vector3.new(0, hrp.AssemblyMass * workspace.Gravity * CONFIG.GRAVITE_ESPACE, 0)
			vf.Parent = hrp
		end
	elseif force then
		force:Destroy()
	end
end

-- Téléporte un joueur (et prévient l'anti-triche)
local function teleporter(joueur, cf)
	local perso = joueur.Character
	if not perso or not perso:FindFirstChild("HumanoidRootPart") then
		return
	end
	local e = etat[joueur]
	if e then
		e.grace = os.clock() + 1.5
		e.dernierePos = nil
	end
	perso:PivotTo(cf)
end

-- Position du checkpoint actuel du joueur
local function cfCheckpoint(joueur)
	local e, d = etat[joueur], donnees[joueur]
	if e and d and e.monde > 0 and checkpoints[e.monde] then
		return checkpoints[e.monde][d.cp[e.monde]] or checkpoints[e.monde][1]
	end
	return LOBBY_SPAWN
end

local function estDebloque(d, w)
	if w == 1 or d.completes[w - 1] then
		return true
	end
	return EST_STUDIO and CONFIG.DEBLOQUER_TOUT_EN_STUDIO
end

-- Entrer dans un monde via un portail
local function entrerMonde(joueur, w)
	local d, e = donnees[joueur], etat[joueur]
	if not d or not e then
		return
	end
	if not mondePret[w] then
		notifier(joueur, "⏳ " .. MONDES[w].nom .. " est en construction, réessaie dans quelques secondes", rgb(255, 220, 140))
		return
	end
	if not estDebloque(d, w) then
		notifier(joueur, "🔒 Termine " .. MONDES[w - 1].nom .. " pour débloquer " .. MONDES[w].nom, rgb(255, 140, 140))
		return
	end
	e.monde = w
	e.termine = false
	if d.progres[w] < 1 then
		d.progres[w] = 1
	end
	teleporter(joueur, cfCheckpoint(joueur))
	appliquerGravite(joueur)
	majStats(joueur)
	notifier(joueur, MONDES[w].emoji .. " Bienvenue dans " .. MONDES[w].nom .. " !", MONDES[w].accent, 4)
end

-- Retour au lobby
local function retourLobby(joueur)
	local e = etat[joueur]
	if not e then
		return
	end
	e.monde = 0
	teleporter(joueur, LOBBY_SPAWN)
	appliquerGravite(joueur)
	majHUD(joueur)
end

-- Toucher un checkpoint
local function toucherCheckpoint(joueur, w, niveau, pad, particules)
	local d, e = donnees[joueur], etat[joueur]
	if not d or not e or e.monde ~= w then
		return
	end
	local actuel = d.cp[w]
	if niveau <= actuel then
		return
	end
	-- Anti-triche : on ne peut pas sauter de checkpoint
	if niveau > actuel + 1 then
		return
	end
	-- Anti-triche : le joueur doit vraiment être sur le checkpoint
	local hrp = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
	if not hrp or (hrp.Position - pad.Position).Magnitude > 16 then
		return
	end
	d.cp[w] = niveau
	if niveau > d.progres[w] then
		d.progres[w] = niveau
	end
	particules:Emit(40)
	majStats(joueur)
	if niveau == CONFIG.NIVEAUX then
		notifier(joueur, "🔥 NIVEAU FINAL ! Grimpe la tour et touche le trophée !", rgb(255, 200, 80), 4)
	else
		notifier(joueur, "✅ Checkpoint ! Niveau " .. niveau .. "/" .. CONFIG.NIVEAUX, rgb(140, 255, 160), 2.5)
	end
end

-- Toucher le trophée de fin de monde
local function terminerMonde(joueur, w)
	local d, e = donnees[joueur], etat[joueur]
	if not d or not e or e.monde ~= w or e.termine then
		return
	end
	if d.cp[w] ~= CONFIG.NIVEAUX then
		return -- anti-triche : il faut avoir le checkpoint du niveau final
	end
	e.termine = true
	local premiereFois = not d.completes[w]
	d.completes[w] = true
	local gain = CONFIG.RECOMPENSE_MONDE * w
	if premiereFois then
		gain *= 2
	end
	if d.objets.doublePieces then
		gain *= 2
	end
	d.pieces += gain
	d.cp[w] = 1 -- la prochaine fois, on recommence le monde depuis le début
	majStats(joueur)
	local message = "🏆 " .. MONDES[w].nom .. " terminé ! +" .. gain .. " 🪙"
	if premiereFois and MONDES[w + 1] then
		message ..= "  •  " .. MONDES[w + 1].nom .. " débloqué !"
	elseif premiereFois then
		message ..= "  •  TU AS FINI LE JEU ! 👑"
	end
	notifier(joueur, message, rgb(255, 215, 80), 5)
	task.spawn(sauvegarder, joueur, true)
	task.delay(4, function()
		if joueur.Parent and etat[joueur] and etat[joueur].monde == w then
			retourLobby(joueur)
		end
	end)
end

-- Ramasser une pièce
local function ramasserPiece(info, hit)
	if info.cachee then
		return
	end
	local perso = hit.Parent
	local joueur = Players:GetPlayerFromCharacter(perso)
	if not joueur then
		return
	end
	local d, e = donnees[joueur], etat[joueur]
	if not d or not e or e.monde ~= info.monde then
		return
	end
	-- Anti-triche : distance réelle + délai avant de pouvoir reprendre la même pièce
	local hrp = perso:FindFirstChild("HumanoidRootPart")
	if not hrp or (hrp.Position - info.part.Position).Magnitude > 12 then
		return
	end
	local dernier = e.piecesRecentes[info]
	if dernier and os.clock() - dernier < 90 then
		return
	end
	e.piecesRecentes[info] = os.clock()
	info.cachee = true
	info.part.Transparency = 1
	local gain = CONFIG.VALEUR_PIECE * (d.objets.doublePieces and 2 or 1)
	d.pieces += gain
	majStats(joueur)
	task.delay(8, function()
		info.cachee = false
		info.part.Transparency = 0
	end)
end

-- Acheter un objet dans la boutique
local function acheter(joueur, objet, socle)
	local d, e = donnees[joueur], etat[joueur]
	if not d or not e then
		return
	end
	if os.clock() - (e.dernierAchat or 0) < 0.6 then
		return -- anti-spam
	end
	e.dernierAchat = os.clock()
	local hrp = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart")
	if not hrp or (hrp.Position - socle.Position).Magnitude > 16 then
		return
	end
	if d.objets[objet.id] then
		notifier(joueur, "Tu possèdes déjà : " .. objet.nom, rgb(200, 220, 255))
		return
	end
	if d.pieces < objet.prix then
		notifier(joueur, "Il te manque " .. (objet.prix - d.pieces) .. " 🪙", rgb(255, 140, 140))
		return
	end
	d.pieces -= objet.prix
	d.objets[objet.id] = true
	majStats(joueur)
	appliquerObjets(joueur)
	notifier(joueur, "🛒 Acheté : " .. objet.nom .. " !", rgb(140, 255, 160))
	task.spawn(sauvegarder, joueur, true)
end

-- Tue un joueur qui touche une part mortelle
local function rendreMortel(part)
	part:SetAttribute("Mortel", true)
	part.Touched:Connect(function(hit)
		if part:GetAttribute("Actif") == false then
			return -- laser éteint
		end
		local hum = hit.Parent and hit.Parent:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 and Players:GetPlayerFromCharacter(hit.Parent) then
			hum.Health = 0
		end
	end)
end

-- Trampoline : propulse le joueur vers le haut
local function configurerTrampoline(p, vitesse)
	local recents = setmetatable({}, { __mode = "k" })
	p.Touched:Connect(function(hit)
		local perso = hit.Parent
		local joueur = Players:GetPlayerFromCharacter(perso)
		if not joueur then
			return
		end
		local hrp = perso:FindFirstChild("HumanoidRootPart")
		local hum = perso:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum or hum.Health <= 0 then
			return
		end
		if recents[joueur] and os.clock() - recents[joueur] < 0.6 then
			return
		end
		recents[joueur] = os.clock()
		local e = etat[joueur]
		if e then
			e.grace = os.clock() + 1.5 -- l'anti-triche ignore ce saut
		end
		local att = hrp:FindFirstChild("RootAttachment")
		if not att then
			return
		end
		-- LinearVelocity créée par le serveur : répliquée et appliquée par le client
		local lv = Instance.new("LinearVelocity")
		lv.Attachment0 = att
		lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
		lv.LineDirection = Vector3.yAxis
		lv.LineVelocity = vitesse
		lv.MaxForce = 1e7
		lv.RelativeTo = Enum.ActuatorRelativeTo.World
		lv.Parent = hrp
		Debris:AddItem(lv, 0.12)
		-- Petit effet visuel d'écrasement
		local taille = p.Size
		p.Size = Vector3.new(taille.X, taille.Y * 0.5, taille.Z)
		task.delay(0.15, function()
			p.Size = taille
		end)
	end)
end

-- Plateforme qui tremble puis tombe, et revient 3 s plus tard
local rngTombe = Random.new(42)
local function configurerTombante(p, delai, couleurAlerte)
	local cfOrigine = p.CFrame
	local couleur = p.Color
	local transparence = p.Transparency
	local enCours = false
	p.Touched:Connect(function(hit)
		if enCours or not Players:GetPlayerFromCharacter(hit.Parent) then
			return
		end
		enCours = true
		p.Color = couleurAlerte
		local debut = os.clock()
		while os.clock() - debut < delai do
			p.CFrame = cfOrigine * CFrame.new(rngTombe:NextNumber(-0.15, 0.15), 0, rngTombe:NextNumber(-0.15, 0.15))
			task.wait(0.05)
		end
		p.CFrame = cfOrigine
		p.CanCollide = false
		local chute = TweenService:Create(
			p,
			TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ CFrame = cfOrigine - Vector3.new(0, 30, 0), Transparency = 1 }
		)
		chute:Play()
		task.wait(3)
		chute:Cancel()
		p.CFrame = cfOrigine
		p.Transparency = transparence
		p.Color = couleur
		p.CanCollide = true
		enCours = false
	end)
end

--==========================================================================
-- PARTIE 4/6 : OBSTACLES (chaque fonction construit un "segment" de parcours)
--==========================================================================
-- "cur" = curseur du parcours : {x, y, z}
--   x, y = position du haut de la dernière plateforme, z = son bord avant (vers +Z)
-- "d"   = difficulté entre 0 (facile) et 1 (très dur)

-- Pièce à ramasser
local function creerPiece(ctx, pos)
	local piece = bloc(ctx.dossier, Vector3.new(0.5, 2.6, 2.6), CFrame.new(pos), rgb(255, 205, 50), Enum.Material.Neon, Enum.PartType.Cylinder)
	piece.Name = "Piece"
	piece.CanCollide = false
	piece.CanQuery = false
	piece.CastShadow = false
	local info = { part = piece, base = pos, phase = ctx.rng:NextNumber(0, 6.28), monde = ctx.w, cachee = false }
	table.insert(piecesAnim, info)
	piece.Touched:Connect(function(hit)
		ramasserPiece(info, hit)
	end)
end

-- Plateforme statique (haut à yHaut, commence à zDebut) avec bordure décorative
local function plateforme(ctx, x, yHaut, zDebut, largeur, longueur, opts)
	opts = opts or {}
	local th = ctx.th
	ctx.compteur += 1
	local alterne = ctx.compteur % 2 == 0
	local couleur = opts.couleur or (alterne and th.sol or th.sol2)
	local materiau = opts.materiau or (alterne and th.matSol or th.matSol2)
	local p = bloc(ctx.dossier, Vector3.new(largeur, 2, longueur), CFrame.new(x, yHaut - 1, zDebut + longueur / 2), couleur, materiau)
	if not opts.sansBord then
		local bord = bloc(
			ctx.dossier,
			Vector3.new(largeur + 0.8, 0.8, longueur + 0.8),
			CFrame.new(x, yHaut - 2.4, zDebut + longueur / 2),
			th.bord,
			th.matBord
		)
		decor(bord)
		bord.CastShadow = false
	end
	-- Pièce posée au hasard (3 max par niveau)
	if not opts.sansPiece and ctx.piecesNiveau < 3 and ctx.rng:NextNumber() < 0.35 then
		ctx.piecesNiveau += 1
		creerPiece(ctx, Vector3.new(x, yHaut + 3, zDebut + longueur / 2))
	end
	return p
end

-- Pose une plateforme devant le curseur et avance le curseur
local function poser(ctx, cur, ecart, largeur, longueur, dx, dy, opts)
	local x = math.clamp(cur.x + (dx or 0), ctx.cx - 20, ctx.cx + 20)
	local y = cur.y + (dy or 0)
	local p = plateforme(ctx, x, y, cur.z + ecart, largeur, longueur, opts)
	cur.x, cur.y, cur.z = x, y, cur.z + ecart + longueur
	return p
end

local OBST = {}

-- 1) Sauts simples entre plateformes
function OBST.sauts(ctx, cur, d)
	local n = 4 + math.floor(d * 3 + 0.5)
	for _ = 1, n do
		local taille = lerp(7, 4, d) + ctx.rng:NextNumber(-0.4, 0.4)
		local ecart = lerp(3, 6, d) + ctx.rng:NextNumber(-0.3, 0.5)
		local dy = ctx.rng:NextInteger(-1, 1)
		if ecart < 5 and ctx.rng:NextNumber() < 0.3 then
			dy = 2
		end
		if cur.y > ctx.baseY + 30 then
			dy = -1
		elseif cur.y < ctx.baseY - 4 then
			dy = 1
		end
		local dx = ctx.rng:NextNumber(-1, 1) * lerp(1, 4, d)
		poser(ctx, cur, ecart, taille, taille, dx, dy)
	end
end

-- 2) Trampoline vers une plateforme en hauteur
function OBST.trampoline(ctx, cur, d)
	local th = ctx.th
	local ecart = lerp(3, 4.5, d)
	local hauteur = lerp(9, 14, d)
	local x, y = cur.x, cur.y
	local zT = cur.z + ecart
	local tramp = bloc(ctx.dossier, Vector3.new(7, 1, 7), CFrame.new(x, y - 0.5, zT + 3.5), th.accent, Enum.Material.Neon)
	tramp.Name = "Trampoline"
	local socle = bloc(ctx.dossier, Vector3.new(7.8, 1.4, 7.8), CFrame.new(x, y - 1.7, zT + 3.5), th.bord, th.matBord)
	decor(socle)
	local vitesse = math.sqrt(2 * workspace.Gravity * (hauteur + 6))
	if ctx.w == 5 then
		vitesse *= math.sqrt(1 - CONFIG.GRAVITE_ESPACE) -- même hauteur malgré la gravité réduite
	end
	configurerTrampoline(tramp, vitesse)
	etiquette(tramp, "⬆", rgb(255, 255, 255), 3, 3, 3, 60)
	cur.z = zT + 7
	poser(ctx, cur, 5, 9, 10, 0, hauteur)
end

-- 3) Plateformes mobiles (gauche-droite, ou haut-bas quand c'est plus dur)
function OBST.mobile(ctx, cur, d)
	local th = ctx.th
	local n = 2 + math.floor(d * 2 + 0.5)
	for i = 1, n do
		local taille = lerp(8, 5.5, d)
		local ecart = lerp(3, 4.5, d)
		local vertical = d > 0.35 and i % 2 == 0
		local z0 = cur.z + ecart
		local p = bloc(ctx.dossier, Vector3.new(taille, 1.6, taille), CFrame.new(cur.x, cur.y - 0.8, z0 + taille / 2), th.tapis, Enum.Material.SmoothPlastic)
		p.Name = "PlateformeMobile"
		table.insert(mobiles, {
			part = p,
			origine = p.CFrame,
			axe = vertical and Vector3.yAxis or Vector3.xAxis,
			amplitude = vertical and lerp(3, 5, d) or lerp(5, 10, d),
			vitesse = lerp(0.9, 1.6, d),
			phase = i * 1.1,
			monde = ctx.w,
		})
		cur.z = z0 + taille
	end
end

-- 4) Tapis roulants (un qui recule, un qui pousse sur le côté)
function OBST.tapis(ctx, cur, d)
	local th = ctx.th
	local vitesse = lerp(6, 10, d)
	local largeur = lerp(9, 6, d)
	local longueur = lerp(22, 32, d)
	local function chevrons(p)
		for z = p.Position.Z - longueur / 2 + 2, p.Position.Z + longueur / 2 - 2, 4 do
			local bande = bloc(ctx.dossier, Vector3.new(largeur * 0.7, 0.1, 0.5), CFrame.new(p.Position.X, p.Position.Y + 1.05, z), th.accent, Enum.Material.Neon)
			decor(bande)
			bande.CastShadow = false
		end
	end
	local t1 = poser(ctx, cur, lerp(3, 4.5, d), largeur, longueur, 0, 0, { couleur = th.tapis, materiau = Enum.Material.DiamondPlate, sansPiece = true })
	t1.AssemblyLinearVelocity = Vector3.new(0, 0, -vitesse)
	chevrons(t1)
	local sens = ctx.rng:NextNumber() < 0.5 and -1 or 1
	local t2 = poser(ctx, cur, lerp(3, 4.5, d), largeur, longueur, 0, 1, { couleur = th.tapis, materiau = Enum.Material.DiamondPlate })
	t2.AssemblyLinearVelocity = Vector3.new(sens * vitesse * 0.6, 0, 0)
	chevrons(t2)
end

-- 5) Plateformes qui tombent quand on marche dessus
function OBST.tombantes(ctx, cur, d)
	local th = ctx.th
	local n = 5 + math.floor(d * 3 + 0.5)
	for i = 1, n do
		local dx = (i % 2 == 0 and 1 or -1) * lerp(1, 3, d)
		local p = poser(ctx, cur, lerp(2.5, 4.5, d), 5, 5, dx, 0, { sansBord = true, couleur = th.sol2, materiau = th.matSol2 })
		configurerTombante(p, lerp(0.9, 0.35, d), th.danger)
	end
end

-- 6) Plateformes qui apparaissent / disparaissent en vague
function OBST.disparaissantes(ctx, cur, d)
	local th = ctx.th
	local n = 5 + math.floor(d * 3 + 0.5)
	local periode = lerp(4.2, 2.8, d)
	for i = 1, n do
		local taille = lerp(6, 4.5, d)
		local p = poser(ctx, cur, lerp(3, 5, d), taille, taille, ctx.rng:NextNumber(-2, 2), 0, {
			sansBord = true,
			sansPiece = true,
			couleur = th.accent,
			materiau = Enum.Material.Glass,
		})
		p.Transparency = 0.15
		table.insert(clignotants, {
			part = p,
			type = "plateforme",
			periode = periode,
			phase = -(i * 0.16),
			ratio = lerp(0.7, 0.55, d),
			etat = -1,
			monde = ctx.w,
		})
	end
end

-- 7) Disque tournant avec barres mortelles à sauter
function OBST.rotative(ctx, cur, d)
	local th = ctx.th
	local R = lerp(10, 12, d)
	local ecart = lerp(3, 4.5, d)
	local centre = Vector3.new(cur.x, cur.y, cur.z + ecart + R)
	local baseDisque = CFrame.Angles(0, 0, math.rad(90))
	local disque = bloc(ctx.dossier, Vector3.new(1.6, R * 2, R * 2), CFrame.new(centre - Vector3.new(0, 0.8, 0)) * baseDisque, th.sol2, th.matSol2, Enum.PartType.Cylinder)
	disque.Name = "DisqueRotatif"
	local sens = ctx.rng:NextNumber() < 0.5 and -1 or 1
	table.insert(rotateurs, { part = disque, centre = centre - Vector3.new(0, 0.8, 0), base = baseDisque, vitesse = lerp(0.3, 0.8, d) * sens, phase = 0, monde = ctx.w })
	local moyeu = cylindre(ctx.dossier, 3, 3, centre + Vector3.new(0, 1.5, 0), th.accent, Enum.Material.Neon)
	moyeu.Name = "Moyeu"
	local nbBarres = d > 0.45 and 2 or 1
	for b = 1, nbBarres do
		local barre = bloc(ctx.dossier, Vector3.new(R * 2 - 1, 0.9, 0.9), CFrame.new(centre + Vector3.new(0, 1.4, 0)), th.danger, Enum.Material.Neon)
		barre.Name = "BarreMortelle"
		rendreMortel(barre)
		table.insert(rotateurs, {
			part = barre,
			centre = centre + Vector3.new(0, 1.4, 0),
			base = CFrame.Angles(0, (b - 1) * math.pi / 2, 0),
			vitesse = -sens * lerp(1.0, 1.9, d),
			phase = 0,
			monde = ctx.w,
		})
	end
	cur.z = centre.Z + R
end

-- 8) Rangées de pics à sauter
function OBST.pics(ctx, cur, d)
	local th = ctx.th
	local largeur = 8
	local longueur = math.floor(lerp(28, 44, d))
	poser(ctx, cur, lerp(3, 5, d), largeur, longueur, 0, 0, { sansPiece = true })
	local zDebut = cur.z - longueur
	local espacement = lerp(10, 7, d)
	local z = zDebut + 7
	local i = 0
	while z < cur.z - 5 do
		i += 1
		local demi = d > 0.45 and i % 3 ~= 0
		local w = demi and largeur / 2 or largeur
		local decalage = 0
		if demi then
			decalage = (i % 2 == 0) and largeur / 4 or -largeur / 4
		end
		-- Un cube tourné à 45° à moitié enfoncé = une arête pointue
		local pic = bloc(ctx.dossier, Vector3.new(w, 2.4, 2.4), CFrame.new(cur.x + decalage, cur.y, z) * CFrame.Angles(math.rad(45), 0, 0), th.danger, Enum.Material.Neon)
		pic.Name = "Pics"
		rendreMortel(pic)
		z += espacement
	end
end

-- 9) Pont étroit avec murs mortels qui glissent de gauche à droite
function OBST.murs(ctx, cur, d)
	local th = ctx.th
	local largeur = 7
	local longueur = math.floor(lerp(30, 44, d))
	poser(ctx, cur, lerp(3, 5, d), largeur, longueur, 0, 0, { sansPiece = true })
	local zDebut = cur.z - longueur
	local n = 3 + math.floor(d * 2 + 0.5)
	for i = 1, n do
		local z = zDebut + (i / (n + 1)) * longueur
		local mur = bloc(ctx.dossier, Vector3.new(largeur, 7, 1.6), CFrame.new(cur.x, cur.y + 3.5, z), th.danger, Enum.Material.Neon)
		mur.Name = "MurMobile"
		mur.Transparency = 0.15
		rendreMortel(mur)
		table.insert(mobiles, {
			part = mur,
			origine = mur.CFrame,
			axe = Vector3.xAxis,
			amplitude = largeur + 3,
			vitesse = lerp(1.1, 2.0, d),
			phase = i * 1.7,
			monde = ctx.w,
		})
	end
end

-- 10) Lasers qui s'allument et s'éteignent (+ lasers bas fixes quand c'est dur)
function OBST.lasers(ctx, cur, d)
	local th = ctx.th
	local largeur = 8
	local longueur = math.floor(lerp(28, 44, d))
	poser(ctx, cur, lerp(3, 4.5, d), largeur, longueur, 0, 0, { sansPiece = true })
	local zDebut = cur.z - longueur
	local k = 0
	local z = zDebut + 6
	while z < cur.z - 4 do
		k += 1
		for _, cote in ipairs({ -1, 1 }) do
			bloc(ctx.dossier, Vector3.new(0.8, 4.5, 0.8), CFrame.new(cur.x + cote * (largeur / 2 + 0.4), cur.y + 2.25, z), th.bord, Enum.Material.Metal)
		end
		local faisceau = bloc(ctx.dossier, Vector3.new(largeur, 0.3, 0.3), CFrame.new(cur.x, cur.y + 2.6, z), th.danger, Enum.Material.Neon)
		faisceau.Name = "Laser"
		faisceau.CanCollide = false
		faisceau.CastShadow = false
		rendreMortel(faisceau)
		table.insert(clignotants, {
			part = faisceau,
			type = "laser",
			periode = lerp(3.2, 2.2, d),
			phase = k * 0.22,
			ratio = 0.5,
			etat = -1,
			monde = ctx.w,
		})
		if d > 0.5 and k % 2 == 0 then
			local bas = bloc(ctx.dossier, Vector3.new(largeur, 0.3, 0.3), CFrame.new(cur.x, cur.y + 0.7, z + 3.5), th.danger, Enum.Material.Neon)
			bas.Name = "LaserBas"
			bas.CanCollide = false
			bas.CastShadow = false
			rendreMortel(bas)
		end
		z += lerp(9, 7, d)
	end
end

-- 11) Sol glissant (glace) qui fait dériver sur le côté
function OBST.glisse(ctx, cur, d)
	local n = 3 + math.floor(d * 2 + 0.5)
	for i = 1, n do
		local largeur = lerp(8, 5, d)
		local longueur = lerp(14, 18, d)
		local sens = (i % 2 == 0) and 1 or -1
		local p = poser(ctx, cur, lerp(3, 5, d), largeur, longueur, sens * lerp(2, 5, d), 0, {
			materiau = Enum.Material.Ice,
			couleur = rgb(186, 232, 255),
		})
		p.Name = "SolGlissant"
		p.CustomPhysicalProperties = PhysicalProperties.new(0.9, 0, 0, 100, 1)
		p.AssemblyLinearVelocity = Vector3.new(-sens * lerp(3, 7, d), 0, 0) -- dérive
	end
end

-- 12) Pierres au-dessus de la lave avec geysers qui montent et descendent
function OBST.lave(ctx, cur, d)
	local th = ctx.th
	local n = 4 + math.floor(d * 2 + 0.5)
	for i = 1, n do
		local ecart = lerp(5, 6.5, d)
		local hauteur = 14
		local geyser = cylindre(ctx.dossier, ecart * 0.7, hauteur, Vector3.new(cur.x, cur.y - hauteur / 2 - 2, cur.z + ecart / 2), th.danger, Enum.Material.Neon)
		geyser.Name = "Geyser"
		rendreMortel(geyser)
		table.insert(mobiles, {
			part = geyser,
			origine = geyser.CFrame,
			axe = Vector3.yAxis,
			amplitude = lerp(6, 8, d),
			vitesse = lerp(1.1, 1.8, d),
			phase = i * 1.3,
			monde = ctx.w,
		})
		poser(ctx, cur, ecart, 6, 6, ctx.rng:NextNumber(-1.5, 1.5), 0)
	end
end

--==========================================================================
-- PARTIE 5/6 : GÉNÉRATION DES MONDES ET DU LOBBY
--==========================================================================
-- Checkpoint (drapeau + anneau lumineux)
local function creerCheckpoint(ctx, cur, niveau)
	local th = ctx.th
	local taille = 12
	local x, y, z0 = cur.x, cur.y, cur.z + 4
	local centre = Vector3.new(x, y, z0 + taille / 2)
	local pad = bloc(ctx.dossier, Vector3.new(taille, 2, taille), CFrame.new(centre - Vector3.new(0, 1, 0)), th.sol2, th.matSol2)
	pad.Name = "Checkpoint_" .. niveau
	local anneau = cylindre(ctx.dossier, taille + 2, 0.6, centre - Vector3.new(0, 1.7, 0), th.accent, Enum.Material.Neon)
	decor(anneau)
	local mat = bloc(ctx.dossier, Vector3.new(0.5, 9, 0.5), CFrame.new(x - taille / 2 + 1, y + 4.5, centre.Z), rgb(255, 255, 255), Enum.Material.Metal)
	decor(mat)
	local drapeau = bloc(ctx.dossier, Vector3.new(0.2, 2.6, 4), CFrame.new(x - taille / 2 + 1, y + 7.6, centre.Z + 2.2), th.accent, Enum.Material.Neon)
	decor(drapeau)
	local texte = niveau == CONFIG.NIVEAUX and "🔥 NIVEAU FINAL" or ("Niveau " .. niveau)
	etiquette(drapeau, texte, rgb(255, 255, 255), 10, 2.5, 3, 120)
	local particules = emetteur(pad, {
		Rate = 0,
		Lifetime = NumberRange.new(0.8, 1.5),
		Speed = NumberRange.new(10, 18),
		SpreadAngle = Vector2.new(40, 40),
		EmissionDirection = Enum.NormalId.Top,
		Size = seq(0.6, 0),
		LightEmission = 1,
		Acceleration = Vector3.new(0, -20, 0),
		Color = ColorSequence.new(th.accent, rgb(255, 255, 255)),
	})
	checkpoints[ctx.w][niveau] = CFrame.lookAt(centre + Vector3.new(0, 3.5, 0), centre + Vector3.new(0, 3.5, 10))
	pad.Touched:Connect(function(hit)
		local joueur = Players:GetPlayerFromCharacter(hit.Parent)
		if joueur then
			toucherCheckpoint(joueur, ctx.w, niveau, pad, particules)
		end
	end)
	cur.x, cur.y, cur.z = x, y, z0 + taille
end

-- Plateforme de départ d'un monde (= checkpoint 1) avec arche, titre et retour lobby
local function creerDepart(ctx, cur)
	local th = ctx.th
	local x, y, z0 = cur.x, cur.y, cur.z
	local L, W = 24, 28
	local centre = Vector3.new(x, y, z0 + L / 2)
	bloc(ctx.dossier, Vector3.new(W, 3, L), CFrame.new(centre - Vector3.new(0, 1.5, 0)), th.sol, th.matSol)
	local bord = bloc(ctx.dossier, Vector3.new(W + 1.2, 1, L + 1.2), CFrame.new(centre - Vector3.new(0, 3.2, 0)), th.bord, th.matBord)
	decor(bord)
	-- Arche d'entrée
	for _, cote in ipairs({ -1, 1 }) do
		bloc(ctx.dossier, Vector3.new(2, 12, 2), CFrame.new(x + cote * 8, y + 6, z0 + L - 2), th.bord, th.matBord)
	end
	local linteau = bloc(ctx.dossier, Vector3.new(19, 2, 2.4), CFrame.new(x, y + 13, z0 + L - 2), th.accent, Enum.Material.Neon)
	etiquette(linteau, th.emoji .. " " .. th.nom, rgb(255, 255, 255), 22, 5, 5, 220)
	-- Pad violet de retour au lobby
	local padLobby = cylindre(ctx.dossier, 6, 0.6, Vector3.new(x - W / 2 + 4.5, y + 0.3, z0 + 4.5), rgb(170, 90, 255), Enum.Material.Neon)
	padLobby.Name = "RetourLobby"
	etiquette(padLobby, "🏠 Lobby", rgb(255, 255, 255), 6, 1.6, 2.5, 60)
	padLobby.Touched:Connect(function(hit)
		local joueur = Players:GetPlayerFromCharacter(hit.Parent)
		local e = joueur and etat[joueur]
		if e and e.monde == ctx.w and os.clock() - (e.dernierTP or 0) > 2 then
			e.dernierTP = os.clock()
			retourLobby(joueur)
		end
	end)
	checkpoints[ctx.w][1] = CFrame.lookAt(centre + Vector3.new(0, 3.5, 0), centre + Vector3.new(0, 3.5, 10))
	cur.z = z0 + L
end

-- Niveau final : 2 défis durs + tour en spirale avec barres + trophée
local function niveauFinal(ctx, cur, d)
	local th = ctx.th
	local premiers = { th.obstacles[1], th.obstacles[#th.obstacles] }
	for _, nom in ipairs(premiers) do
		OBST[nom](ctx, cur, d)
		poser(ctx, cur, 4, 8, 8, 0, 0, { sansPiece = true })
	end
	-- Palier avant la tour
	poser(ctx, cur, 4, 10, 9, 0, 0, { sansPiece = true })
	local R = 11
	local nbMarches = 14
	local montee = 2.2
	local pas = math.rad(32)
	local centre = Vector3.new(cur.x, cur.y, cur.z + 2 + R)
	local yHaut = cur.y + nbMarches * montee
	-- Pilier central
	cylindre(ctx.dossier, 8, nbMarches * montee, Vector3.new(centre.X, cur.y + nbMarches * montee / 2, centre.Z), th.bord, th.matBord)
	-- Marches en spirale
	for i = 1, nbMarches do
		local a = math.pi + (i - 1) * pas
		local pos = Vector3.new(centre.X + math.sin(a) * R, cur.y + i * montee, centre.Z + math.cos(a) * R)
		local marche = bloc(
			ctx.dossier,
			Vector3.new(4.5, 1.2, 4.5),
			CFrame.lookAt(pos - Vector3.new(0, 0.6, 0), Vector3.new(centre.X, pos.Y - 0.6, centre.Z)),
			(i % 2 == 0) and th.accent or th.sol2,
			(i % 2 == 0) and Enum.Material.Neon or th.matSol2
		)
		marche.Name = "Marche_" .. i
		if i % 4 == 0 then
			creerPiece(ctx, pos + Vector3.new(0, 3, 0))
		end
	end
	-- Barres rotatives mortelles autour du pilier
	for _, k in ipairs({ 5, 10 }) do
		local hauteurBarre = cur.y + k * montee + 1.6
		local barre = bloc(ctx.dossier, Vector3.new(2 * (R + 3), 0.8, 0.8), CFrame.new(centre.X, hauteurBarre, centre.Z), th.danger, Enum.Material.Neon)
		barre.Name = "BarreTour"
		barre.CanCollide = false
		rendreMortel(barre)
		table.insert(rotateurs, {
			part = barre,
			centre = Vector3.new(centre.X, hauteurBarre, centre.Z),
			base = CFrame.identity,
			vitesse = lerp(0.9, 1.5, d) * (k == 5 and 1 or -1),
			phase = k,
			monde = ctx.w,
		})
	end
	-- Podium doré + trophée
	cylindre(ctx.dossier, 16, 2, Vector3.new(centre.X, yHaut - 1, centre.Z), rgb(255, 214, 90), Enum.Material.Marble)
	local podiumNeon = cylindre(ctx.dossier, 17, 0.5, Vector3.new(centre.X, yHaut - 2.2, centre.Z), th.accent, Enum.Material.Neon)
	decor(podiumNeon)
	local socle = cylindre(ctx.dossier, 3.2, 1.5, Vector3.new(centre.X, yHaut + 0.75, centre.Z), th.bord, th.matBord)
	local tige = cylindre(ctx.dossier, 0.8, 1.4, Vector3.new(centre.X, yHaut + 2.2, centre.Z), rgb(255, 205, 60), Enum.Material.Neon)
	local coupe = boule(ctx.dossier, 3.2, Vector3.new(centre.X, yHaut + 4.2, centre.Z), rgb(255, 205, 60), Enum.Material.Neon)
	for _, cote in ipairs({ -1, 1 }) do
		local anse = bloc(ctx.dossier, Vector3.new(0.5, 1.6, 0.5), CFrame.new(centre.X + cote * 1.9, yHaut + 4.4, centre.Z), rgb(255, 205, 60), Enum.Material.Neon)
		decor(anse)
	end
	coupe.Name = "Trophee"
	local lumiere = Instance.new("PointLight")
	lumiere.Color = rgb(255, 210, 100)
	lumiere.Range = 18
	lumiere.Brightness = 2
	lumiere.Parent = coupe
	emetteur(coupe, {
		Rate = 12,
		Lifetime = NumberRange.new(1.5, 2.5),
		Speed = NumberRange.new(4, 8),
		SpreadAngle = Vector2.new(180, 180),
		Size = seq(0.5, 0),
		LightEmission = 1,
		Acceleration = Vector3.new(0, -6, 0),
		Color = ColorSequence.new(rgb(255, 230, 120), th.accent),
	})
	etiquette(coupe, "🏆 Touche le trophée !", rgb(255, 230, 120), 14, 3, 4, 160)
	for _, partie in ipairs({ socle, tige, coupe }) do
		partie.Touched:Connect(function(hit)
			local joueur = Players:GetPlayerFromCharacter(hit.Parent)
			if joueur then
				terminerMonde(joueur, ctx.w)
			end
		end)
	end
	cur.y = yHaut
	cur.z = centre.Z + R + 3
end

-- Décors (sans collision) pour chaque monde
local function arbre(dossier, pos, rng, couleurFeuilles)
	local h = rng:NextNumber(7, 11)
	cylindre(dossier, h * 0.16, h, pos + Vector3.new(0, h / 2, 0), rgb(122, 82, 52), Enum.Material.Wood)
	local feuilles = couleurFeuilles or rgb(76, 176, 72)
	boule(dossier, h * 0.75, pos + Vector3.new(0, h + 1, 0), feuilles, Enum.Material.LeafyGrass)
	boule(dossier, h * 0.5, pos + Vector3.new(h * 0.25, h + 2.5, 0), feuilles:Lerp(rgb(255, 255, 255), 0.12), Enum.Material.LeafyGrass)
end

local function ile(dossier, pos, diametre, couleurDessus, matDessus, couleurDessous)
	cylindre(dossier, diametre, 3, pos - Vector3.new(0, 1.5, 0), couleurDessus, matDessus)
	cylindre(dossier, diametre * 0.75, 4, pos - Vector3.new(0, 5, 0), couleurDessous, Enum.Material.Ground)
	cylindre(dossier, diametre * 0.4, 4, pos - Vector3.new(0, 9, 0), couleurDessous, Enum.Material.Ground)
end

local DECORS = {
	-- Prairie : îles flottantes avec arbres et fleurs
	function(dossier, pos, rng)
		pos += Vector3.new(0, rng:NextNumber(-15, 10), 0)
		local diam = rng:NextNumber(14, 22)
		ile(dossier, pos, diam, rgb(112, 200, 82), Enum.Material.Grass, rgb(133, 92, 60))
		arbre(dossier, pos + Vector3.new(rng:NextNumber(-2, 2), 0, rng:NextNumber(-2, 2)), rng)
		local couleursFleurs = { rgb(255, 120, 170), rgb(255, 230, 90), rgb(180, 130, 255), rgb(255, 255, 255) }
		for _ = 1, 4 do
			local fleur = boule(dossier, 0.9, pos + Vector3.new(rng:NextNumber(-diam / 3, diam / 3), 0.4, rng:NextNumber(-diam / 3, diam / 3)), couleursFleurs[rng:NextInteger(1, 4)], Enum.Material.SmoothPlastic)
			fleur.CastShadow = false
		end
	end,
	-- Désert : pyramides et cactus sur le sable
	function(dossier, pos, rng)
		pos = Vector3.new(pos.X, pos.Y - 40, pos.Z)
		if rng:NextNumber() < 0.45 then
			local taille = rng:NextNumber(20, 34)
			for etage = 0, 4 do
				local t = taille * (1 - etage / 5)
				bloc(dossier, Vector3.new(t, taille / 5, t), CFrame.new(pos + Vector3.new(0, taille / 10 + etage * taille / 5, 0)), rgb(226, 186, 116):Lerp(rgb(245, 214, 150), etage / 5), Enum.Material.Sandstone)
			end
		else
			local h = rng:NextNumber(8, 14)
			local vert = rgb(84, 160, 84)
			cylindre(dossier, 2.4, h, pos + Vector3.new(0, h / 2, 0), vert, Enum.Material.Grass)
			cylindre(dossier, 1.6, h * 0.35, pos + Vector3.new(2.4, h * 0.6, 0), vert, Enum.Material.Grass)
			bloc(dossier, Vector3.new(2.4, 1.4, 1.4), CFrame.new(pos + Vector3.new(1.2, h * 0.45, 0)), vert, Enum.Material.Grass)
			cylindre(dossier, 1.6, h * 0.3, pos + Vector3.new(-2.4, h * 0.5, 0), vert, Enum.Material.Grass)
			bloc(dossier, Vector3.new(2.4, 1.4, 1.4), CFrame.new(pos + Vector3.new(-1.2, h * 0.38, 0)), vert, Enum.Material.Grass)
			boule(dossier, 1.2, pos + Vector3.new(0, h + 0.3, 0), rgb(255, 110, 160), Enum.Material.SmoothPlastic)
		end
	end,
	-- Glace : îles enneigées, sapins et cristaux
	function(dossier, pos, rng)
		pos += Vector3.new(0, rng:NextNumber(-15, 10), 0)
		local diam = rng:NextNumber(14, 20)
		ile(dossier, pos, diam, rgb(240, 248, 255), Enum.Material.Snow, rgb(84, 144, 214))
		if rng:NextNumber() < 0.5 then
			cylindre(dossier, 1.2, 3, pos + Vector3.new(0, 1.5, 0), rgb(122, 82, 52), Enum.Material.Wood)
			for etage = 0, 3 do
				local t = 7 - etage * 1.6
				local cf = CFrame.new(pos + Vector3.new(0, 3.5 + etage * 2.2, 0)) * CFrame.Angles(0, math.rad(45 * etage), 0)
				bloc(dossier, Vector3.new(t, 2.2, t), cf, etage == 3 and rgb(245, 250, 255) or rgb(46, 130, 96), etage == 3 and Enum.Material.Snow or Enum.Material.LeafyGrass)
			end
		else
			for _ = 1, 3 do
				local h = rng:NextNumber(5, 10)
				local cf = CFrame.new(pos + Vector3.new(rng:NextNumber(-3, 3), h / 2, rng:NextNumber(-3, 3)))
					* CFrame.Angles(math.rad(rng:NextNumber(-20, 20)), math.rad(45), math.rad(rng:NextNumber(-20, 20)))
				local cristal = bloc(dossier, Vector3.new(1.6, h, 1.6), cf, rgb(130, 230, 255), Enum.Material.Glass)
				cristal.Transparency = 0.2
			end
		end
	end,
	-- Volcan : volcans fumants et rochers dans la lave
	function(dossier, pos, rng)
		pos = Vector3.new(pos.X, pos.Y - 40, pos.Z)
		if rng:NextNumber() < 0.5 then
			local base = rng:NextNumber(26, 40)
			for etage = 0, 4 do
				cylindre(dossier, base * (1 - etage * 0.17), 5, pos + Vector3.new(0, 2.5 + etage * 5, 0), rgb(66, 40, 44):Lerp(rgb(110, 56, 40), etage / 4), Enum.Material.Basalt)
			end
			local cratere = cylindre(dossier, base * 0.25, 0.6, pos + Vector3.new(0, 25.2, 0), rgb(255, 120, 30), Enum.Material.Neon)
			if rng:NextNumber() < 0.4 then
				emetteur(cratere, {
					Rate = 4,
					Lifetime = NumberRange.new(4, 6),
					Speed = NumberRange.new(5, 8),
					SpreadAngle = Vector2.new(15, 15),
					EmissionDirection = Enum.NormalId.Right, -- l'axe X du cylindre pointe vers le haut
					Size = seq(3, 9),
					Transparency = seq(0.4, 1),
					Color = ColorSequence.new(rgb(90, 70, 80)),
					RotSpeed = NumberRange.new(-20, 20),
				})
			end
		else
			for _ = 1, 3 do
				local t = rng:NextNumber(4, 9)
				local cf = CFrame.new(pos + Vector3.new(rng:NextNumber(-5, 5), t / 3, rng:NextNumber(-5, 5)))
					* CFrame.Angles(math.rad(rng:NextNumber(0, 40)), math.rad(rng:NextNumber(0, 90)), math.rad(rng:NextNumber(0, 40)))
				bloc(dossier, Vector3.new(t, t * 1.3, t), cf, rgb(80, 44, 40), Enum.Material.CrackedLava)
			end
		end
	end,
	-- Ciel & Espace : planètes à anneaux, nuages et étoiles
	function(dossier, pos, rng)
		pos += Vector3.new(rng:NextNumber(-10, 20), rng:NextNumber(-40, 35), 0)
		local tirage = rng:NextNumber()
		if tirage < 0.4 then
			local palette = { rgb(255, 140, 200), rgb(130, 120, 255), rgb(90, 220, 255), rgb(255, 190, 100), rgb(170, 255, 190) }
			local couleur = palette[rng:NextInteger(1, #palette)]
			local diam = rng:NextNumber(10, 28)
			boule(dossier, diam, pos, couleur, Enum.Material.SmoothPlastic)
			if rng:NextNumber() < 0.6 then
				local anneau = bloc(dossier, Vector3.new(0.4, diam * 1.9, diam * 1.9), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90 + rng:NextNumber(-25, 25))), couleur:Lerp(rgb(255, 255, 255), 0.5), Enum.Material.Neon, Enum.PartType.Cylinder)
				anneau.Transparency = 0.45
			end
		elseif tirage < 0.75 then
			for _ = 1, 4 do
				boule(dossier, rng:NextNumber(6, 11), pos + Vector3.new(rng:NextNumber(-7, 7), rng:NextNumber(-1.5, 1.5), rng:NextNumber(-4, 4)), rgb(255, 250, 255), Enum.Material.SmoothPlastic)
			end
		else
			for _ = 1, 5 do
				local etoile = boule(dossier, rng:NextNumber(0.8, 1.8), pos + Vector3.new(rng:NextNumber(-12, 12), rng:NextNumber(-12, 12), rng:NextNumber(-12, 12)), rgb(255, 250, 210), Enum.Material.Neon)
				etoile.CastShadow = false
			end
		end
	end,
}

-- Sol mortel sous un monde (eau, sables mouvants, eau glacée, lave)
local function creerFond(ctx, zFin)
	local th = ctx.th
	yMort[ctx.w] = ctx.baseY - 70
	if not th.fond then
		return
	end
	local y = ctx.baseY - 40
	local zDebut = CONFIG.Z_DEPART - 120
	local zMax = zFin + 150
	local z = zDebut
	while z < zMax do
		local L = math.min(1000, zMax - z)
		local fond = bloc(ctx.dossier, Vector3.new(330, 4, L), CFrame.new(ctx.cx, y - 2, z + L / 2), th.fond, th.matFond)
		fond.Name = "SolMortel"
		fond.Transparency = th.transFond or 0
		fond.CastShadow = false
		rendreMortel(fond)
		z += L
	end
end

-- Décor + particules d'ambiance d'un monde
local function creerAmbiance(ctx, zFin)
	local th = ctx.th
	local dossierDecor = Instance.new("Folder")
	dossierDecor.Name = "Decor"
	dossierDecor.Parent = ctx.dossier
	local rng = Random.new(999 + ctx.w)
	local z = CONFIG.Z_DEPART - 40
	while z < zFin + 40 do
		for _, cote in ipairs({ -1, 1 }) do
			local pos = Vector3.new(ctx.cx + cote * rng:NextNumber(35, 75), ctx.baseY, z + rng:NextNumber(-15, 15))
			DECORS[ctx.w](dossierDecor, pos, rng)
		end
		z += rng:NextNumber(45, 70)
	end
	for _, objet in ipairs(dossierDecor:GetDescendants()) do
		if objet:IsA("BasePart") then
			decor(objet)
		end
	end
	-- Particules d'ambiance (peu nombreuses pour le mobile)
	local p = th.particule
	for zP = CONFIG.Z_DEPART, zFin, 160 do
		local zone = bloc(ctx.dossier, Vector3.new(140, p.volume and 120 or 1, 160), CFrame.new(ctx.cx, ctx.baseY + p.hauteur, zP + 80), rgb(255, 255, 255))
		zone.Name = "ZoneParticules"
		zone.Transparency = 1
		decor(zone)
		zone.CastShadow = false
		local props = {
			Rate = p.rate,
			Lifetime = NumberRange.new(p.duree * 0.6, p.duree),
			Speed = NumberRange.new(p.vitesse * 0.5, p.vitesse),
			SpreadAngle = Vector2.new(20, 20),
			EmissionDirection = p.direction,
			Acceleration = p.accel,
			Size = seq(p.taille, p.taille * 0.6),
			Transparency = seq(0.1, 0.9),
			LightEmission = p.lumiere,
			Color = ColorSequence.new(p.couleur),
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-60, 60),
		}
		if p.volume then
			props.Shape = Enum.ParticleEmitterShape.Box
			props.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
			props.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.5, 0),
				NumberSequenceKeypoint.new(1, 1),
			})
		end
		emetteur(zone, props)
	end
end

-- Génère un monde complet (16 niveaux)
local function genererMonde(w)
	local th = MONDES[w]
	local dossier = Instance.new("Folder")
	dossier.Name = "Monde" .. w .. "_" .. th.nom
	dossier.Parent = racine
	local baseY = (w == 5) and CONFIG.CIEL_Y or CONFIG.MONDE_Y
	local ctx = {
		w = w,
		th = th,
		dossier = dossier,
		rng = Random.new(1234 + w * 77), -- graine fixe : le parcours est toujours le même
		cx = (w - 3) * CONFIG.ESPACEMENT,
		baseY = baseY,
		compteur = 0,
		piecesNiveau = 0,
	}
	checkpoints[w] = {}
	local cur = { x = ctx.cx, y = baseY, z = CONFIG.Z_DEPART }
	creerDepart(ctx, cur)
	for niveau = 1, CONFIG.NIVEAUX do
		ctx.piecesNiveau = 0
		if niveau > 1 then
			creerCheckpoint(ctx, cur, niveau)
		end
		-- Difficulté : augmente avec le niveau ET avec le monde
		local d = math.clamp((w - 1) * 0.12 + ((niveau - 1) / 14) * 0.52, 0, 1)
		if niveau < CONFIG.NIVEAUX then
			local nbSegments = 1 + math.floor((niveau - 1) / 5) -- 1, puis 2, puis 3 obstacles par niveau
			for s = 1, nbSegments do
				local index = ((niveau - 1) + (s - 1) * 3) % #th.obstacles + 1
				OBST[th.obstacles[index]](ctx, cur, math.clamp(d + (s - 1) * 0.04, 0, 1))
				if s < nbSegments then
					poser(ctx, cur, lerp(3, 5, d), 7, 7, 0, 0) -- petite plateforme de repos
				end
			end
		else
			niveauFinal(ctx, cur, math.min(d + 0.05, 1))
		end
		task.wait() -- laisse respirer le serveur pendant la génération
	end
	creerFond(ctx, cur.z)
	creerAmbiance(ctx, cur.z)
	mondePret[w] = true
end

-- Portail du lobby vers un monde
local function creerPortail(dossier, cf, w)
	local th = MONDES[w]
	local modele = Instance.new("Model")
	modele.Name = "Portail_" .. th.nom
	modele.Parent = dossier
	bloc(modele, Vector3.new(15, 1, 7), cf * CFrame.new(0, 0.5, 0), th.sol, th.matSol)
	bloc(modele, Vector3.new(2.2, 14, 2.2), cf * CFrame.new(-6.5, 7.5, 0), th.bord, th.matBord)
	bloc(modele, Vector3.new(2.2, 14, 2.2), cf * CFrame.new(6.5, 7.5, 0), th.bord, th.matBord)
	local linteau = bloc(modele, Vector3.new(17, 2, 2.6), cf * CFrame.new(0, 15.5, 0), th.accent, Enum.Material.Neon)
	local voile = bloc(modele, Vector3.new(10.8, 13.5, 0.6), cf * CFrame.new(0, 7.75, 0), th.accent, Enum.Material.ForceField)
	voile.Name = "Voile"
	voile.CanCollide = false
	voile.CastShadow = false
	emetteur(voile, {
		Rate = 8,
		Lifetime = NumberRange.new(1.5, 2.5),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(30, 30),
		Size = seq(0.5, 0),
		LightEmission = 1,
		Color = ColorSequence.new(th.accent, rgb(255, 255, 255)),
	})
	local texte = th.emoji .. " " .. th.nom .. "\n" .. th.difficulte
	if w > 1 then
		texte ..= "\n🔒 après " .. MONDES[w - 1].nom
	end
	etiquette(linteau, texte, rgb(255, 255, 255), 14, 6, 5.5, 160)
	voile.Touched:Connect(function(hit)
		local joueur = Players:GetPlayerFromCharacter(hit.Parent)
		local e = joueur and etat[joueur]
		if e and e.monde == 0 and os.clock() - (e.dernierTP or 0) > 2 then
			e.dernierTP = os.clock()
			entrerMonde(joueur, w)
		end
	end)
end

-- Boutique avec ProximityPrompt
local function creerBoutique(dossier, centre)
	local stand = Instance.new("Model")
	stand.Name = "Boutique"
	stand.Parent = dossier
	bloc(stand, Vector3.new(38, 1, 14), CFrame.new(centre + Vector3.new(0, 0.5, 0)), rgb(196, 136, 88), Enum.Material.WoodPlanks)
	for _, px in ipairs({ -18, 18 }) do
		for _, pz in ipairs({ -6, 6 }) do
			bloc(stand, Vector3.new(1, 11, 1), CFrame.new(centre + Vector3.new(px, 6, pz)), rgb(255, 245, 230), Enum.Material.Wood)
		end
	end
	-- Auvent rayé
	for i = 0, 7 do
		local couleur = (i % 2 == 0) and rgb(255, 96, 128) or rgb(255, 244, 226)
		local bande = bloc(stand, Vector3.new(38 / 8, 0.4, 16), CFrame.new(centre + Vector3.new(-19 + 38 / 16 + i * 38 / 8, 12, 0)) * CFrame.Angles(math.rad(-12), 0, 0), couleur, Enum.Material.Fabric)
		bande.CastShadow = true
	end
	local enseigne = bloc(stand, Vector3.new(16, 3, 0.6), CFrame.new(centre + Vector3.new(0, 14.5, 7)), rgb(255, 210, 80), Enum.Material.Neon)
	etiquette(enseigne, "🛒 BOUTIQUE", rgb(255, 255, 255), 16, 4, 3, 160)
	for i, objet in ipairs(BOUTIQUE) do
		local x = -14 + (i - 1) * 7
		local socle = cylindre(stand, 4, 3, centre + Vector3.new(x, 2.5, 0), rgb(255, 238, 214), Enum.Material.Marble)
		socle.Name = "Socle_" .. objet.id
		local vitrine = boule(stand, 2.2, centre + Vector3.new(x, 5.4, 0), objet.couleur, Enum.Material.Neon)
		decor(vitrine)
		etiquette(vitrine, objet.nom .. "\n" .. objet.desc .. "\n" .. objet.prix .. " 🪙", rgb(255, 255, 255), 7, 3.2, 3.2, 40)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Acheter"
		prompt.ObjectText = objet.nom .. " (" .. objet.prix .. " 🪙)"
		prompt.HoldDuration = 0.3
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = socle
		prompt.Triggered:Connect(function(joueur)
			acheter(joueur, objet, socle)
		end)
	end
end

-- Lobby flottant
local function creerLobby()
	local dossier = Instance.new("Folder")
	dossier.Name = "Lobby"
	dossier.Parent = racine
	local Y = CONFIG.LOBBY_Y
	-- Île
	cylindre(dossier, 150, 4, Vector3.new(0, Y - 2, 0), rgb(112, 200, 82), Enum.Material.Grass)
	local dessous = {
		{ 140, 10, -9 },
		{ 104, 12, -20 },
		{ 60, 14, -33 },
		{ 24, 12, -45 },
	}
	for _, c in ipairs(dessous) do
		local p = cylindre(dossier, c[1], c[2], Vector3.new(0, Y + c[3], 0), rgb(140, 96, 64), Enum.Material.Ground)
		decor(p)
	end
	-- Place centrale et allées
	cylindre(dossier, 40, 0.4, Vector3.new(0, Y + 0.2, 0), rgb(236, 196, 150), Enum.Material.Cobblestone)
	cylindre(dossier, 42, 0.3, Vector3.new(0, Y + 0.1, 0), rgb(255, 214, 90), Enum.Material.Neon)
	local allee = bloc(dossier, Vector3.new(8, 0.4, 30), CFrame.new(0, Y + 0.2, -30), rgb(236, 196, 150), Enum.Material.Cobblestone)
	allee.Name = "AlleeBoutique"
	-- Point d'apparition
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnLobby"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.CFrame = CFrame.new(0, Y + 0.5, 6)
	spawn.Color = rgb(255, 214, 90)
	spawn.Material = Enum.Material.Neon
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = dossier
	-- Cristal flottant au centre
	local cristal = bloc(dossier, Vector3.new(4, 7, 4), CFrame.new(0, Y + 16, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)), rgb(150, 120, 255), Enum.Material.Neon)
	decor(cristal)
	table.insert(rotateurs, { part = cristal, centre = Vector3.new(0, Y + 16, 0), base = CFrame.Angles(math.rad(45), 0, math.rad(45)), vitesse = 0.6, phase = 0, monde = 0 })
	emetteur(cristal, {
		Rate = 10,
		Lifetime = NumberRange.new(2, 3),
		Speed = NumberRange.new(2, 4),
		SpreadAngle = Vector2.new(180, 180),
		Size = seq(0.5, 0),
		LightEmission = 1,
		Color = ColorSequence.new(rgb(180, 150, 255), rgb(120, 240, 255)),
	})
	-- Portails en arc de cercle (côté +Z, vers les mondes)
	for w = 1, #MONDES do
		local angle = math.rad(-60 + (w - 1) * 30)
		local pos = Vector3.new(math.sin(angle) * 52, Y, math.cos(angle) * 52)
		creerPortail(dossier, CFrame.lookAt(pos, Vector3.new(0, Y, 0)), w)
	end
	-- Boutique (côté -Z)
	creerBoutique(dossier, Vector3.new(0, Y, -48))
	-- Panneau d'aide
	local panneau = bloc(dossier, Vector3.new(22, 13, 1), CFrame.lookAt(Vector3.new(-40, Y + 7.5, -12), Vector3.new(0, Y + 7.5, 0)), rgb(70, 44, 120), Enum.Material.SmoothPlastic)
	panneau.Name = "PanneauAide"
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 30
	sg.LightInfluence = 0
	sg.Parent = panneau
	local texte = Instance.new("TextLabel")
	texte.BackgroundTransparency = 1
	texte.Size = UDim2.new(1, -40, 1, -40)
	texte.Position = UDim2.new(0, 20, 0, 20)
	texte.Font = Enum.Font.FredokaOne
	texte.TextScaled = true
	texte.TextColor3 = rgb(255, 255, 255)
	texte.TextXAlignment = Enum.TextXAlignment.Left
	texte.Text = "🌈 OBBY DES 5 MONDES\n\n"
		.. "• Traverse un portail pour entrer dans un monde\n"
		.. "• 15 niveaux + 1 défi final par monde\n"
		.. "• Les drapeaux sauvegardent ta progression\n"
		.. "• Ramasse les 🪙 et dépense-les à la boutique\n"
		.. "• Finis un monde pour débloquer le suivant\n"
		.. "• Tape /lobby ou le pad violet pour revenir"
	texte.Parent = sg
	-- Arbres et lampadaires
	local rng = Random.new(7)
	for i = 0, 11 do
		local a = math.rad(i * 30 + 15)
		arbre(dossier, Vector3.new(math.sin(a) * 66, Y, math.cos(a) * 66), rng, (i % 3 == 0) and rgb(255, 160, 200) or nil)
	end
	for i = 0, 5 do
		local a = math.rad(i * 60 + 30)
		local pos = Vector3.new(math.sin(a) * 24, Y, math.cos(a) * 24)
		bloc(dossier, Vector3.new(0.6, 8, 0.6), CFrame.new(pos + Vector3.new(0, 4, 0)), rgb(60, 40, 90), Enum.Material.Metal)
		local lampe = boule(dossier, 1.6, pos + Vector3.new(0, 8.4, 0), rgb(255, 226, 150), Enum.Material.Neon)
		local lumiere = Instance.new("PointLight")
		lumiere.Color = rgb(255, 214, 150)
		lumiere.Range = 16
		lumiere.Brightness = 1.5
		lumiere.Parent = lampe
	end
end

--==========================================================================
-- PARTIE 6/6 : JOUEURS, ANIMATIONS, ANTI-TRICHE ET LANCEMENT
--==========================================================================
-- Quand le personnage apparaît : objets, gravité, téléportation au checkpoint
local function personnageApparu(joueur, perso)
	local hum = perso:WaitForChild("Humanoid", 10)
	local hrp = perso:WaitForChild("HumanoidRootPart", 10)
	if not hum or not hrp then
		return
	end
	hum.Died:Connect(function()
		local d = donnees[joueur]
		if d then
			d.morts += 1
			majStats(joueur)
		end
	end)
	task.wait(0.15)
	if not perso.Parent then
		return
	end
	appliquerObjets(joueur)
	teleporter(joueur, cfCheckpoint(joueur))
	appliquerGravite(joueur)
	majHUD(joueur)
end

local function joueurArrive(joueur)
	etat[joueur] = {
		monde = 0,
		grace = os.clock() + 5,
		alertes = 0,
		dernierePos = nil,
		dernierT = 0,
		piecesRecentes = {},
		dernierTP = 0,
		termine = false,
	}
	joueur.CharacterAdded:Connect(function(perso)
		personnageApparu(joueur, perso)
	end)
	local d = chargerDonnees(joueur)
	if not joueur.Parent then
		return
	end
	donnees[joueur] = d
	creerLeaderstats(joueur, d)
	creerHUD(joueur)
	majHUD(joueur)
	if joueur.Character then
		appliquerObjets(joueur)
	end
	-- Ancien chat (Player.Chatted) : commande !lobby ou /lobby
	joueur.Chatted:Connect(function(message)
		local m = string.lower(message)
		if (m == "/lobby" or m == "!lobby") and etat[joueur] and etat[joueur].monde ~= 0 then
			retourLobby(joueur)
		end
	end)
	notifier(joueur, "🌈 Bienvenue ! Choisis un portail pour commencer", rgb(255, 230, 140), 5)
	if not d.chargementOK and magasin then
		notifier(joueur, "⚠️ Sauvegarde indisponible pour cette partie", rgb(255, 160, 120), 5)
	end
end

local function joueurPart(joueur)
	sauvegarder(joueur, true)
	donnees[joueur] = nil
	etat[joueur] = nil
end

-- Commande /lobby avec le nouveau chat (TextChatService)
pcall(function()
	local commande = Instance.new("TextChatCommand")
	commande.Name = "CommandeLobby"
	commande.PrimaryAlias = "/lobby"
	commande.SecondaryAlias = "/l"
	commande.Parent = TextChatService
	commande.Triggered:Connect(function(source)
		local joueur = Players:GetPlayerByUserId(source.UserId)
		if joueur and etat[joueur] and etat[joueur].monde ~= 0 then
			retourLobby(joueur)
		end
	end)
end)

-- Boucle d'animation (uniquement dans les mondes occupés = économie de ressources)
local accumulPieces = 0
local function animer(dt)
	local t = os.clock()
	mondesActifs[0] = true
	for _, m in ipairs(mobiles) do
		if mondesActifs[m.monde] then
			local a = t * m.vitesse + m.phase
			m.part.CFrame = m.origine + m.axe * (math.sin(a) * m.amplitude)
			-- La vitesse transmise permet au joueur d'être porté par la plateforme
			m.part.AssemblyLinearVelocity = m.axe * (math.cos(a) * m.amplitude * m.vitesse)
		end
	end
	for _, r in ipairs(rotateurs) do
		if mondesActifs[r.monde] then
			local angle = t * r.vitesse + r.phase
			r.part.CFrame = CFrame.new(r.centre) * CFrame.Angles(0, angle, 0) * r.base
			r.part.AssemblyAngularVelocity = Vector3.new(0, r.vitesse, 0)
		end
	end
	for _, c in ipairs(clignotants) do
		if mondesActifs[c.monde] then
			local cycle = (t / c.periode + c.phase) % 1
			local nouvelEtat
			if c.type == "plateforme" then
				-- 2 = visible, 1 = clignote (attention !), 0 = disparue
				if cycle < c.ratio - 0.15 then
					nouvelEtat = 2
				elseif cycle < c.ratio then
					nouvelEtat = 1
				else
					nouvelEtat = 0
				end
				if nouvelEtat ~= c.etat then
					c.etat = nouvelEtat
					c.part.Transparency = (nouvelEtat == 2 and 0.15) or (nouvelEtat == 1 and 0.6) or 1
					c.part.CanCollide = nouvelEtat > 0
				end
			else
				-- Laser : 2 = allumé, 1 = préchauffage (inoffensif), 0 = éteint
				if cycle < c.ratio then
					nouvelEtat = 2
				elseif cycle > 0.88 then
					nouvelEtat = 1
				else
					nouvelEtat = 0
				end
				if nouvelEtat ~= c.etat then
					c.etat = nouvelEtat
					c.part.Transparency = (nouvelEtat == 2 and 0) or (nouvelEtat == 1 and 0.6) or 0.92
					c.part:SetAttribute("Actif", nouvelEtat == 2)
				end
			end
		end
	end
	-- Les pièces tournent à 15 images/s (suffisant et léger pour le réseau)
	accumulPieces += dt
	if accumulPieces >= 1 / 15 then
		accumulPieces = 0
		for _, info in ipairs(piecesAnim) do
			if mondesActifs[info.monde] and not info.cachee then
				info.part.CFrame = CFrame.new(info.base + Vector3.new(0, math.sin(t * 2 + info.phase) * 0.35, 0))
					* CFrame.Angles(0, t * 2.5 + info.phase, 0)
			end
		end
	end
end

-- Anti-triche + chute dans le vide + mise à jour des mondes actifs (2 fois par seconde)
local function surveiller()
	while true do
		task.wait(0.5)
		local maintenant = os.clock()
		table.clear(mondesActifs)
		mondesActifs[0] = true
		for joueur, e in pairs(etat) do
			if e.monde > 0 then
				mondesActifs[e.monde] = true
			end
			e.alertes = math.max(0, e.alertes - 0.02) -- les alertes s'effacent avec le temps
			local perso = joueur.Character
			local hrp = perso and perso:FindFirstChild("HumanoidRootPart")
			local hum = perso and perso:FindFirstChildOfClass("Humanoid")
			if hrp and hum and hum.Health > 0 then
				local pos = hrp.Position
				local limite = (e.monde > 0) and yMort[e.monde] or (CONFIG.LOBBY_Y - 60)
				if limite and pos.Y < limite then
					-- Chute dans le vide
					if e.monde > 0 then
						hum.Health = 0
					else
						teleporter(joueur, LOBBY_SPAWN)
					end
				else
					local suspect = false
					if e.dernierePos and maintenant > e.grace then
						local dt = maintenant - e.dernierT
						if dt > 0 then
							local horizontal = Vector3.new(pos.X - e.dernierePos.X, 0, pos.Z - e.dernierePos.Z).Magnitude / dt
							local montee = (pos.Y - e.dernierePos.Y) / dt
							if horizontal > CONFIG.VITESSE_MAX or montee > CONFIG.MONTEE_MAX then
								suspect = true
							end
						end
					end
					if suspect then
						local retour = e.dernierePos
						e.alertes += 1
						warn(string.format("[Obby] Mouvement suspect de %s (alerte %d)", joueur.Name, math.floor(e.alertes)))
						if e.alertes >= 4 then
							e.alertes = 0
							teleporter(joueur, cfCheckpoint(joueur))
							notifier(joueur, "⛔ Mouvement anormal détecté : retour au checkpoint", rgb(255, 120, 120))
						else
							teleporter(joueur, CFrame.new(retour + Vector3.new(0, 1, 0)))
						end
					else
						e.dernierePos = pos
						e.dernierT = maintenant
					end
				end
			end
		end
	end
end

-- Sauvegarde automatique
local function sauvegardeAuto()
	while true do
		task.wait(CONFIG.SAUVEGARDE_AUTO)
		for _, joueur in ipairs(Players:GetPlayers()) do
			task.spawn(sauvegarder, joueur, true)
			task.wait(0.5)
		end
	end
end

-- Sauvegarde à la fermeture du serveur
game:BindToClose(function()
	if not magasin then
		return
	end
	local restants = 0
	for _, joueur in ipairs(Players:GetPlayers()) do
		restants += 1
		task.spawn(function()
			sauvegarder(joueur, true)
			restants -= 1
		end)
	end
	local debut = os.clock()
	while restants > 0 and os.clock() - debut < 25 do
		task.wait(0.2)
	end
end)

--==========================================================================
-- LANCEMENT
--==========================================================================
Players.RespawnTime = CONFIG.TEMPS_REAPPARITION
StarterPlayer.CharacterUseJumpPower = true
StarterPlayer.CharacterJumpPower = CONFIG.PUISSANCE_SAUT
StarterPlayer.CharacterWalkSpeed = CONFIG.VITESSE_MARCHE

if CONFIG.SUPPRIMER_BASEPLATE then
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	for _, objet in ipairs(workspace:GetChildren()) do
		if objet:IsA("SpawnLocation") then
			objet:Destroy()
		end
	end
end

configurerEclairage()
creerLobby() -- le lobby d'abord : les joueurs peuvent apparaître tout de suite

Players.PlayerAdded:Connect(joueurArrive)
Players.PlayerRemoving:Connect(joueurPart)
for _, joueur in ipairs(Players:GetPlayers()) do
	task.spawn(joueurArrive, joueur)
end

RunService.Heartbeat:Connect(animer)
task.spawn(surveiller)
task.spawn(sauvegardeAuto)

-- Génération des 5 mondes
local debutGeneration = os.clock()
for w = 1, #MONDES do
	genererMonde(w)
end
print(string.format("[Obby] 5 mondes générés en %.1f s — %d objets mobiles, %d rotatifs, %d clignotants, %d pièces",
	os.clock() - debutGeneration, #mobiles, #rotateurs, #clignotants, #piecesAnim))
