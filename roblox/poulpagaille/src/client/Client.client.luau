--!strict
-- Interface, commandes, animation des tentacules et effets.
local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Commun"):WaitForChild("Config") :: ModuleScript) :: any
local C = Config.Reglages
local reseau = ReplicatedStorage:WaitForChild("Reseau")
local function distant(nom: string): RemoteEvent
	return reseau:WaitForChild(nom) :: RemoteEvent
end

local moi = Players.LocalPlayer
local rgb = Color3.fromRGB
local CREME, ENCRE, CORAIL, LAGON, MIEL = rgb(255, 243, 220), rgb(48, 38, 66), rgb(240, 110, 92), rgb(38, 128, 134), rgb(245, 190, 84)

-- ---------------------------------------------------------------- interface

local ecran = Instance.new("ScreenGui")
ecran.Name = "Poulpagaille"
ecran.ResetOnSpawn = false
ecran.Parent = moi:WaitForChild("PlayerGui")
local echelle = Instance.new("UIScale")
echelle.Parent = ecran

local function creer(classe: string, parent: Instance, props: { [string]: any }): any
	local o = Instance.new(classe) :: any
	for cle, valeur in props do
		o[cle] = valeur
	end
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
	end
	o.Parent = parent
	return o
end

local function arrondir(o: Instance, rayon: number)
	creer("UICorner", o, { CornerRadius = UDim.new(0, rayon) })
end

local function texte(parent: Instance, contenu: string, taille: number, couleur: Color3, props: { [string]: any }): TextLabel
	local t = creer("TextLabel", parent, {
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = contenu,
		TextSize = taille,
		TextColor3 = couleur,
		TextWrapped = true,
	})
	for cle, valeur in props do
		t[cle] = valeur
	end
	return t
end

-- Chronomètre et perles
local haut = creer("Frame", ecran, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(250, 46), BackgroundColor3 = ENCRE })
arrondir(haut, 23)
local chrono = texte(haut, "10:00", 26, CREME, { Size = UDim2.fromScale(0.5, 1) })
local perles = texte(haut, "0 perles", 20, MIEL, { Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.5, 1) })

-- Carnet des bêtises
local carnet = creer("Frame", ecran, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 64), Size = UDim2.fromOffset(290, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = CREME })
arrondir(carnet, 14)
creer("UIPadding", carnet, { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) })
creer("UIListLayout", carnet, { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder })
texte(carnet, "Les bêtises du jour", 22, CORAIL, { Size = UDim2.new(1, 0, 0, 26), TextXAlignment = Enum.TextXAlignment.Left })
local lignes: { any } = {}
for i = 1, C.MISSIONS_PAR_MANCHE do
	local ligne = creer("Frame", carnet, { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1 })
	local titre = texte(ligne, "", 15, ENCRE, { Size = UDim2.new(1, -46, 0, 19), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	local indice = texte(ligne, "", 13, rgb(112, 98, 122), { Position = UDim2.fromOffset(0, 19), Size = UDim2.new(1, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamMedium, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	local compte = texte(ligne, "", 17, LAGON, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(44, 19), TextXAlignment = Enum.TextXAlignment.Right })
	lignes[i] = { cadre = ligne, titre = titre, indice = indice, compte = compte }
end

-- Annonces
local annonces = creer("Frame", ecran, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 64), Size = UDim2.fromOffset(420, 160), BackgroundTransparency = 1 })
creer("UIListLayout", annonces, { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center })

-- Pouvoirs
local bas = creer("Frame", ecran, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(470, 44), BackgroundTransparency = 1 })
creer("UIListLayout", bas, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center })
local function jauge(): (Frame, TextLabel)
	local fond = creer("Frame", bas, { Size = UDim2.fromOffset(150, 40), BackgroundColor3 = ENCRE, ClipsDescendants = true })
	arrondir(fond, 12)
	local plein = creer("Frame", fond, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = LAGON })
	arrondir(plein, 12)
	return plein, texte(fond, "", 16, CREME, { Size = UDim2.fromScale(1, 1), ZIndex = 2 })
end
local jaugeEncre, texteEncre = jauge()
local jaugeCamo, texteCamo = jauge()
local jaugeSprint, texteSprint = jauge()
local porte = texte(ecran, "", 18, ENCRE, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -66), Size = UDim2.fromOffset(440, 34), BackgroundTransparency = 0, BackgroundColor3 = MIEL, Visible = false })
arrondir(porte, 12)

