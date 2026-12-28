-- lune run tests/apercu Poulpagaille.rbxlx
-- Ajoute la carte simplifiée au fichier, pour la voir dans Studio sans lancer le jeu.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local env = { Instance = roblox.Instance, Enum = roblox.Enum, script = { Parent = { Formes = "Formes" } } }
for _, nom in { "CFrame", "Color3", "Vector3", "Vector2", "UDim2", "UDim" } do
	env[nom] = (roblox :: any)[nom]
end
local Formes
env.require = function()
	return Formes
end
local function charger(chemin: string): any
	return luau.load(fs.readFile(chemin), { debugName = chemin, environment = env, injectGlobals = true })()
end
Formes = charger("src/server/Formes.luau")
local modele = charger("src/server/Monde.luau").construire().modele
modele.Name = "Apercu"

local fichier = process.args[1]
local jeu = roblox.deserializePlace(fs.readFile(fichier))
local espace = jeu:GetService("Workspace")
modele.Parent = espace
local mer = Formes.bloc(modele, "Mer", 220, 0.2, 128, 0, -2.2, 104, env.Color3.fromRGB(44, 140, 158), roblox.Enum.Material.Glass)
mer.Transparency = 0.35
local camera = roblox.Instance.new("Camera")
camera.CFrame = env.CFrame.lookAt(env.Vector3.new(-70, 75, 120), env.Vector3.new(0, 0, -15))
camera.Parent = espace
espace.CurrentCamera = camera
fs.writeFile(fichier, roblox.serializePlace(jeu, true))
print("Aperçu ajouté")
