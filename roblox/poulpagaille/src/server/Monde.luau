--!strict
-- Construit la station balnéaire de Port-Ventouse. Nord = -Z, mer = +Z.
local Formes = require(script.Parent.Formes)
local piece, bloc, cylindre, boule = Formes.piece, Formes.bloc, Formes.cylindre, Formes.boule

export type Monde = {
	modele: Model,
	apparitions: { CFrame },
	repaire: Vector3,
	bocal: CFrame,
	sortieBocal: CFrame,
	robot: CFrame,
	patrouille: { Vector3 },
	porteReserve: BasePart,
}

local rgb = Color3.fromRGB
local M = Enum.Material
local CREME, CORAIL, LAGON, MIEL = rgb(255, 241, 214), rgb(240, 110, 92), rgb(52, 150, 156), rgb(245, 190, 84)
local BOIS, BOIS_FONCE, SABLE, PIERRE = rgb(181, 132, 88), rgb(120, 82, 56), rgb(236, 208, 158), rgb(196, 186, 176)
local FEUILLE, METAL, ENCRE, VERRE = rgb(86, 152, 92), rgb(120, 128, 138), rgb(48, 38, 66), rgb(190, 232, 240)

local Monde = {}

local function groupe(parent: Instance, nom: string): Model
	local m = Instance.new("Model")
	m.Name = nom
	m.Parent = parent
	return m
end

-- Le client remplace les pièces du groupe par ce modèle Blender ; elles restent pour les collisions.
local function habiller(m: Model, nom: string, repere: CFrame, teinte: Color3?, echelle: number?)
	m:SetAttribute("Modele", nom)
	m:SetAttribute("Repere", repere)
	if teinte then
		m:SetAttribute("Teinte", teinte)
	end
	if echelle then
		m:SetAttribute("Echelle", echelle)
	end
end

-- Pièce qui reste visible sous l'habillage (lumière, vitre, écriteau, porte mobile).
local function garder(p: BasePart)
	p:SetAttribute("Garder", true)
end

-- Décor purement visuel : une pièce invisible porte le modèle.
local function ornement(parent: Instance, nom: string, cf: CFrame, echelle: number?)
	local m = groupe(parent, nom)
	local p = piece(m, "Repere", Vector3.one * 0.2, cf, CREME)
	p.Transparency, p.CanCollide, p.CanQuery, p.CanTouch = 1, false, false, false
	habiller(m, nom, cf, nil, echelle)
end

-- ---------------------------------------------------------------- objets à voler

local dessins: { [string]: (Model, number, number, number) -> BasePart } = {
	cornet = function(m, x, y, z)
		local base = cylindre(m, "Gaufre", 0.7, 1.3, x, y, z, rgb(214, 156, 88))
		boule(m, "Boule1", 1.2, x, y + 1.6, z, rgb(255, 182, 193))
		boule(m, "Boule2", 1, x, y + 2.4, z, rgb(176, 226, 190))
		return base
	end,
	sardines = function(m, x, y, z)
		local base = bloc(m, "Boite", 2, 0.7, 1.3, x, y, z, LAGON, M.Metal)
		bloc(m, "Etiquette", 1.4, 0.08, 0.8, x, y + 0.7, z, MIEL)
		return base
	end,
	bouee = function(m, x, y, z)
		local base = cylindre(m, "Fond", 1.4, 0.2, x, y + 0.3, z, CREME)
		base.Transparency = 1
		for i = 1, 12 do
			local cf = CFrame.new(x, y + 0.45, z) * CFrame.Angles(0, i * math.pi / 6, 0) * CFrame.new(0, 0, -1.3)
			piece(m, "Anneau", Vector3.new(0.85, 0.8, 0.8), cf, if i % 4 < 2 then CORAIL else CREME)
		end
		return base
	end,
	couronne = function(m, x, y, z)
		local base = cylindre(m, "Cercle", 2, 0.7, x, y, z, rgb(255, 200, 60), M.Metal)
		for i = 1, 6 do
			local a = i * math.pi / 3
			boule(m, "Perle", 0.55, x + math.cos(a) * 0.85, y + 1, z + math.sin(a) * 0.85, rgb(245, 235, 240))
		end
		return base
	end,
	ampoule = function(m, x, y, z)
		local base = cylindre(m, "Culot", 1.4, 1.2, x, y, z, METAL, M.Metal)
		local verre = boule(m, "Verre", 3, x, y + 2.4, z, rgb(255, 236, 160), M.Neon)
		garder(verre)
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Color = 30, 2, rgb(255, 230, 160)
		l.Parent = verre
		return base
	end,
	gramophone = function(m, x, y, z)
		local base = bloc(m, "Caisse", 2.4, 1.3, 2.4, x, y, z, BOIS_FONCE, M.Wood)
		cylindre(m, "Disque", 2, 0.15, x, y + 1.3, z, ENCRE)
		for i = 0, 3 do
			local d = 0.6 + i * 0.6
			local c = piece(m, "Pavillon", Vector3.new(0.5, d, d), CFrame.new(x, y + 2 + i * 0.4, z - 0.6 - i * 0.05) * CFrame.Angles(0, 0, math.pi / 2), rgb(226, 170, 70), M.Metal)
			c.Shape = Enum.PartType.Cylinder
		end
		return base
	end,
}

