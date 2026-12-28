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

-- Option : exporter la géométrie pour un aperçu.
if process.args[1] then
	local sortie = {}
	local function exporter(racine, groupe, decalage)
		for _, d in racine:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 then
				local cf = decalage * d.CFrame
				local forme = if d.ClassName == "WedgePart" then "Wedge" elseif d:FindFirstChildOfClass("SpecialMesh") then "Ball" else d.Shape.Name
				table.insert(sortie, { g = groupe, n = d.Name, f = forme, s = { d.Size.X, d.Size.Y, d.Size.Z }, c = { cf:GetComponents() }, k = { d.Color.R, d.Color.G, d.Color.B }, t = d.Transparency, e = d.Material.Name == "Neon" })
			end
		end
	end
	local CF = env.CFrame
	exporter(monde.modele, "monde", CF.new())
	exporter(poulpe, "poulpe", CF.new(-8, 2.15, -8) * CF.Angles(0, math.rad(200), 0))
	exporter(astik, "robot", CF.new(4, 2.7, -8) * CF.Angles(0, 0, 0))
	fs.writeFile(process.args[1], serde.encode("json", sortie))
end
