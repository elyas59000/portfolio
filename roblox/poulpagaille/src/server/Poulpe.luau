--!strict
-- Fabrique le personnage des joueurs et gère son apparence.
local Formes = require(script.Parent.Formes)

local Poulpe = {}

local BLANC = Color3.fromRGB(255, 255, 255)
local NOIR = Color3.fromRGB(35, 28, 48)
local SABLE = Color3.fromRGB(214, 190, 150)

function Poulpe.fabriquer(couleur: Color3): Model
	local modele = Instance.new("Model")
	modele.Name = "StarterCharacter"

	local racine = Formes.piece(modele, "HumanoidRootPart", Vector3.new(2, 2, 2), CFrame.new(), couleur)
	racine.Transparency = 1
	modele.PrimaryPart = racine
	modele:SetAttribute("Personnage", "poulpe")

	local function fixer(p: BasePart, peau: boolean)
		p.CanCollide = false
		p.Massless = true
		if peau then
			p:SetAttribute("Peau", true)
		end
	end
	local function coller(p: BasePart, peau: boolean)
		fixer(p, peau)
		Formes.souder(racine, p)
	end

	coller(Formes.ovale(modele, "Head", Vector3.new(3, 3.5, 3.1), CFrame.new(0, 1.2, 0.25) * CFrame.Angles(math.rad(12), 0, 0), couleur), true)
	coller(Formes.ovale(modele, "Jupe", Vector3.new(2.7, 1.6, 2.7), CFrame.new(0, -0.3, 0), couleur), true)
	for _, cote in { -1, 1 } do
		coller(Formes.boule(modele, "Oeil", 1, cote * 0.72, 0.85, -1.15, BLANC), false)
		coller(Formes.boule(modele, "Pupille", 0.5, cote * 0.7, 0.85, -1.5, NOIR), false)
	end
	coller(Formes.boule(modele, "Siphon", 0.7, 0, 0.1, -1.3, couleur), true)

	for i = 1, 8 do
		local angle = (i - 0.5) * math.pi / 4
		local haut = Formes.ovale(modele, "Tentacule", Vector3.new(0.8, 0.8, 1.9), CFrame.new(), couleur)
		local bout = Formes.ovale(modele, "Bout", Vector3.new(0.55, 0.55, 1.7), CFrame.new(), couleur)
		fixer(haut, true)
		fixer(bout, true)

		local m1 = Instance.new("Motor6D")
		m1.Name = "Hanche" .. i
		m1.Part0 = racine
		m1.Part1 = haut
		m1.C0 = CFrame.Angles(0, angle, 0) * CFrame.new(0, -0.6, -0.7) * CFrame.Angles(math.rad(-48), 0, 0)
		m1.C1 = CFrame.new(0, 0, 0.75)
		m1.Parent = racine

		local m2 = Instance.new("Motor6D")
		m2.Name = "Bout" .. i
		m2.Part0 = haut
		m2.Part1 = bout
		m2.C0 = CFrame.new(0, 0, -0.75) * CFrame.Angles(math.rad(42), 0, 0)
		m2.C1 = CFrame.new(0, 0, 0.65)
		m2.Parent = haut

		haut.CFrame = racine.CFrame * m1.C0 * m1.C1:Inverse()
		bout.CFrame = haut.CFrame * m2.C0 * m2.C1:Inverse()
	end

	local humanoide = Instance.new("Humanoid")
	humanoide.RigType = Enum.HumanoidRigType.R15
	humanoide.AutomaticScalingEnabled = false
	humanoide.RequiresNeck = false
	humanoide.HipHeight = 1.15
	humanoide.UseJumpPower = true
	humanoide.Parent = modele

	for _, p in modele:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
		end
	end
	return modele
end

function Poulpe.habiller(personnage: Instance, couleur: Color3, camoufle: boolean)
	for _, p in personnage:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			p.Transparency = if camoufle then 0.8 else 0
			if p:GetAttribute("Peau") then
				p.Color = if camoufle then SABLE else couleur
			end
		end
	end
end

return Poulpe