local function objet(parent: Instance, genre: string, nom: string, x: number, y: number, z: number)
	local m = groupe(parent, genre)
	m:SetAttribute("Objet", genre)
	local base = dessins[genre](m, x, y, z)
	m.PrimaryPart = base
	habiller(m, genre, CFrame.new(x, y, z))
	m:SetAttribute("Decalage", base.CFrame:ToObjectSpace(CFrame.new(x, y, z)))
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			p.CanCollide = false
			p.Massless = true
			if p ~= base then
				Formes.souder(base, p)
			end
		end
	end
	local invite = Formes.invite(base, "Prendre", "Chaparder", nom)
	if genre == "couronne" then
		invite.MaxActivationDistance = 5 -- sinon on la vole à travers le mur
	end
end

-- ---------------------------------------------------------------- décor

local function palmier(parent: Instance, x: number, z: number, h: number)
	local m = groupe(parent, "Palmier")
	habiller(m, "palmier", CFrame.new(x, 0, z) * CFrame.Angles(0, x, 0), nil, h / 14.5)
	for i = 0, 4 do
		cylindre(m, "Tronc", 1.7 - i * 0.15, h / 5 + 0.1, x + i * i * 0.12, i * h / 5, z, BOIS, M.Wood)
	end
	for i = 1, 7 do
		local cf = CFrame.new(x + 1.9, h, z) * CFrame.Angles(0, i * math.pi * 2 / 7, 0)
		for j, pente in { 8, -22 } do
			local bout = cf * CFrame.new(0, if j == 1 then 0.2 else -0.3, -2 - (j - 1) * 3.6) * CFrame.Angles(math.rad(pente), 0, 0)
			local p = piece(m, "Palme", Vector3.new(1.8 - j * 0.3, 0.25, 4), bout, FEUILLE)
			p.CanCollide = false
		end
	end
end

local function lampadaire(parent: Instance, x: number, z: number)
	local m = groupe(parent, "Lampadaire")
	habiller(m, "lampadaire", CFrame.new(x, 0, z))
	cylindre(m, "Mat", 0.6, 10, x, 0, z, LAGON, M.Metal)
	local globe = boule(m, "Globe", 1.9, x, 10.7, z, rgb(255, 226, 170), M.Neon)
	garder(globe)
	local l = Instance.new("PointLight")
	l.Range, l.Brightness, l.Color = 22, 1, rgb(255, 210, 150)
	l.Parent = globe
end

-- Boutique ouverte vers le sud, avec comptoir et store rayé.
local function echoppe(parent: Instance, nom: string, modele: string, x: number, z: number, l: number, couleur: Color3)
	local m = groupe(parent, nom)
	habiller(m, modele, CFrame.new(x, 0, z))
	bloc(m, "Plancher", l, 0.3, 12, x, 0, z, BOIS, M.WoodPlanks)
	bloc(m, "Fond", l, 11, 1, x, 0, z - 6, couleur)
	bloc(m, "Cote", 1, 11, 12, x - l / 2, 0, z, couleur)
	bloc(m, "Cote", 1, 11, 12, x + l / 2, 0, z, couleur)
	bloc(m, "Toit", l + 2, 1, 14, x, 11, z, CREME)
	bloc(m, "Comptoir", l - 7, 3, 2, x - 2, 0.3, z + 3, BOIS_FONCE, M.Wood)
	local n = math.floor(l / 2)
	for i = 1, n do
		local cf = CFrame.new(x - l / 2 + (i - 0.5) * l / n, 10, z + 8.2) * CFrame.Angles(math.rad(22), 0, 0)
		piece(m, "Store", Vector3.new(l / n, 0.3, 4.4), cf, if i % 2 == 0 then CREME else couleur)
	end
	local enseigne = bloc(m, "Enseigne", l - 2, 3, 0.6, x, 12, z + 6.4, CREME)
	garder(enseigne)
	Formes.panneau(enseigne, Enum.NormalId.Back, nom, ENCRE)
end

