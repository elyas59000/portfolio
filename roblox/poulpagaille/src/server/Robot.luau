--!strict
-- Astik, le robot nettoyeur : patrouille, enquête, poursuite.
local PathfindingService = game:GetService("PathfindingService")
local Commun = game:GetService("ReplicatedStorage"):WaitForChild("Commun")
local C = require(Commun.Config).Reglages
local Formes = require(script.Parent.Formes)

export type Cible = { cle: any, racine: BasePart, bruyant: boolean, camoufle: boolean }

export type Robot = {
	modele: Model,
	racine: BasePart,
	humanoide: Humanoid,
	patrouille: { Vector3 },
	repaire: Vector3,
	etape: number,
	etat: string,
	etourdiJusqua: number,
	cible: Cible?,
	vuLe: number,
	pointInteret: Vector3?,
	interetJusqua: number,
	chemin: { PathWaypoint }?,
	indexChemin: number,
	calculLe: number,
	calculEnCours: boolean,
	dernierePosition: Vector3,
	bougeLe: number,
	changer: (Robot, string) -> (),
	etourdir: (Robot) -> (),
	entendre: (Robot, Vector3) -> (),
	accessible: (Robot, Cible) -> boolean,
	voit: (Robot, Cible) -> boolean,
	aller: (Robot, Vector3) -> (),
	penser: (Robot, { Cible }) -> Cible?,
	detruire: (Robot) -> (),
}

local Robot = {}
Robot.__index = Robot

local ETATS = {
	Patrouille = Color3.fromRGB(110, 230, 200),
	Enquete = Color3.fromRGB(255, 200, 80),
	Poursuite = Color3.fromRGB(255, 70, 70),
	Etourdi = Color3.fromRGB(70, 60, 90),
}

function Robot.fabriquer(): Model
	local m = Instance.new("Model")
	m.Name = "Astik"
	local blanc, bleu, gris = Color3.fromRGB(238, 240, 236), Color3.fromRGB(70, 110, 170), Color3.fromRGB(88, 92, 104)
	local racine = Formes.piece(m, "HumanoidRootPart", Vector3.new(3, 3, 3), CFrame.new(), blanc)
	racine.Transparency = 1
	m.PrimaryPart = racine
	m:SetAttribute("Personnage", "robot")
	local cuve = Formes.cylindre(m, "Cuve", 4.2, 4.4, 0, -1.4, 0, blanc)
	Formes.cylindre(m, "Bande", 4.4, 0.7, 0, 0.2, 0, bleu)
	Formes.cylindre(m, "Brosse", 5.4, 0.9, 0, -2.6, 0, bleu, Enum.Material.Fabric)
	Formes.cylindre(m, "Chassis", 4.6, 0.5, 0, -1.8, 0, gris, Enum.Material.Metal)
	Formes.boule(m, "Head", 3.9, 0, 3.2, 0, blanc)
	local visiere = Formes.piece(m, "Visiere", Vector3.new(2.5, 0.55, 0.5), CFrame.new(0, 3.6, -1.65), ETATS.Patrouille, Enum.Material.Neon)
	Formes.cylindre(m, "Gyrophare", 0.9, 0.8, 0, 5, 0, ETATS.Patrouille, Enum.Material.Neon)
	-- bras, balai et plumeau
	Formes.piece(m, "Bras", Vector3.new(0.6, 0.6, 3), CFrame.new(-2.5, 0.8, -1.2), gris)
	Formes.piece(m, "Bras", Vector3.new(0.6, 0.6, 3), CFrame.new(2.5, 0.8, -1.2), gris)
	Formes.piece(m, "Manche", Vector3.new(0.35, 6, 0.35), CFrame.new(-2.5, 0.8, -2.8), Color3.fromRGB(200, 150, 100))
	Formes.piece(m, "Poils", Vector3.new(2.6, 1, 0.8), CFrame.new(-2.5, -2.2, -2.8), Color3.fromRGB(240, 200, 100), Enum.Material.Fabric)
	Formes.boule(m, "Plumeau", 1.6, 2.5, 3, -3.5, Color3.fromRGB(240, 110, 92))
	local lampe = Instance.new("SpotLight")
	lampe.Face, lampe.Angle, lampe.Range, lampe.Brightness = Enum.NormalId.Front, 70, C.ROBOT_VUE, 3
	lampe.Color = ETATS.Patrouille
	lampe.Parent = visiere
	cuve.Name = "Cuve"

	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			if p ~= racine then
				p.CanCollide = false
				p.Massless = true
				Formes.souder(racine, p)
			end
		end
	end
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			p.Anchored = false
		end
	end
	local h = Instance.new("Humanoid")
	h.RigType = Enum.HumanoidRigType.R15
	h.AutomaticScalingEnabled = false
	h.RequiresNeck = false
	h.HipHeight = 1.2
	h.WalkSpeed = C.ROBOT_PATROUILLE
	h.UseJumpPower = true
	h.JumpPower = 45
	h.DisplayName = "Astik"
	h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	h.Parent = m
	return m