-- Bocal
local bocal = creer("TextButton", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.fromOffset(360, 84), BackgroundColor3 = CORAIL, Font = Enum.Font.FredokaOne, TextSize = 22, TextColor3 = CREME, Text = "", Visible = false, AutoButtonColor = true })
arrondir(bocal, 18)
texte(bocal, "TORTILLE-TOI !\n(appuie très vite sur ce bouton ou sur Espace)", 19, CREME, { Size = UDim2.new(1, 0, 1, -14) })
local progres = creer("Frame", bocal, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -8), Size = UDim2.new(0, 0, 0, 8), BackgroundColor3 = MIEL })
arrondir(progres, 4)

-- Fin de manche
local fin = creer("Frame", ecran, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(460, 170), BackgroundColor3 = CREME, Visible = false })
arrondir(fin, 22)
local finTitre = texte(fin, "", 34, CORAIL, { Position = UDim2.fromOffset(20, 18), Size = UDim2.new(1, -40, 0, 50) })
local finTexte = texte(fin, "", 19, ENCRE, { Position = UDim2.fromOffset(20, 74), Size = UDim2.new(1, -40, 0, 80) })

-- Boutique
local ouvrir = creer("TextButton", ecran, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.4, 0), Size = UDim2.fromOffset(110, 44), BackgroundColor3 = MIEL, Font = Enum.Font.FredokaOne, TextSize = 19, TextColor3 = ENCRE, Text = "Teintes" })
arrondir(ouvrir, 14)
local boutique = creer("Frame", ecran, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 134, 0.4, 0), Size = UDim2.fromOffset(330, 216), BackgroundColor3 = CREME, Visible = false })
arrondir(boutique, 16)
creer("UIPadding", boutique, { PaddingTop = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12) })
creer("UIGridLayout", boutique, { CellSize = UDim2.fromOffset(96, 90), CellPadding = UDim2.fromOffset(9, 10), SortOrder = Enum.SortOrder.LayoutOrder })
local boutons: { [string]: TextButton } = {}
for i, teinte in Config.Teintes do
	local clair = teinte.couleur.R * 0.3 + teinte.couleur.G * 0.6 + teinte.couleur.B * 0.1 > 0.55
	local b = creer("TextButton", boutique, { LayoutOrder = i, BackgroundColor3 = teinte.couleur, Font = Enum.Font.FredokaOne, TextSize = 16, TextColor3 = if clair then ENCRE else CREME, Text = teinte.nom })
	arrondir(b, 12)
	b.Activated:Connect(function()
		distant("Boutique"):FireServer(teinte.id)
	end)
	boutons[teinte.id] = b
end
ouvrir.Activated:Connect(function()
	boutique.Visible = not boutique.Visible
end)

local function actualiserJoueur()
	perles.Text = `{moi:GetAttribute("Perles") or 0} perles`
	local objet = moi:GetAttribute("Porte")
	porte.Visible = objet ~= nil
	if objet then
		porte.Text = `{objet} : rapporte-le au repaire !`
	end
	bocal.Visible = moi:GetAttribute("EnBocal") == true
	progres.Size = UDim2.new(math.min((moi:GetAttribute("Tortille") or 0) :: number, 1), -28 * math.min((moi:GetAttribute("Tortille") or 0) :: number, 1), 0, 8)
	local possede = string.split((moi:GetAttribute("Possede") or "") :: string, ",")
	for _, teinte in Config.Teintes do
		local etat = if moi:GetAttribute("Teinte") == teinte.id then "portée" elseif table.find(possede, teinte.id) then "à toi" else `{teinte.prix} perles`
		boutons[teinte.id].Text = `{teinte.nom}\n{etat}`
	end
end
moi.AttributeChanged:Connect(actualiserJoueur)
actualiserJoueur()

local finA, phase = 0, "Attente"
distant("Etat").OnClientEvent:Connect(function(etat)
	finA, phase = etat.finA, etat.phase
	for i, ligne in lignes do
		local mission = etat.missions[i]
		ligne.cadre.Visible = mission ~= nil
		if mission then
			local faite = mission.fait >= mission.but
			ligne.titre.Text = mission.texte
			ligne.titre.TextTransparency = if faite then 0.5 else 0
			ligne.indice.Text = if faite then "C'est fait !" else mission.indice
			ligne.compte.Text = `{mission.fait}/{mission.but}`
			ligne.compte.TextColor3 = if faite then rgb(70, 150, 90) else LAGON
		end
	end
	fin.Visible = phase == "Fin"
	if phase == "Fin" then
		finTitre.Text = if etat.reussi then "Pagaille totale !" else "Le jour se couche..."
		finTexte.Text = if etat.reussi
			then `Toutes les bêtises sont faites. +{C.BONUS_VICTOIRE} perles pour chacun !`
			else "Astik a presque tout nettoyé. On recommence dans un instant."
	end
end)