local function table_(parent: Instance, x: number, z: number)
	local m = groupe(parent, "Table")
	habiller(m, "table", CFrame.new(x, 0, z))
	cylindre(m, "Pied", 0.7, 2.8, x, 0, z, METAL, M.Metal)
	cylindre(m, "Plateau", 5, 0.4, x, 2.8, z, CREME)
	for _, c in { -1, 1 } do
		cylindre(m, "Tabouret", 1.8, 1.7, x + c * 4, 0, z, CORAIL)
	end
end

local function frites(parent: Instance, x: number, y: number, z: number)
	local m = groupe(parent, "Frites")
	habiller(m, "frites", CFrame.new(x, y, z))
	local b = bloc(m, "Barquette", 1.3, 0.9, 1, x, y, z, CORAIL)
	for i = 1, 6 do
		piece(m, "Frite", Vector3.new(0.18, 1.1, 0.18), CFrame.new(x - 0.5 + i * 0.15, y + 1.1, z + (i % 3 - 1) * 0.2) * CFrame.Angles(0, 0, math.rad((i - 3) * -7)), MIEL)
	end
	Formes.invite(b, "Frites", "Engloutir", "Frites")
end

local function transat(parent: Instance, x: number, z: number, couleur: Color3)
	local m = groupe(parent, "Transat")
	m:SetAttribute("Encrable", "transat")
	habiller(m, "transat", CFrame.new(x, 0, z), couleur)
	bloc(m, "Assise", 3, 0.4, 4, x, 1.2, z, couleur, M.Fabric)
	piece(m, "Dossier", Vector3.new(3, 0.4, 4), CFrame.new(x, 2.75, z - 3.3) * CFrame.Angles(math.rad(48), 0, 0), couleur, M.Fabric)
	for _, sx in { -1.4, 1.4 } do
		bloc(m, "Pied", 0.3, 1.2, 0.3, x + sx, 0, z + 1.6, BOIS)
		bloc(m, "Pied", 0.3, 1.2, 0.3, x + sx, 0, z - 1.6, BOIS)
	end
end

local function parasol(parent: Instance, x: number, z: number, couleur: Color3)
	local m = groupe(parent, "Parasol")
	habiller(m, "parasol", CFrame.new(x, 0, z), couleur)
	cylindre(m, "Mat", 0.4, 8, x, 0, z, CREME)
	for i = 0, 3 do
		cylindre(m, "Toile", 9 - i * 2.2, 0.5, x, 7.4 + i * 0.45, z, if i % 2 == 0 then couleur else CREME, M.Fabric)
	end
end

local function chateau(parent: Instance, x: number, z: number)
	local m = groupe(parent, "Chateau")
	habiller(m, "chateau", CFrame.new(x, 0, z) * CFrame.Angles(0, math.pi, 0))
	local base = bloc(m, "Base", 4, 1.4, 4, x, 0, z, rgb(222, 184, 126), M.Sand)
	for _, sx in { -1.6, 1.6 } do
		for _, sz in { -1.6, 1.6 } do
			cylindre(m, "Tour", 1.3, 2.6, x + sx, 0, z + sz, rgb(222, 184, 126), M.Sand)
		end
	end
	bloc(m, "Donjon", 1.6, 3.2, 1.6, x, 0, z, rgb(228, 192, 136), M.Sand)
	bloc(m, "Fanion", 0.9, 0.6, 0.1, x + 0.4, 4, z, CORAIL)
	bloc(m, "Hampe", 0.1, 1.6, 0.1, x, 3.2, z, BOIS)
	Formes.invite(base, "Chateau", "Écrabouiller", "Château de sable")
end

local function affiche(parent: Instance, x: number, z: number, angle: number)
	local m = groupe(parent, "Affiche")
	m:SetAttribute("Encrable", "affiche")
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(angle), 0)
	habiller(m, "affiche", cf)
	piece(m, "Pied", Vector3.new(0.5, 3, 0.5), cf * CFrame.new(-2, 1.5, 0), BOIS)
	piece(m, "Pied", Vector3.new(0.5, 3, 0.5), cf * CFrame.new(2, 1.5, 0), BOIS)
	piece(m, "Cadre", Vector3.new(6, 6, 0.4), cf * CFrame.new(0, 6, 0.1), BOIS_FONCE)
	local toile = piece(m, "Toile", Vector3.new(5.4, 5.4, 0.4), cf * CFrame.new(0, 6, -0.1), CREME)
	garder(toile)
	Formes.panneau(toile, Enum.NormalId.Front, "VOTEZ\nMAIRE BIGORNEAU\nUne ville propre !", LAGON)
end

