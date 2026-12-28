--!strict
-- Petites fonctions pour fabriquer des pièces.
local Formes = {}

function Formes.piece(parent: Instance, nom: string, taille: Vector3, cf: CFrame, couleur: Color3, materiau: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = nom
	p.Size = taille
	p.CFrame = cf
	p.Color = couleur
	p.Material = materiau or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.Parent = parent
	return p
end

-- Bloc posé : y est la hauteur du dessous.
function Formes.bloc(parent: Instance, nom: string, sx: number, sy: number, sz: number, x: number, y: number, z: number, couleur: Color3, materiau: Enum.Material?): Part
	return Formes.piece(parent, nom, Vector3.new(sx, sy, sz), CFrame.new(x, y + sy / 2, z), couleur, materiau)
end

-- Cylindre vertical posé.
function Formes.cylindre(parent: Instance, nom: string, diametre: number, hauteur: number, x: number, y: number, z: number, couleur: Color3, materiau: Enum.Material?): Part
	local p = Formes.piece(parent, nom, Vector3.new(hauteur, diametre, diametre), CFrame.new(x, y + hauteur / 2, z) * CFrame.Angles(0, 0, math.pi / 2), couleur, materiau)
	p.Shape = Enum.PartType.Cylinder
	return p
end

function Formes.boule(parent: Instance, nom: string, diametre: number, x: number, y: number, z: number, couleur: Color3, materiau: Enum.Material?): Part
	local p = Formes.piece(parent, nom, Vector3.one * diametre, CFrame.new(x, y, z), couleur, materiau)
	p.Shape = Enum.PartType.Ball
	return p
end

-- Ellipsoïde (bloc arrondi par un maillage sphérique).
function Formes.ovale(parent: Instance, nom: string, taille: Vector3, cf: CFrame, couleur: Color3): Part
	local p = Formes.piece(parent, nom, taille, cf, couleur)
	local maille = Instance.new("SpecialMesh")
	maille.MeshType = Enum.MeshType.Sphere
	maille.Parent = p
	return p
end

function Formes.souder(a: BasePart, b: BasePart)
	local s = Instance.new("WeldConstraint")
	s.Part0 = a
	s.Part1 = b
	s.Parent = b
end

function Formes.invite(parent: Instance, action: string, texte: string, objet: string, duree: number?): ProximityPrompt
	local i = Instance.new("ProximityPrompt")
	i.ActionText = texte
	i.ObjectText = objet
	i.HoldDuration = duree or 0
	i.MaxActivationDistance = 10
	i.RequiresLineOfSight = false
	i:SetAttribute("Action", action)
	i.Parent = parent
	return i
end

function Formes.panneau(piece: BasePart, face: Enum.NormalId, texte: string, couleur: Color3): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = piece
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = texte
	label.TextColor3 = couleur
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.Parent = gui
	return label
end

return Formes