end

function Robot.nouveau(cf: CFrame, patrouille: { Vector3 }, repaire: Vector3): Robot
	local modele = Robot.fabriquer()
	modele:PivotTo(cf)
	modele.Parent = workspace
	local self: Robot = setmetatable({
		modele = modele,
		racine = modele.PrimaryPart :: BasePart,
		humanoide = modele:FindFirstChildOfClass("Humanoid") :: Humanoid,
		patrouille = patrouille,
		repaire = repaire,
		etape = 1,
		etat = "",
		etourdiJusqua = 0,
		cible = nil :: Cible?,
		vuLe = -100,
		pointInteret = nil :: Vector3?,
		interetJusqua = 0,
		chemin = nil :: { PathWaypoint }?,
		indexChemin = 1,
		calculLe = -100,
		calculEnCours = false,
		dernierePosition = cf.Position,
		bougeLe = os.clock(),
	}, Robot) :: any
	self.racine:SetNetworkOwner(nil)
	self.humanoide:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	self.humanoide:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	self:changer("Patrouille")
	return self
end

function Robot.changer(self: Robot, etat: string)
	if self.etat == etat then
		return
	end
	self.etat = etat
	self.modele:SetAttribute("Etat", etat)
	self.chemin = nil
	self.humanoide.WalkSpeed = if etat == "Poursuite" then C.ROBOT_POURSUITE elseif etat == "Enquete" then 14 else C.ROBOT_PATROUILLE
	local couleur = (ETATS :: any)[etat]
	for _, p in self.modele:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "Visiere" or p.Name == "Gyrophare") then
			p:SetAttribute("Garder", true)
			p.Color = couleur
			local lampe = p:FindFirstChildOfClass("SpotLight")
			if lampe then
				lampe.Color = couleur
				lampe.Enabled = etat ~= "Etourdi"
			end
		end
	end
end

function Robot.etourdir(self: Robot)
	self.etourdiJusqua = os.clock() + C.ROBOT_ETOURDI
	self.cible = nil
	self:changer("Etourdi")
	self.humanoide:MoveTo(self.racine.Position)
end

function Robot.entendre(self: Robot, ou: Vector3)
	if self.etat == "Patrouille" or self.etat == "Enquete" then
		self.pointInteret = ou
		self.interetJusqua = os.clock() + 12
		self:changer("Enquete")
	end
end

local function aPlat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function Robot.accessible(self: Robot, cible: Cible): boolean
	local p = cible.racine.Position
	-- L'eau et le repaire sont des refuges.
	return cible.racine.Parent ~= nil and p.Y > C.Y_EAU + 0.5 and aPlat(p - self.repaire).Magnitude > C.RAYON_REPAIRE
end

function Robot.voit(self: Robot, cible: Cible): boolean
	local ecart = cible.racine.Position - self.racine.Position
	local distance = ecart.Magnitude
	if distance > C.ROBOT_VUE or (cible.camoufle and distance > 7) then
		return false
	end
	if distance > 8 and self.racine.CFrame.LookVector:Dot(ecart.Unit) < math.cos(math.rad(C.ROBOT_ANGLE)) then
		return false
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { self.modele, cible.racine.Parent :: Instance }
	local touche = workspace:Raycast(self.racine.Position + Vector3.new(0, 2, 0), ecart - Vector3.new(0, 1, 0), params)
	return touche == nil or touche.Instance.Transparency > 0.6
end