local function musee(parent: Instance): BasePart
	local m = groupe(parent, "Musee")
	habiller(m, "musee", CFrame.new(-62, 0, -70))
	local x0, x1, z0, z1 = -86, -38, -86, -54
	local mur = rgb(232, 206, 186)
	bloc(m, "Sol", 48, 0.3, 32, -62, 0, -70, rgb(206, 192, 200), M.Marble)
	bloc(m, "Nord", 49, 14, 1, -62, 0, z0, mur)
	bloc(m, "Ouest", 1, 14, 32, x0, 0, -70, mur)
	bloc(m, "Est", 1, 14, 32, x1, 0, -70, mur)
	bloc(m, "Sud", 18.5, 14, 1, -77, 0, z1, mur)
	bloc(m, "Sud", 18.5, 14, 1, -47, 0, z1, mur)
	bloc(m, "Linteau", 12, 4, 1, -62, 10, z1, mur)
	bloc(m, "Toit", 52, 1.2, 35, -62, 14, -70, LAGON)
	for i = 0, 5 do
		cylindre(m, "Colonne", 1.8, 14, -82 + i * 8, 0, -51, CREME, M.Marble)
	end
	bloc(m, "Portique", 48, 1.2, 5, -62, 14, -51.5, CREME)
	local e = bloc(m, "Enseigne", 26, 3, 0.6, -62, 15.2, -49.4, CREME)
	garder(e)
	Formes.panneau(e, Enum.NormalId.Back, "Musée des Marées", ENCRE)
	-- salle d'exposition
	for i, c in { CORAIL, MIEL, FEUILLE } do
		local x = -64 + i * 6
		bloc(m, "Socle", 2.6, 3, 2.6, x, 0.3, -79, CREME, M.Marble)
		boule(m, "Coquillage", 2, x, 4.2, -79, c)
	end
	for _, x in { -60, -46 } do
		local plafond = bloc(m, "Plafonnier", 4, 0.3, 4, x, 13.6, -68, rgb(255, 236, 200), M.Neon)
		garder(plafond)
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Color = 26, 1.2, rgb(255, 226, 180)
		l.Parent = plafond
	end
	-- réserve
	bloc(m, "Cloison", 14, 14, 1, -79, 0, -72, METAL, M.Metal)
	bloc(m, "Cloison", 1, 14, 4, -72, 0, -84, METAL, M.Metal)
	bloc(m, "Cloison", 1, 14, 4, -72, 0, -74, METAL, M.Metal)
	bloc(m, "Cloison", 1, 6, 6, -72, 8, -79, METAL, M.Metal)
	local porte = bloc(m, "PorteReserve", 0.8, 8, 6, -72, 0, -79, CORAIL, M.DiamondPlate)
	garder(porte)
	bloc(m, "Socle", 3, 3, 3, -80, 0.3, -79, CREME, M.Marble)
	-- levier
	bloc(m, "Boitier", 1.6, 3, 1, -43, 3, -55, METAL, M.Metal)
	local manche = bloc(m, "Levier", 0.4, 2, 0.4, -43, 4.5, -56, CORAIL)
	Formes.invite(manche, "Levier", "Actionner", "Levier de la réserve")
	-- bouton intérieur, pour ne pas rester enfermé
	local bouton = bloc(m, "BoutonInterieur", 0.5, 1.2, 1.2, -72.8, 4, -84, FEUILLE, M.Neon)
	garder(bouton)
	Formes.invite(bouton, "Levier", "Ouvrir", "Sortie").MaxActivationDistance = 5
	return porte
end

local function phare(parent: Instance)
	local m = groupe(parent, "Phare")
	local x, z = 88, 12
	habiller(m, "phare", CFrame.new(x, 0, z))
	for i = 0, 4 do
		cylindre(m, "Tour", 14, 8, x, i * 8, z, if i % 2 == 0 then CREME else CORAIL)
	end
	for i = 1, 40 do
		local cf = CFrame.new(x, i - 0.5, z) * CFrame.Angles(0, math.rad(i * 18), 0) * CFrame.new(9, 0, 0)
		piece(m, "Marche", Vector3.new(5, 1, 4), cf, BOIS, M.WoodPlanks)
	end
	for i = 1, 4 do
		local a = i * math.pi / 2 + math.pi / 4
		cylindre(m, "Poteau", 0.6, 9, x + math.cos(a) * 6, 40, z + math.sin(a) * 6, LAGON, M.Metal)
	end
	for i = 0, 3 do
		cylindre(m, "Toit", 15 - i * 4, 1.4, x, 49 + i * 1.4, z, LAGON)
	end
	cylindre(m, "Socle", 3, 1.5, x, 40, z, METAL, M.Metal)
end