distant("Annonce").OnClientEvent:Connect(function(message: string, genre: string)
	local fond = if genre == "danger" then CORAIL elseif genre == "succes" then rgb(50, 120, 86) else ENCRE
	local a = texte(annonces, message, 17, CREME, { Size = UDim2.fromOffset(420, 36), BackgroundTransparency = 0, BackgroundColor3 = fond })
	arrondir(a, 12)
	task.delay(3.5, function()
		TweenService:Create(a, TweenInfo.new(0.4), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
		Debris:AddItem(a, 0.5)
	end)
end)

-- ---------------------------------------------------------------- commandes

local function touche(code: Enum.KeyCode): string
	-- Tient compte du clavier (AZERTY, QWERTY...).
	local nom = UserInputService:GetStringForKeyCode(code)
	return if nom ~= "" then nom else code.Name
end

local function tirer()
	local camera = workspace.CurrentCamera
	local perso = moi.Character
	if not camera or not perso then
		return
	end
	local point: Vector2
	if UserInputService.MouseEnabled and UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch then
		point = UserInputService:GetMouseLocation()
	else
		point = camera.ViewportSize * Vector2.new(0.5, 0.42)
	end
	local rayon = camera:ViewportPointToRay(point.X, point.Y)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { perso }
	params.IgnoreWater = true
	local vu = workspace:Raycast(rayon.Origin, rayon.Direction * 300, params)
	distant("Encre"):FireServer(if vu then vu.Position else rayon.Origin + rayon.Direction * 300)
end

local function auDebut(action: () -> ())
	return function(_: string, etat: Enum.UserInputState)
		if etat == Enum.UserInputState.Begin then
			action()
		end
		return Enum.ContextActionResult.Pass
	end
end

local sprint = false
local function changerSprint(actif: boolean)
	sprint = actif
	distant("Sprint"):FireServer(actif)
end

ContextActionService:BindAction("Encre", auDebut(tirer), true, Enum.KeyCode.F, Enum.KeyCode.ButtonR2)
ContextActionService:BindAction("Camouflage", auDebut(function()
	distant("Camouflage"):FireServer()
end), true, Enum.KeyCode.C, Enum.KeyCode.ButtonY)
ContextActionService:BindAction("Poser", auDebut(function()
	distant("Poser"):FireServer()
end), true, Enum.KeyCode.G, Enum.KeyCode.ButtonB)
ContextActionService:BindAction("Sprint", function(_, etat, entree)
	if entree.UserInputType == Enum.UserInputType.Touch then
		if etat == Enum.UserInputState.Begin then
			changerSprint(not sprint)
		end
	elseif etat == Enum.UserInputState.Begin then
		changerSprint(true)
	else
		changerSprint(false)
	end
	return Enum.ContextActionResult.Pass
end, true, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL2)
for i, nom in { "Encre", "Camouflage", "Poser", "Sprint" } do
	ContextActionService:SetTitle(nom, if nom == "Camouflage" then "Cacher" else nom)
	ContextActionService:SetPosition(nom, UDim2.new(1, -90 - ((i - 1) % 2) * 65, 1, -150 - ((i - 1) // 2) * 60))
end

local function tortiller()
	if moi:GetAttribute("EnBocal") then
		distant("Tortiller"):FireServer()
	end
end
bocal.Activated:Connect(tortiller)
UserInputService.InputBegan:Connect(function(entree, traite)
	if entree.KeyCode == Enum.KeyCode.Space or entree.KeyCode == Enum.KeyCode.ButtonA then
		tortiller()
	elseif not traite and entree.UserInputType == Enum.UserInputType.MouseButton1 then
		tirer()
	end
end)

local mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
bas.Visible = not mobile
texteSprint.Text = `Sprint [Maj]`

-- ---------------------------------------------------------------- effets

local SONS: { [string]: { any } } = {
	Prise = { "rbxasset://sounds/electronicpingshort.wav", 1.4 },
	Depot = { "rbxasset://sounds/electronicpingshort.wav", 0.8 },
	Splotch = { "rbxasset://sounds/splat.wav", 1 },
	Sable = { "rbxasset://sounds/splat.wav", 0.7 },
	Cloche = { "rbxasset://sounds/electronicpingshort.wav", 0.35 },
	Artifice = { "rbxasset://sounds/snap.mp3", 0.6 },
}
local COULEURS: { [string]: { Color3 } } = {
	Prise = { MIEL },
	Depot = { CREME, MIEL },
	Splotch = { ENCRE },
	Sable = { rgb(222, 184, 126) },
	Cloche = { MIEL },
	Artifice = { CORAIL, MIEL, rgb(120, 220, 220), CREME },
}

distant("Effet").OnClientEvent:Connect(function(genre: string, ou: Vector3)
	local ancre = Instance.new("Part")
	ancre.Anchored, ancre.CanCollide, ancre.CanQuery, ancre.Transparency = true, false, false, 1
	ancre.Size, ancre.Position = Vector3.one, ou
	ancre.Parent = workspace
	Debris:AddItem(ancre, 3)

	local reglage = SONS[genre]
	local son = Instance.new("Sound")
	son.SoundId, son.PlaybackSpeed, son.RollOffMaxDistance = reglage[1], reglage[2], if genre == "Cloche" or genre == "Artifice" then 400 else 90
	son.Parent = ancre
	son:Play()

	local grand = genre == "Artifice"
	local palette = COULEURS[genre]
	local couleur = palette[math.random(#palette)]
	for _ = 1, if grand then 26 else 10 do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow = true, false, false, false
		p.Color = couleur
		p.Material = if grand then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Size = Vector3.one * (if grand then 1.6 else 0.7)
		p.Position = ou
		p.Parent = workspace
		local direction = Random.new():NextUnitVector() * (if grand then 24 else 4)
		TweenService:Create(p, TweenInfo.new(if grand then 1.4 else 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = ou + direction, Size = Vector3.one * 0.1 }):Play()
		Debris:AddItem(p, if grand then 1.5 else 0.6)
	end
end)

-- ---------------------------------------------------------------- boucle d'affichage

type Tentacule = { moteur: Motor6D, base: CFrame, rang: number, bout: boolean }
local tentacules: { [Model]: { Tentacule } } = {}

local function preparerTentacules(perso: Model): { Tentacule }
	local liste: { Tentacule } = {}
	for _, d in perso:GetDescendants() do
		if d:IsA("Motor6D") then
			table.insert(liste, { moteur = d, base = d.C0, rang = tonumber(string.match(d.Name, "%d+")) or 0, bout = string.sub(d.Name, 1, 4) == "Bout" })
		end
	end
	return liste
end

local function remplir(plein: Frame, label: TextLabel, nom: string, pretA: number, recharge: number)
	local reste = math.max(pretA - workspace:GetServerTimeNow(), 0)
	plein.Size = UDim2.fromScale(1 - math.min(reste / recharge, 1), 1)
	label.Text = if reste > 0 then `{nom} {math.ceil(reste)} s` else nom
end

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for _, joueur in Players:GetPlayers() do
		local perso = joueur.Character
		local racine = perso and perso.PrimaryPart
		if perso and racine then
			local liste: { Tentacule } = tentacules[perso] or {}
			if #liste < 16 then
				liste = preparerTentacules(perso)
				tentacules[perso] = liste
			end
			local allure = math.min(racine.AssemblyLinearVelocity.Magnitude / 16, 1.6)
			for _, tentacule in liste do
				local onde = math.sin(t * (3 + allure * 9) + tentacule.rang * 2.4 - (if tentacule.bout then 0.9 else 0))
				local ampleur = (if tentacule.bout then 0.16 else 0.07) + allure * 0.28
				tentacule.moteur.C0 = tentacule.base * CFrame.Angles(onde * ampleur, onde * ampleur * 0.6, 0)
			end
		end
	end
	for perso in tentacules do
		if not perso.Parent then
			tentacules[perso] = nil
		end
	end

	local camera = workspace.CurrentCamera
	if camera then
		echelle.Scale = math.clamp(camera.ViewportSize.Y / 720, 0.6, 1.4)
	end
	local reste = math.max(math.ceil(finA - workspace:GetServerTimeNow()), 0)
	chrono.Text = string.format("%d:%02d", reste // 60, reste % 60)
	chrono.TextColor3 = if phase == "Jeu" and reste <= 60 then CORAIL else CREME
	remplir(jaugeEncre, texteEncre, `Encre [{touche(Enum.KeyCode.F)}]`, (moi:GetAttribute("EncrePrete") or 0) :: number, C.ENCRE_RECHARGE)
	remplir(jaugeCamo, texteCamo, `Se cacher [{touche(Enum.KeyCode.C)}]`, (moi:GetAttribute("CamouflagePret") or 0) :: number, C.CAMOUFLAGE_DUREE + C.CAMOUFLAGE_RECHARGE)
	jaugeSprint.BackgroundColor3 = if sprint then CORAIL else LAGON
end)

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)
