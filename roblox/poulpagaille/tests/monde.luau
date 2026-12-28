-- Lancer depuis le dossier du projet : lune run tests/monde
-- Construit la carte hors de Roblox et vérifie que chaque mission est faisable.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local serde = require("@lune/serde")

local env = { Instance = roblox.Instance, Enum = roblox.Enum, script = { Parent = { Formes = "Formes" } } }
for _, nom in { "CFrame", "Color3", "Vector3", "Vector2", "UDim2", "UDim" } do
	env[nom] = (roblox :: any)[nom]
end
local cache = {}
env.require = function(nom)
	return cache[nom]
end
local function charger(chemin: string): any
	return luau.load(fs.readFile(chemin), { debugName = chemin, environment = env, injectGlobals = true })()
end
cache.Formes = charger("src/server/Formes.luau")
local Missions = charger("src/shared/Missions.luau")
local Config = charger("src/shared/Config.luau")
local monde = charger("src/server/Monde.luau").construire()
local poulpe = charger("src/server/Poulpe.luau").fabriquer(Config.Teintes[1].couleur)
env.game = { GetService = function()
	return { WaitForChild = function() return { Config = "Config" } end }
end }
cache.Config = Config
local astik = charger("src/server/Robot.luau").fabriquer()

local stock: { [string]: number } = {}
local function compter(cle: string)
	stock[cle] = (stock[cle] or 0) + 1
end
local actions = { Frites = "frites", Chateau = "chateau", Cloche = "cloche", Artifice = "artifice" }
local pieces = 0
for _, d in monde.modele:GetDescendants() do
	if d:IsA("BasePart") then
		pieces += 1
	end
	local objet, encrable, action = d:GetAttribute("Objet"), d:GetAttribute("Encrable"), d:GetAttribute("Action")
	if objet then
		assert(Config.Objets[objet], "objet inconnu : " .. objet)
		assert(d.PrimaryPart, "objet sans PrimaryPart : " .. objet)
		compter("depot:" .. objet)
	end
	if encrable then
		compter("encre:" .. encrable)
	end
	if action and actions[action] then
		compter(actions[action])
	end
end
stock["encre:robot"] = math.huge
for _, m in Missions.CATALOGUE do
	assert((stock[m.evenement] or 0) >= m.but, `mission impossible : {m.texte} ({stock[m.evenement] or 0}/{m.but})`)
end

local liste = Missions.tirer(6, function(n) return math.random(1, n) end)
assert(#liste == 6)
for _, m in liste do
	assert(not Missions.toutesFinies(liste))
	for _ = 1, m.but do
		assert(Missions.avancer(liste, m.evenement) == m)
	end
	assert(Missions.avancer(liste, m.evenement) == nil, "mission dépassée")
end
assert(Missions.toutesFinies(liste))
print(`OK : {#Missions.CATALOGUE} missions faisables, {pieces} pièces dans la carte`)

-- Modèles Blender : tous ceux utilisés existent et se décodent correctement.
local Lecteur = charger("src/shared/Lecteur.luau")
local function lireModele(nom: string)
	local dossier = `src/modeles/{nom}/`
	local parties = {}
	local morceaux = {}
	for _, fichier in fs.readDir(dossier) do
		local p = string.match(fichier, "^(P%d+)%.luau$")
		if p then
			morceaux[p] = luau.load(fs.readFile(dossier .. fichier))()
		end
	end
	env.script = morceaux
	env.require = function(x)
		return x
	end
	for _, partie in charger(dossier .. "init.luau") do
		local g = Lecteur.lire(partie.donnees)
		for i = 1, #g.triangles, 9 do
			for k = 0, 8 do
				local max = #(if k < 3 then g.sommets elseif k < 6 then g.normales else g.couleurs) / 3
				assert(g.triangles[i + k] <= max, "indice hors limites : " .. nom)
			end
		end
		table.insert(parties, { g = g, teinte = partie.teinte })
	end
	return parties
end
local modeles, poses, visibles = {}, {}, {}
local function pose(nom: string, cf, echelle: number?, teinte)
	modeles[nom] = modeles[nom] or lireModele(nom)
	table.insert(poses, { n = nom, c = { cf:GetComponents() }, e = echelle or 1, k = if teinte then { teinte.R, teinte.G, teinte.B } else nil })
end
local function piece(d, cf)
	if d.Transparency < 1 then
		table.insert(visibles, { n = d.Name, f = if d.ClassName == "WedgePart" then "Wedge" else d.Shape.Name, s = { d.Size.X, d.Size.Y, d.Size.Z }, c = { cf:GetComponents() }, k = { d.Color.R, d.Color.G, d.Color.B }, t = d.Transparency, e = d.Material.Name == "Neon" })
	end
end
for _, d in monde.modele:GetDescendants() do
	if d:GetAttribute("Modele") then
		pose(d:GetAttribute("Modele"), d:GetAttribute("Repere"), d:GetAttribute("Echelle"), d:GetAttribute("Teinte"))
	elseif d:IsA("BasePart") then
		local p = d.Parent
		if d:GetAttribute("Garder") or not (p:GetAttribute("Modele") or p:GetAttribute("Masquer")) then
			piece(d, d.CFrame)
		end
	end
end
local CF = env.CFrame
local corail = Config.Teintes[1].couleur
for i, ou in { CF.new(-9, 2.15, -4) * CF.Angles(0, math.rad(200), 0), CF.new(-15, 2.15, -7) * CF.Angles(0, math.rad(150), 0) } do
	local teinte = if i == 1 then corail else Config.Teintes[2].couleur
	pose("poulpe_corps", ou, 1, teinte)
	pose("poulpe_yeux", ou)
	for _, d in poulpe:GetChildren() do
		if d.Name == "Tentacule" or d.Name == "Bout" then
			pose("poulpe_" .. string.lower(d.Name), ou * d.CFrame, 1, teinte)
		end
	end
end
local ouRobot = CF.new(4, 2.7, -6) * CF.Angles(0, math.rad(130), 0)
pose("robot", ouRobot)
for _, n in { "Visiere", "Gyrophare" } do
	local p = astik:FindFirstChild(n)
	piece(p, ouRobot * p.CFrame)
end
print(`OK : {#poses} modèles Blender posés`)

-- Option : exporter la scène pour un aperçu.
if process.args[1] then
	fs.writeFile(process.args[1], serde.encode("json", { visibles = visibles, poses = poses, modeles = modeles }))
end