local function jetee(parent: Instance)
	local m = groupe(parent, "Jetee")
	habiller(m, "jetee", CFrame.new(48, 0, 40))
	for i = 0, 17 do
		bloc(m, "Planche", 18, 1, 4.9, 48, -1, 42.5 + i * 5, if i % 2 == 0 then BOIS else rgb(170, 122, 80), M.WoodPlanks)
	end
	for i = 0, 5 do
		for _, x in { 40, 56 } do
			cylindre(m, "Pilier", 1.4, 16, x, -13, 48 + i * 15, BOIS_FONCE, M.Wood)
			garder(boule(m, "Lampion", 1, x, 3.3, 48 + i * 15, rgb(255, 196, 120), M.Neon))
		end
	end
	-- grande roue : le client la fait tourner
	local axe = CFrame.new(54.5, 17.5, 92)
	local roue = groupe(m, "Roue")
	habiller(roue, "roue", axe)
	piece(roue, "Axe", Vector3.new(3, 2, 2), axe, METAL)
	ornement(m, "roue_pied", axe)
	for _, sx in { -2, 2 } do
		for _, sz in { -5, 5 } do
			bloc(m, "Bequille", 1, 6, 1, 54.5 + sx, 0, 92 + sz, LAGON)
		end
	end
	for i = 1, 8 do
		local a = i * math.pi / 4
		local cf = axe * CFrame.new(0, math.cos(a) * 14, math.sin(a) * 14)
		local nacelle = groupe(m, "Nacelle")
		habiller(nacelle, "nacelle", cf, ({ CORAIL, LAGON, MIEL })[i % 3 + 1])
		nacelle:SetAttribute("Orbite", i)
		local p = piece(nacelle, "Cabine", Vector3.new(2.6, 2.4, 2.6), cf * CFrame.new(0, -3, 0), MIEL)
		p.CanCollide = false
	end
	-- feu d'artifice
	m = groupe(parent, "Artifice")
	habiller(m, "artifice", CFrame.new(48, 0, 124))
	local caisse = bloc(m, "Caisse", 5, 1.6, 3, 48, 0, 124, BOIS_FONCE, M.Wood)
	for i = 0, 2 do
		cylindre(m, "Fusee", 0.9, 2.6, 46.5 + i * 1.5, 1.6, 124, ({ CORAIL, MIEL, LAGON })[i + 1])
	end
	Formes.invite(caisse, "Artifice", "Allumer la mèche", "Feu d'artifice", 1.5)
end

