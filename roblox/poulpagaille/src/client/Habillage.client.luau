--!strict
-- Affiche les modèles Blender à la place des pièces simples.
-- Si la création de maillages est refusée, les pièces simples restent visibles et le jeu marche quand même.
local AssetService = game:GetService("AssetService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Lecteur = require(ReplicatedStorage:WaitForChild("Commun"):WaitForChild("Lecteur") :: ModuleScript) :: any
local dossier = ReplicatedStorage:WaitForChild("Modeles")

type Patron = { piece: MeshPart, centre: Vector3, teinte: boolean }

local patrons: { [string]: { Patron } } = {} -- liste vide : échec
local enCours: { [string]: boolean } = {}
local occupe = false -- un seul maillage à la fois : Roblox limite la mémoire
local refus = 0

-- Petit bandeau : avancement du chargement, puis l'erreur exacte s'il y en a une.
local ecran = Instance.new("ScreenGui")
ecran.Name = "ChargementModeles"
ecran.ResetOnSpawn = false
ecran.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local bandeau = Instance.new("TextLabel")
bandeau.AnchorPoint = Vector2.new(0, 1)
bandeau.Position = UDim2.new(0, 10, 1, -10)
bandeau.Size = UDim2.fromOffset(380, 30)
bandeau.BackgroundColor3 = Color3.fromRGB(48, 38, 66)
bandeau.TextColor3 = Color3.fromRGB(255, 243, 220)
bandeau.TextWrapped = true
bandeau.TextSize = 14
bandeau.Font = Enum.Font.GothamMedium
bandeau.Text = "Chargement des modèles 3D..."
bandeau.Parent = ecran

local total, faits, erreurs = #dossier:GetChildren(), 0, 0
local premiereErreur = ""
local function avancer(nom: string, erreur: string?)
	faits += 1
	if erreur then
		erreurs += 1
		warn(`Modèle Blender « {nom} » indisponible : {erreur}`)
		if premiereErreur == "" then
			premiereErreur = `{nom} : {erreur}`
		end
	end
	if erreurs > 0 then
		bandeau.Size = UDim2.fromOffset(380, 110)
		bandeau.Text = `Modèles 3D : {faits - erreurs}/{total} chargés, {erreurs} en erreur.\n{premiereErreur}`
	else
		bandeau.Text = `Chargement des modèles 3D : {faits}/{total}`
		bandeau.Visible = faits < total
	end
end

-- Modèles importés à la main avec l'importateur 3D de Studio (voir README) : prioritaires s'ils existent.
local importes: { [string]: MeshPart } = {}
do
	ReplicatedStorage:WaitForChild("Reseau")
	local source = ReplicatedStorage:FindFirstChild("ModelesImportes")
	if source then
		for _, d in source:GetDescendants() do
			if d:IsA("MeshPart") then
				importes[d.Name] = d
				if d.Parent and d.Parent:IsA("Model") and not importes[d.Parent.Name] then
					importes[d.Parent.Name] = d
				end
			end
		end
	end
end

local function regler(piece: MeshPart)
	piece.Name = "Maillage"
	piece.Material = Enum.Material.SmoothPlastic
	piece.Color = Color3.new(1, 1, 1)
	piece.CanCollide, piece.CanQuery, piece.CanTouch, piece.Massless = false, false, false, true
	piece:SetAttribute("Maillage", true)
end

local function fabriquer(nom: string, donnees: string, teinte: boolean): Patron
	local g = Lecteur.lire(donnees)
	local centre = Vector3.new(g.centre[1], g.centre[2], g.centre[3])
	local importe = importes[if teinte then nom .. "_teinte" else nom] or importes[nom]
	if importe then
		local piece = importe:Clone()
		piece:ClearAllChildren()
		piece.Size = Vector3.new(g.demi[1], g.demi[2], g.demi[3]) * 2
		regler(piece)
		return { piece = piece, centre = centre, teinte = teinte }
	end

	local maille = AssetService:CreateEditableMesh() :: EditableMesh?
	if not maille then
		error("CreateEditableMesh a renvoyé nil (mémoire ou autorisation)")
	end
	local sommets, normales, couleurs = {}, {}, {}
	for i = 1, #g.sommets, 3 do
		table.insert(sommets, maille:AddVertex(Vector3.new(g.sommets[i], g.sommets[i + 1], g.sommets[i + 2])))
	end
	for i = 1, #g.normales, 3 do
		table.insert(normales, maille:AddNormal(Vector3.new(g.normales[i], g.normales[i + 1], g.normales[i + 2]).Unit))
	end
	for i = 1, #g.couleurs, 3 do
		table.insert(couleurs, maille:AddColor(Color3.fromRGB(g.couleurs[i], g.couleurs[i + 1], g.couleurs[i + 2]), 1))
	end
	local t = g.triangles
	for i = 1, #t, 9 do
		if i % 13500 == 1 then
			task.wait() -- étale le chargement pour ne pas figer l'écran
		end
		local a, b, c = t[i], t[i + 1], t[i + 2]
		if a ~= b and b ~= c and a ~= c then
			local ok, erreur = pcall(function()
				local face = maille:AddTriangle(sommets[a], sommets[b], sommets[c])
				maille:SetFaceNormals(face, { normales[t[i + 3]], normales[t[i + 4]], normales[t[i + 5]] })
				maille:SetFaceColors(face, { couleurs[t[i + 6]], couleurs[t[i + 7]], couleurs[t[i + 8]] })
			end)
			if not ok then
				refus += 1
				if refus == 1 then
					warn("Triangle refusé (ignoré) :", erreur)
				end
			end
		end
	end
	-- Copie de taille fixe : bien moins gourmande en mémoire que l'original modifiable.
	local final = maille
	local okFixe, fixe = pcall(function()
		return AssetService:CreateEditableMeshAsync(Content.fromObject(maille), { FixedSize = true })
	end)
	if okFixe and fixe then
		final = fixe
		maille:Destroy()
	end
	local ok, resultat = pcall(function()
		return AssetService:CreateMeshPartAsync(Content.fromObject(final), { CollisionFidelity = Enum.CollisionFidelity.Box })
	end)
	if not ok then
		resultat = AssetService:CreateMeshPartAsync(Content.fromObject(final))
	end
	local piece = resultat :: MeshPart
	regler(piece)
	return { piece = piece, centre = centre, teinte = teinte }
end

local function patron(nom: string): { Patron }
	while enCours[nom] do
		task.wait()
	end
	if patrons[nom] == nil then
		enCours[nom] = true
		while occupe do
			task.wait()
		end
		occupe = true
		local module = dossier:WaitForChild(nom, 10)
		local ok, resultat = pcall(function()
			local liste = {}
			for _, partie in (require(module :: ModuleScript) :: any) do
				table.insert(liste, fabriquer(nom, partie.donnees, partie.teinte))
			end
			return liste
		end)
		patrons[nom] = if ok then resultat :: any else {}
		enCours[nom] = nil
		occupe = false
		avancer(nom, if ok then nil else tostring(resultat))
	end
	return patrons[nom]
end

-- ---------------------------------------------------------------- décor et objets

type Mobile = { pieces: { { piece: MeshPart, decalage: CFrame } }, repere: CFrame, orbite: number? }
local mobiles: { [Instance]: Mobile } = {}

local function masquer(p: Instance)
	if p:IsA("BasePart") and not p:GetAttribute("Garder") and not p:GetAttribute("Maillage") then
		p.LocalTransparencyModifier = 1
		p.CastShadow = false
	end
end

local function habiller(m: Model)
	local nom = m:GetAttribute("Modele") :: string
	local liste = patron(nom)
	if #liste == 0 or not m.Parent then
		return
	end
	local repere = m:GetAttribute("Repere") :: CFrame
	local echelle = (m:GetAttribute("Echelle") or 1) :: number
	local decalage = m:GetAttribute("Decalage") :: CFrame?
	local base = m.PrimaryPart
	local pieces = {}
	for _, p in liste do
		local copie = p.piece:Clone()
		copie.Size *= echelle
		local local_ = CFrame.new(p.centre * echelle)
		if decalage and base then
			copie.CFrame = base.CFrame * decalage * local_
			local soudure = Instance.new("Weld")
			soudure.Part0, soudure.Part1, soudure.C0 = base, copie, decalage * local_
			soudure.Parent = copie
			copie.Anchored = false
		else
			copie.CFrame = repere * local_
			copie.Anchored = true
		end
		local function teinter()
			if p.teinte or m:GetAttribute("Encre") then
				copie.Color = (m:GetAttribute("Teinte") or Color3.new(1, 1, 1)) :: Color3
			end
		end
		teinter()
		m:GetAttributeChangedSignal("Teinte"):Connect(teinter)
		m:GetAttributeChangedSignal("Encre"):Connect(teinter)
		copie.Parent = m
		table.insert(pieces, { piece = copie, decalage = local_ })
	end
	for _, enfant in m:GetChildren() do
		masquer(enfant)
	end
	local orbite = m:GetAttribute("Orbite") :: number?
	if orbite or nom == "roue" then
		mobiles[m] = { pieces = pieces, repere = repere, orbite = orbite }
	end
end

-- ---------------------------------------------------------------- personnages

type Habit = { piece: MeshPart, source: BasePart, teinte: boolean }
local personnages: { [Instance]: { Habit } } = {}

local function poser(source: BasePart, nom: string, modele: Model, apparence: BasePart, habits: { Habit })
	for _, p in patron(nom) do
		local copie = p.piece:Clone()
		copie.CFrame = source.CFrame * CFrame.new(p.centre)
		copie.Anchored = false
		local soudure = Instance.new("Weld")
		soudure.Part0, soudure.Part1, soudure.C0 = source, copie, CFrame.new(p.centre)
		soudure.Parent = copie
		copie.Parent = modele
		table.insert(habits, { piece = copie, source = apparence, teinte = p.teinte })
	end
end

local function habillerPersonnage(m: Model)
	local racine = m:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not racine then
		return
	end
	local habits: { Habit } = {}
	if m:GetAttribute("Personnage") == "robot" then
		local cuve = m:WaitForChild("Cuve", 10) :: BasePart
		poser(racine, "robot", m, cuve, habits)
	else
		local tete = m:WaitForChild("Head", 10) :: BasePart
		-- attend que les 16 morceaux de tentacules soient arrivés
		local limite = os.clock() + 5
		while os.clock() < limite do
			local n = 0
			for _, enfant in m:GetChildren() do
				if enfant.Name == "Tentacule" or enfant.Name == "Bout" then
					n += 1
				end
			end
			if n >= 16 then
				break
			end
			task.wait()
		end
		poser(racine, "poulpe_corps", m, tete, habits)
		poser(racine, "poulpe_yeux", m, tete, habits)
		for _, enfant in m:GetChildren() do
			if enfant:IsA("BasePart") and enfant.Name == "Tentacule" then
				poser(enfant, "poulpe_tentacule", m, enfant, habits)
			elseif enfant:IsA("BasePart") and enfant.Name == "Bout" then
				poser(enfant, "poulpe_bout", m, enfant, habits)
			end
		end
	end
	if #habits > 0 then
		personnages[m] = habits
	end
end

-- ---------------------------------------------------------------- suivi

local function examiner(i: Instance)
	if i:IsA("Model") then
		if i:GetAttribute("Modele") then
			habiller(i)
		elseif i:GetAttribute("Personnage") then
			habillerPersonnage(i)
		elseif i:GetAttribute("Masquer") and #patron("haie") > 0 then
			for _, enfant in i:GetChildren() do
				masquer(enfant)
			end
		end
	end
end

workspace.DescendantAdded:Connect(function(i)
	if i:IsA("Model") then
		task.defer(examiner, i)
	end
end)
for _, i in workspace:GetDescendants() do
	if i:IsA("Model") then
		task.spawn(examiner, i)
	end
end

-- Après la caméra, qui règle aussi la transparence locale du personnage.
RunService:BindToRenderStep("Habillage", Enum.RenderPriority.Last.Value, function()
	for m, habits in personnages do
		if not m.Parent then
			personnages[m] = nil
			continue
		end
		for _, h in habits do
			h.piece.Transparency = h.source.Transparency
			if h.teinte then
				h.piece.Color = h.source.Color
			end
		end
		for _, enfant in m:GetChildren() do
			masquer(enfant)
		end
	end
	local angle = os.clock() * 0.15
	for m, mobile in mobiles do
		if not m.Parent then
			mobiles[m] = nil
			continue
		end
		local cf = mobile.repere * CFrame.Angles(angle, 0, 0)
		if mobile.orbite then
			-- la nacelle tourne autour de l'axe mais reste droite
			local a = mobile.orbite * math.pi / 4
			local bras = Vector3.new(0, math.cos(a) * 14, math.sin(a) * 14)
			cf = mobile.repere - bras + CFrame.Angles(angle, 0, 0) * bras
		end
		for _, p in mobile.pieces do
			p.piece.CFrame = cf * p.decalage
		end
	end
end)

-- Le personnage est remplacé à chaque réapparition.
Players.PlayerRemoving:Connect(function(joueur)
	if joueur.Character then
		personnages[joueur.Character] = nil
	end
end)
