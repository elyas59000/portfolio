--!strict
-- Décode les données exportées par blender/outils.py (base64 -> géométrie). Aucune dépendance au moteur.
local Lecteur = {}

export type Geometrie = {
	centre: { number },
	demi: { number },
	sommets: { number }, -- x, y, z à la suite, centrés
	normales: { number },
	couleurs: { number }, -- 0..255
	triangles: { number }, -- 9 indices par triangle : 3 sommets, 3 normales, 3 couleurs
}

local VALEUR: { [number]: number } = {}
for i, c in { string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", 1, 64) } do
	VALEUR[c] = i - 1
end

local function base64(texte: string): buffer
	local n = #texte
	local remplissage = if string.sub(texte, -2) == "==" then 2 elseif string.sub(texte, -1) == "=" then 1 else 0
	local taille = n // 4 * 3
	local b = buffer.create(taille)
	local o = 0
	for i = 1, n, 4 do
		local a1, a2, a3, a4 = string.byte(texte, i, i + 3)
		local v = VALEUR[a1] * 262144 + VALEUR[a2] * 4096 + (VALEUR[a3] or 0) * 64 + (VALEUR[a4] or 0)
		buffer.writeu8(b, o, v // 65536)
		buffer.writeu8(b, o + 1, v // 256 % 256)
		buffer.writeu8(b, o + 2, v % 256)
		o += 3
	end
	local final = buffer.create(taille - remplissage)
	buffer.copy(final, 0, b, 0, taille - remplissage)
	return final
end

function Lecteur.lire(texte: string): Geometrie
	local b = base64(texte)
	local nv, nn, nc, nt = buffer.readu16(b, 0), buffer.readu16(b, 2), buffer.readu16(b, 4), buffer.readu16(b, 6)
	local centre, demi = {}, {}
	for i = 0, 2 do
		centre[i + 1] = buffer.readf32(b, 8 + i * 4)
		demi[i + 1] = buffer.readf32(b, 20 + i * 4)
	end
	local o = 32
	local sommets = table.create(nv * 3)
	for i = 0, nv * 3 - 1 do
		sommets[i + 1] = buffer.readi16(b, o) / 32767 * demi[i % 3 + 1]
		o += 2
	end
	local normales = table.create(nn * 3)
	for i = 1, nn * 3 do
		normales[i] = buffer.readi8(b, o) / 40
		o += 1
	end
	local couleurs = table.create(nc * 3)
	for i = 1, nc * 3 do
		couleurs[i] = buffer.readu8(b, o)
		o += 1
	end
	local triangles = table.create(nt * 9)
	for i = 1, nt * 9 do
		triangles[i] = buffer.readu16(b, o) + 1
		o += 2
	end
	return { centre = centre, demi = demi, sommets = sommets, normales = normales, couleurs = couleurs, triangles = triangles }
end

return Lecteur