local function repaire(parent: Instance, x: number, z: number)
	local m = groupe(parent, "Repaire")
	habiller(m, "repaire", CFrame.new(x, 0, z))
	local roche = rgb(142, 122, 142)
	for i = 0, 8 do
		local a = math.rad(70 + i * 27.5) -- ouvert vers l'est
		local r = boule(m, "Rocher", 8 + (i % 3) * 1.5, x + math.cos(a) * 12, 2.5, z + math.sin(a) * 12, roche, M.Rock)
		r.CFrame *= CFrame.Angles(i, i * 2, 0)
	end
	local tapis = cylindre(m, "Tapis", 18, 0.2, x, 0, z, LAGON, M.Fabric)
	tapis.CanCollide = false
	for i = 1, 14 do
		boule(m, "Perle", 0.8 + (i % 3) * 0.2, x - 7 + (i % 4) * 0.8, 0.5 + (i // 7) * 0.6, z - 1.6 + (i % 5) * 0.8, rgb(248, 236, 242))
	end
	local mat = groupe(parent, "Drapeau")
	cylindre(mat, "Mat", 0.5, 17, x - 12, 0, z, BOIS)
	local d = bloc(mat, "Toile", 0.3, 5, 9, x - 12, 12, z + 4.7, CORAIL, M.Fabric)
	Formes.panneau(d, Enum.NormalId.Right, "REPAIRE", CREME)
end

local function bocal(parent: Instance, x: number, z: number)
	local m = groupe(parent, "Bocal")
	habiller(m, "bocal", CFrame.new(x, 0, z))
	cylindre(m, "Socle", 14, 1, x, 0, z, METAL, M.Metal)
	for i = 1, 12 do
		local cf = CFrame.new(x, 7, z) * CFrame.Angles(0, i * math.pi / 6, 0) * CFrame.new(0, 0, -6)
		local v = piece(m, "Verre", Vector3.new(3.4, 12, 0.5), cf, VERRE, M.Glass)
		v.Transparency = 0.65
		garder(v)
	end
	cylindre(m, "Couvercle", 13.5, 1, x, 13, z, CORAIL)
	local bouton = bloc(m, "Borne", 1.6, 3.4, 1.6, x + 9, 0, z + 5, LAGON)
	boule(m, "Bouton", 1, x + 9, 3.6, z + 5, CORAIL, M.Neon)
	local i = Formes.invite(bouton, "Liberer", "Libérer les poulpes", "Bocal", 2)
	i.Enabled = false
	i.Name = "InviteBocal"
end

function Monde.construire(): Monde
	local modele = Instance.new("Model")
	modele.Name = "Monde"
	local decor = groupe(modele, "Decor")
	local objets = groupe(modele, "Objets")

	-- sols
	bloc(decor, "Place", 220, 4, 120, 0, -4, -50, rgb(214, 196, 178), M.Cobblestone)
	bloc(decor, "Plage", 220, 4, 30, 0, -4, 25, SABLE, M.Sand)
	local pente = Instance.new("WedgePart")
	pente.Name = "Pente"
	pente.Size = Vector3.new(220, 12, 40)
	pente.CFrame = CFrame.new(0, -6, 60) * CFrame.Angles(0, math.pi, 0)
	pente.Color, pente.Material, pente.Anchored = SABLE, M.Sand, true
	pente.Parent = decor
	bloc(decor, "FondMarin", 220, 4, 90, 0, -16, 125, rgb(206, 184, 146), M.Sand)
	-- limites invisibles
	for _, b in { { 2, 280, -111, 30 }, { 2, 280, 111, 30 }, { 224, 2, 0, -111 }, { 224, 2, 0, 169 } } do
		local mur = bloc(decor, "Limite", b[1], 90, b[2], b[3], -16, b[4], CREME)
		mur.Transparency = 1
	end
	for _, b in { { 3, 120, -109, -50 }, { 3, 120, 109, -50 }, { 220, 3, 0, -109 } } do
		local m = groupe(decor, "Haie")
		m:SetAttribute("Masquer", true)
		bloc(m, "Haie", b[1], 7, b[2], b[3], 0, b[4], FEUILLE, M.Grass)
		local long = math.max(b[1], b[2])
		for i = 0, long / 10 - 1 do
			local d = -long / 2 + 5 + i * 10
			local cf = if b[1] > b[2] then CFrame.new(b[3] + d, 0, b[4]) else CFrame.new(b[3], 0, b[4] + d) * CFrame.Angles(0, math.pi / 2, 0)
			ornement(m, "haie", cf * CFrame.Angles(0, if i % 2 == 0 then 0 else math.pi, 0), 1.15)
		end
	end

	-- place et fontaine
	cylindre(decor, "Dallage", 46, 0.15, 0, 0, -22, CREME, M.Slate)
	local fontaine = groupe(decor, "Fontaine")
	habiller(fontaine, "fontaine", CFrame.new(0, 0, -22) * CFrame.Angles(0, math.pi, 0))
	cylindre(fontaine, "Bassin", 16, 1.8, 0, 0, -22, PIERRE, M.Marble)
	cylindre(fontaine, "Eau", 14, 0.3, 0, 1.7, -22, rgb(110, 196, 214), M.Glass)
	cylindre(fontaine, "Colonne", 2, 6, 0, 1.8, -22, PIERRE, M.Marble)
	cylindre(fontaine, "Vasque", 7, 0.8, 0, 6, -22, PIERRE, M.Marble)
	boule(fontaine, "Sommet", 2.4, 0, 8, -22, LAGON, M.Marble)

	-- bâtiments
	local porte = musee(decor)
	echoppe(decor, "Glaces Banquise", "glacier", 28, -72, 22, rgb(240, 158, 170))
	echoppe(decor, "Café de la Houle", "cafe", -8, -78, 26, MIEL)
	echoppe(decor, "Poissonnerie Arête", "poissonnerie", 72, -76, 28, LAGON)
	phare(decor)
	jetee(decor)
	bocal(decor, 48, -96)

	-- kiosque à musique
	local kiosque = groupe(decor, "Kiosque")
	habiller(kiosque, "kiosque", CFrame.new(74, 0, -32))
	cylindre(kiosque, "Estrade", 22, 1, 74, 0, -32, CREME, M.WoodPlanks)
	for i = 1, 8 do
		local a = i * math.pi / 4 + math.pi / 8
		cylindre(kiosque, "Poteau", 0.7, 10, 74 + math.cos(a) * 9.5, 1, -32 + math.sin(a) * 9.5, CORAIL)
	end
	for i = 0, 4 do
		cylindre(kiosque, "Toit", 24 - i * 5, 1, 74, 11 + i, -32, if i % 2 == 0 then CORAIL else CREME)
	end

	-- cabines de plage
	for i = 0, 4 do
		local x, c = -44 + i * 10, ({ CORAIL, LAGON, MIEL })[i % 3 + 1]
		local cabine = groupe(decor, "Cabine")
		habiller(cabine, "cabine", CFrame.new(x, 0, 13), c)
		bloc(cabine, "Cabine", 7, 9, 7, x, 0, 13, c, M.WoodPlanks)
		bloc(cabine, "PorteCabine", 3.4, 6.5, 0.3, x, 0, 16.6, CREME, M.WoodPlanks)
		bloc(cabine, "ToitCabine", 8.4, 0.8, 8.4, x, 9, 13, CREME)
	end

	-- cloche du port
	local porche = groupe(decor, "Cloche")
	habiller(porche, "cloche", CFrame.new(30.5, 0, 34))
	bloc(porche, "Pied", 0.8, 10, 0.8, 27, 0, 34, BOIS_FONCE, M.Wood)
	bloc(porche, "Pied", 0.8, 10, 0.8, 34, 0, 34, BOIS_FONCE, M.Wood)
	bloc(porche, "Poutre", 9, 0.8, 1, 30.5, 10, 34, BOIS_FONCE, M.Wood)
	cylindre(porche, "Couronnement", 2, 1.4, 30.5, 8.4, 34, MIEL, M.Metal)
	local cl = cylindre(porche, "Robe", 3.2, 2, 30.5, 6.4, 34, MIEL, M.Metal)
	Formes.invite(cl, "Cloche", "Sonner", "Cloche du port")

	-- végétation, lampadaires, caisses où se cacher
	for _, p in { { -26, -40, 15 }, { 26, -40, 17 }, { -28, -4, 16 }, { 28, -4, 14 }, { -100, -30, 18 }, { 100, -50, 16 }, { 0, 22, 13 }, { 66, 28, 15 }, { -98, 6, 16 }, { 8, -98, 15 } } do
		palmier(decor, p[1], p[2], p[3])
	end
	for _, p in { { -16, -42 }, { 16, -42 }, { -16, -2 }, { 16, -2 }, { -50, -20 }, { 50, -20 }, { 48, -58 }, { -30, -60 } } do
		lampadaire(decor, p[1], p[2])
	end
	for _, p in { { -42, -34 }, { -70, -28 }, { 42, -6 }, { 50, -44 }, { 96, -90 }, { -24, -92 }, { 62, 8 }, { -60, -6 } } do
		for _, q in { { 5, 0, 0 }, { 4, 4.8, 1 } } do
			local caisse = groupe(decor, "Caisse")
			habiller(caisse, "caisse", CFrame.new(p[1] + q[2], 0, p[2] + q[3]), nil, q[1] / 5)
			bloc(caisse, "Caisse", q[1], q[1], q[1], p[1] + q[2], 0, p[2] + q[3], BOIS, M.WoodPlanks)
		end
	end
	affiche(decor, -34, -28, 270)
	affiche(decor, 38, -28, 90)
	affiche(decor, -10, 4, 0)
	affiche(decor, 12, -52, 180)

	-- plage
	for i, x in { -52, -38, -24, -6, 6, 18, 72 } do
		transat(decor, x, 30, ({ CORAIL, LAGON, MIEL })[i % 3 + 1])
		if i % 2 == 1 then
			parasol(decor, x + 4, 29, ({ LAGON, MIEL, CORAIL })[i % 3 + 1])
		end
	end
	for _, p in { { -45, 36 }, { -31, 37 }, { -13, 36 }, { 0, 37 }, { 12, 36 }, { 64, 36 } } do
		chateau(decor, p[1], p[2])
	end

	-- petits décors
	for i = 0, 3 do
		local a = math.pi / 4 + i * math.pi / 2
		local x, z = math.cos(a) * 19, -22 + math.sin(a) * 19
		local bac = groupe(decor, "Jardiniere")
		habiller(bac, "jardiniere", CFrame.new(x, 0, z))
		cylindre(bac, "Bac", 5.2, 1.6, x, 0, z, PIERRE)
		local b = i * math.pi / 2
		local cf = CFrame.new(math.cos(b) * 15, 0, -22 + math.sin(b) * 15) * CFrame.Angles(0, math.pi / 2 - b, 0)
		local banc = groupe(decor, "Banc")
		habiller(banc, "banc", cf)
		piece(banc, "Assise", Vector3.new(6, 1.8, 2), cf * CFrame.new(0, 0.9, 0), BOIS)
	end
	for _, p in { { -55, 52, 1.6 }, { -20, 60, 2 }, { 20, 56, 1.4 }, { 88, 58, 1.8 }, { -90, 62, 2.2 } } do
		local roc = groupe(decor, "Rocher")
		local y = -(p[2] - 40) * 0.3
		habiller(roc, "rocher", CFrame.new(p[1], y, p[2]) * CFrame.Angles(0, p[1], 0), nil, p[3])
		bloc(roc, "Rocher", 5 * p[3], 2.2 * p[3], 3.6 * p[3], p[1], y, p[2], PIERRE, M.Rock)
	end
	for i, p in { { -60, 34 }, { -18, 38 }, { 28, 39 }, { 78, 38 }, { -36, 39 }, { 6, 39 } } do
		ornement(decor, "coquillages", CFrame.new(p[1], 0, p[2]) * CFrame.Angles(0, i * 1.3, 0))
	end
	for _, p in { { 34, 66, 0.3 }, { 64, 78, -0.6 }, { -40, 80, 1.1 } } do
		ornement(decor, "barque", CFrame.new(p[1], -2.7, p[2]) * CFrame.Angles(0, p[3], 0), 1.3)
	end
	for i, p in { { 40, 3.8, 63 }, { 56, 3.8, 108 }, { -8, 12.7, -72 }, { -44, 12.1, 13 }, { 26, 11, 34 }, { -5, 2.1, -18 }, { 60, 0, 34 } } do
		ornement(decor, "mouette", CFrame.new(p[1], p[2], p[3]) * CFrame.Angles(0, i * 2.1, 0))
	end

	-- café
	for i, p in { { -20, -60 }, { -8, -58 }, { 4, -62 } } do
		table_(decor, p[1], p[2])
		frites(decor, p[1] - 1.2, 3.2, p[2])
		frites(decor, p[1] + 1.2, 3.2, p[2] + (i - 2) * 0.5)
	end
	frites(decor, -14, 3.3, -75)
	frites(decor, -8, 3.3, -75)

	-- butin
	for i = 0, 2 do
		objet(objets, "cornet", "Cornet de glace", 21 + i * 4, 3.3, -69)
	end
	objet(objets, "cornet", "Cornet de glace", 4, 3.2, -61.2)
	objet(objets, "cornet", "Cornet de glace", 36, 0.3, -74)
	for i = 0, 3 do
		objet(objets, "sardines", "Boîte de sardines", 62 + i * 5, 3.3, -73)
	end
	objet(objets, "sardines", "Boîte de sardines", 62, 0.3, -79)
	objet(objets, "sardines", "Boîte de sardines", 82, 0.3, -79)
	objet(objets, "bouee", "Bouée", -30, 0, 26)
	objet(objets, "bouee", "Bouée", 24, 0, 26)
	objet(objets, "bouee", "Bouée", 43, 0, 80)
	objet(objets, "couronne", "Couronne", -80, 3.3, -79)
	objet(objets, "ampoule", "Ampoule du phare", 88, 41.5, 12)
	objet(objets, "gramophone", "Gramophone", 74, 1, -32)

	-- repaire
	local rx, rz = -82, 24
	repaire(decor, rx, rz)
	local apparitions = {}
	for i = 0, 3 do
		table.insert(apparitions, CFrame.new(rx - 2 + (i % 2) * 5, 4, rz - 3 + (i // 2) * 6) * CFrame.Angles(0, -math.pi / 2, 0))
	end

	local v = Vector3.new
	return {
		modele = modele,
		apparitions = apparitions,
		repaire = v(rx, 0, rz),
		bocal = CFrame.new(48, 4, -96),
		sortieBocal = CFrame.new(48, 4, -84),
		robot = CFrame.new(0, 5, -42),
		patrouille = {
			v(0, 0, -44), v(-40, 0, -44), v(-62, 0, -62), v(-46, 0, -10), v(-30, 0, 22),
			v(12, 0, 24), v(48, 0, 30), v(60, 0, -10), v(74, 0, -50), v(72, 0, -62), v(28, 0, -58), v(-8, 0, -50),
		},
		porteReserve = porte,
	}
end

-- À appeler une seule fois : mer et ambiance.
function Monde.ambiance()
	workspace.Terrain:FillBlock(CFrame.new(0, -7, 104), Vector3.new(220, 10, 128), M.Water)
	workspace.Terrain.WaterColor = rgb(44, 140, 158)
	workspace.Terrain.WaterTransparency = 0.6

	local lumiere = game:GetService("Lighting")
	lumiere.ClockTime = 17.2
	lumiere.GeographicLatitude = 30
	lumiere.Brightness = 2.4
	lumiere.Ambient = rgb(120, 100, 116)
	lumiere.OutdoorAmbient = rgb(150, 126, 134)
	local air = Instance.new("Atmosphere")
	air.Density, air.Haze, air.Glare = 0.28, 1.6, 0.4
	air.Color, air.Decay = rgb(255, 214, 184), rgb(232, 138, 118)
	air.Parent = lumiere
	local eclat = Instance.new("BloomEffect")
	eclat.Intensity, eclat.Size, eclat.Threshold = 0.4, 20, 1.4
	eclat.Parent = lumiere
end

return Monde