function Robot.aller(self: Robot, but: Vector3)
	local maintenant = os.clock()
	local ici = self.racine.Position
	-- Ligne droite si la voie est libre (jamais au-dessus de l'eau).
	if but.Z < 40 and ici.Z < 40 and math.abs(but.Y - ici.Y) < 5 then
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { self.modele }
		local ecart = aPlat(but - ici)
		local touche = workspace:Spherecast(ici, 1.4, ecart, params)
		if touche == nil or (self.cible and touche.Instance:IsDescendantOf(self.cible.racine.Parent :: Instance)) then
			self.chemin = nil
			self.humanoide:MoveTo(but)
			return
		end
	end
	if not self.calculEnCours and maintenant - self.calculLe > 0.7 then
		self.calculEnCours = true
		self.calculLe = maintenant
		task.spawn(function()
			local chemin = PathfindingService:CreatePath({ AgentRadius = 2.5, AgentHeight = 7, AgentCanJump = true, Costs = { Water = math.huge } })
			local ok = pcall(function()
				chemin:ComputeAsync(ici, but)
			end)
			if ok and chemin.Status == Enum.PathStatus.Success then
				self.chemin = chemin:GetWaypoints()
				self.indexChemin = 2
			end
			self.calculEnCours = false
		end)
	end
	local chemin = self.chemin
	if chemin then
		local point = chemin[self.indexChemin]
		if point and aPlat(point.Position - ici).Magnitude < 3 then
			self.indexChemin += 1
			point = chemin[self.indexChemin]
		end
		if point then
			if point.Action == Enum.PathWaypointAction.Jump then
				self.humanoide.Jump = true
			end
			self.humanoide:MoveTo(point.Position)
		end
	end
end

-- Renvoie la cible attrapée, s'il y en a une.
function Robot.penser(self: Robot, cibles: { Cible }): Cible?
	local maintenant = os.clock()
	if maintenant < self.etourdiJusqua then
		return nil
	end
	if self.etat == "Etourdi" then
		self:changer("Patrouille")
	end

	local ici = self.racine.Position
	local meilleure: Cible?, record = nil, math.huge
	for _, cible in cibles do
		if self:accessible(cible) then
			local d = (cible.racine.Position - ici).Magnitude
			if d < record and self:voit(cible) then
				meilleure, record = cible, d
			elseif cible.bruyant and not cible.camoufle and d < C.ROBOT_OUIE then
				self:entendre(cible.racine.Position)
			end
		end
	end

	if meilleure then
		self.cible = meilleure
		self.vuLe = maintenant
		self:changer("Poursuite")
	end

	local cible = self.cible
	if cible and self.etat == "Poursuite" then
		if not self:accessible(cible) or cible.camoufle and maintenant - self.vuLe > 0.5 or maintenant - self.vuLe > 2.5 then
			self.cible = nil
			self.pointInteret = if self:accessible(cible) then cible.racine.Position else ici
			self.interetJusqua = maintenant + 6
			self:changer("Enquete")
		else
			local ecart = cible.racine.Position - ici
			if aPlat(ecart).Magnitude < C.ROBOT_CAPTURE and math.abs(ecart.Y) < 6 then
				self.cible = nil
				self:changer("Patrouille")
				return cible
			end
			self:aller(cible.racine.Position)
		end
	end

	if self.etat == "Enquete" then
		local p = self.pointInteret
		if not p or maintenant > self.interetJusqua or aPlat(p - ici).Magnitude < 4 then
			self:changer("Patrouille")
		else
			self:aller(p)
		end
	elseif self.etat == "Patrouille" then
		local p = self.patrouille[self.etape]
		if aPlat(p - ici).Magnitude < 5 then
			self.etape = self.etape % #self.patrouille + 1
		else
			self:aller(Vector3.new(p.X, ici.Y, p.Z))
		end
	end

	-- Coincé : on passe à l'étape suivante.
	if (ici - self.dernierePosition).Magnitude > 1.5 then
		self.dernierePosition = ici
		self.bougeLe = maintenant
	elseif maintenant - self.bougeLe > 4 then
		self.bougeLe = maintenant
		self.etape = self.etape % #self.patrouille + 1
		self.cible = nil
		self.humanoide.Jump = true
		self:changer("Patrouille")
	end
	return nil
end

function Robot.detruire(self: Robot)
	self.modele:Destroy()
end

return Robot
