--[[
	🎄 ChristmasLobby.lua v2 — Versão de Natal do lobby (Forsaken)

	COMO USAR (escolha UMA das formas):
	  A) Studio, modo Edit: View > Command Bar, cole o script INTEIRO e dê Enter.
	     Tudo é criado de forma permanente no seu place (dá pra mover/apagar à mão).
	  B) Coloque como Script em ServerScriptService: a decoração é montada
	     toda vez que o jogo inicia.

	Rodar de novo apaga a decoração antiga (Map.Lobby.ChristmasDecor) e refaz tudo.

	O que cria:
	  - Árvore de Natal gigante (galhos caídos com neve, enfeites, luzes piscando, fio dourado, estrela)
	  - Presentes embaixo da árvore
	  - Guirlandas com luzinhas nas duas paredes compridas do hall
	  - Coroas de Natal nas paredes
	  - Bengalas doces, bonecos de neve perto do spawn
	  - Faixa "FELIZ NATAL!", neve caindo e brilho (bloom) no Lighting
	  - Lareira com fogo e meias, casinha de biscoito, 2 quebra-nozes
	  - Chapéu de Papai Noel nos NPCs e nos jogadores
	  - Música de Natal (se você colocar o ID em CONFIG.MusicId)

	Tudo é ajustável na tabela CONFIG logo abaixo.
]]

local CONFIG = {
	-- Hall principal do lobby (medido a partir do mapa)
	Hall = {
		CenterX = -3593,
		CenterZ = 248,
		HalfX = 64, -- metade do comprimento (eixo X)
		HalfZ = 34, -- metade da largura (eixo Z)
		FloorY = 8.75, -- altura do chão
	},

	-- Árvore
	TreeHeight = 34,
	TreeRadius = 9,
	TreePosition = nil, -- ex: Vector3.new(-3593, 8.75, 248) para forçar o lugar da árvore
	TreeTiers = 8,
	SolidPresents = true, -- presentes colidem (dá pra pular em cima)

	-- Extras
	Garlands = true,
	Wreaths = true,
	CandyCanes = true,
	Snowmen = true,
	Banner = true,
	BannerText = "FELIZ NATAL!",
	Fireplace = true, -- lareira com meias e fogo
	GingerbreadHouse = true, -- casinha de biscoito
	Nutcrackers = true, -- 2 quebra-nozes ao lado da árvore
	NpcHats = true, -- chapéu de Papai Noel nos NPCs do lobby
	PlayerHats = true, -- chapéu de Papai Noel nos jogadores (só funciona rodando em jogo)
	MusicId = nil, -- ex: "rbxassetid://123456789" (cole o ID de uma música de Natal)
	MusicVolume = 0.4,
	Snow = true, -- neve caindo dentro do hall
	LightBlink = true, -- luzes piscando
	ChangeLighting = true, -- adiciona Bloom + leve correção de cor quente
}

----------------------------------------------------------------------
-- Serviços e utilidades
----------------------------------------------------------------------
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local H = CONFIG.Hall
local rng = Random.new(1225)
local IS_RUNTIME = RunService:IsRunning()

local RED = Color3.fromRGB(200, 25, 40)
local WHITE = Color3.fromRGB(245, 245, 245)
local GOLD = Color3.fromRGB(255, 196, 40)
local DARK_GREEN = Color3.fromRGB(20, 105, 42)
local LIGHT_GREEN = Color3.fromRGB(34, 140, 58)
local BROWN = Color3.fromRGB(95, 60, 35)

local ORNAMENT_COLORS = {
	Color3.fromRGB(210, 30, 45),
	Color3.fromRGB(255, 196, 40),
	Color3.fromRGB(40, 110, 230),
	Color3.fromRGB(225, 225, 235),
	Color3.fromRGB(150, 60, 200),
}
local LIGHT_COLORS = {
	Color3.fromRGB(255, 60, 60),
	Color3.fromRGB(80, 255, 100),
	Color3.fromRGB(90, 160, 255),
	Color3.fromRGB(255, 225, 90),
	Color3.fromRGB(255, 140, 40),
}
local PRESENT_COLORS = {
	Color3.fromRGB(200, 30, 45),
	Color3.fromRGB(30, 130, 70),
	Color3.fromRGB(45, 100, 220),
	Color3.fromRGB(240, 240, 240),
	Color3.fromRGB(240, 180, 40),
	Color3.fromRGB(150, 60, 190),
}

local function pick(list)
	return list[rng:NextInteger(1, #list)]
end

-- Remove decoração anterior
local function getFolder(parent, name)
	local old = parent:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local mapFolder = Workspace:FindFirstChild("Map")
local lobby = mapFolder and mapFolder:FindFirstChild("Lobby")
local root = getFolder(lobby or Workspace, "ChristmasDecor")

for _, name in ipairs({ "XmasBloom", "XmasColorCorrection" }) do
	local old = Lighting:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end

local function sub(name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = root
	return f
end

-- Cria uma Part ancorada com as propriedades dadas
local function mk(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = parent
	return p
end

-- Versão "decorativa": sem colisão/consulta/toque
local function deco(parent, props)
	props.CanCollide = false
	props.CanQuery = false
	props.CanTouch = false
	return mk(parent, props)
end

local function ball(parent, name, pos, d, color, material)
	return deco(parent, {
		Name = name,
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(d, d, d),
		Position = pos,
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
	})
end

-- Luzinha colorida (pisca se LightBlink estiver ligado)
local function addLight(parent, pos, withPointLight)
	local col = pick(LIGHT_COLORS)
	local p = ball(parent, "Light", pos, 0.9, col, Enum.Material.Neon)
	p:SetAttribute("XmasGroup", rng:NextInteger(0, 2))
	p:SetAttribute("XmasColor", col)
	if withPointLight then
		local l = Instance.new("PointLight")
		l.Color = col
		l.Range = 10
		l.Brightness = 1.2
		l.Shadows = false
		l.Parent = p
	end
	return p
end

----------------------------------------------------------------------
-- Detecção de espaço livre / chão
----------------------------------------------------------------------
local ignoreList = { root }
local playersFolder = Workspace:FindFirstChild("Players")
if playersFolder then
	table.insert(ignoreList, playersFolder)
end
for _, plr in ipairs(Players:GetPlayers()) do
	if plr.Character then
		table.insert(ignoreList, plr.Character)
	end
end

local overlapParams = OverlapParams.new()
overlapParams.FilterType = Enum.RaycastFilterType.Exclude
overlapParams.FilterDescendantsInstances = ignoreList

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.FilterDescendantsInstances = ignoreList

local function floorAt(x, z)
	local hit = Workspace:Raycast(Vector3.new(x, H.FloorY + 3, z), Vector3.new(0, -20, 0), rayParams)
	if hit and math.abs(hit.Position.Y - H.FloorY) < 4 then
		return hit.Position.Y
	end
	return H.FloorY
end

-- Conta objetos visíveis que atrapalham dentro da caixa
local function countBlockers(cf, size)
	local parts = Workspace:GetPartBoundsInBox(cf, size, overlapParams)
	local n = 0
	for _, p in ipairs(parts) do
		if not p:IsA("Terrain") and p.Transparency < 0.9 then
			n = n + 1
		end
	end
	return n
end

-- Áreas reservadas (spawn, árvore, bonecos...) para a decoração não se sobrepor
local reserved = {}
local function reserve(x, z, r)
	table.insert(reserved, { x = x, z = z, r = r })
end
local function isReserved(x, z, r)
	for _, v in ipairs(reserved) do
		local dx, dz = x - v.x, z - v.z
		if math.sqrt(dx * dx + dz * dz) < v.r + r then
			return true
		end
	end
	return false
end

-- Ângulo (yaw) para o "rosto" (-Z local) de um modelo olhar para um ponto
local function faceYaw(from, to)
	return math.atan2(-(to.X - from.X), -(to.Z - from.Z))
end

local report = {}

-- Procura o ponto mais livre do hall (menos objetos no caminho, mais perto do anchor)
local function findSpot(w, d, h, anchor)
	local best, bestN, bestScore
	local x0 = H.CenterX - H.HalfX + w / 2 + 3
	local x1 = H.CenterX + H.HalfX - w / 2 - 3
	local z0 = H.CenterZ - H.HalfZ + d / 2 + 3
	local z1 = H.CenterZ + H.HalfZ - d / 2 - 3
	local radius = math.max(w, d) / 2
	for x = x0, x1, 3 do
		for z = z0, z1, 3 do
			if not isReserved(x, z, radius) then
				local y = floorAt(x, z)
				local n = countBlockers(CFrame.new(x, y + 1.2 + h / 2, z), Vector3.new(w, h, d))
				local dist = (Vector2.new(x, z) - anchor).Magnitude
				local score = n * 10000 + dist
				if not bestScore or score < bestScore then
					best, bestN, bestScore = Vector3.new(x, y, z), n, score
				end
			end
		end
	end
	return best, bestN
end

-- Posição do spawn (para não bloquear e para colocar bonecos de neve por perto)
local spawnPos
if lobby then
	local sp = lobby:FindFirstChild("Spawn")
	if sp and sp:IsA("BasePart") then
		spawnPos = sp.Position
	end
end
if not spawnPos then
	spawnPos = Vector3.new(H.CenterX + 40, H.FloorY, H.CenterZ + 23)
end
reserve(spawnPos.X, spawnPos.Z, 9)

----------------------------------------------------------------------
-- ÁRVORE DE NATAL
----------------------------------------------------------------------
local function buildTree(parent, center, S)
	local model = Instance.new("Model")
	model.Name = "ChristmasTree"

	local R = CONFIG.TreeRadius * S
	local h = CONFIG.TreeHeight * S
	local trunkH = 5 * S
	local NT = CONFIG.TreeTiers
	local foliageH = h - trunkH - 3
	local step = foliageH / NT
	local thick = step * 1.6

	-- tronco
	local trunkLen = trunkH + 4
	local trunk = mk(model, {
		Name = "Trunk",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(trunkLen, 3.4, 3.4),
		CFrame = CFrame.new(center + Vector3.new(0, trunkLen / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = BROWN,
		Material = Enum.Material.Wood,
	})
	model.PrimaryPart = trunk

	-- saia da árvore (tapete vermelho com borda branca)
	deco(model, {
		Name = "SkirtWhite",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, R * 2.5, R * 2.5),
		CFrame = CFrame.new(center.X, center.Y + 0.15, center.Z) * CFrame.Angles(0, 0, math.pi / 2),
		Color = WHITE,
		Material = Enum.Material.Fabric,
	})
	deco(model, {
		Name = "SkirtRed",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, R * 2.1, R * 2.1),
		CFrame = CFrame.new(center.X, center.Y + 0.3, center.Z) * CFrame.Angles(0, 0, math.pi / 2),
		Color = RED,
		Material = Enum.Material.Fabric,
	})

	-- núcleo em cone liso (22 discos finos)
	local baseY = center.Y + trunkH
	local function coreRadius(y)
		local f = math.clamp((y - baseY) / foliageH, 0, 1)
		return R * 0.78 * (1 - f) + 0.6
	end
	local CORE = 22
	for j = 1, CORE do
		local f = (j - 0.5) / CORE
		local cy = baseY + f * foliageH
		local r = coreRadius(cy)
		deco(model, {
			Name = "Core" .. j,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(foliageH / CORE * 1.8, r * 2, r * 2),
			CFrame = CFrame.new(center.X, cy, center.Z) * CFrame.Angles(0, 0, math.pi / 2),
			Color = (j % 2 == 0) and Color3.fromRGB(16, 88, 36) or DARK_GREEN,
			Material = Enum.Material.Grass,
		})
	end

	local ornaments = Instance.new("Folder")
	ornaments.Name = "Ornaments"
	ornaments.Parent = model
	local lights = Instance.new("Folder")
	lights.Name = "Lights"
	lights.Parent = model

	-- anéis de galhos caídos, com neve, bolas e luzinhas
	local droop = math.rad(24)
	local lightN = 0
	for i = 1, NT do
		local frac = (i - 1) / (NT - 1)
		local rOut = R * (1 - 0.86 * frac) + 0.8
		local cy = baseY + (i - 0.5) * step
		local r0 = coreRadius(cy) * 0.6
		local len = math.max(2, rOut - r0 + 0.6)
		local K = math.clamp(math.floor(rOut * 1.6) + 6, 6, 18)
		local width = math.max(1.4, 2 * math.pi * rOut / K * 1.15)
		for k = 1, K do
			local a = (k / K) * math.pi * 2 + (i % 2) * (math.pi / K)
			local ring = CFrame.new(center.X, cy, center.Z) * CFrame.Angles(0, -a, 0) * CFrame.new(r0, 0, 0)
			local tilted = ring * CFrame.Angles(0, 0, -droop)
			deco(model, {
				Name = "Branch",
				Size = Vector3.new(len, 0.55, width),
				CFrame = tilted * CFrame.new(len / 2, 0, 0),
				Color = ((i + k) % 2 == 0) and LIGHT_GREEN or DARK_GREEN,
				Material = Enum.Material.Grass,
			})
			if rng:NextInteger(1, 3) == 1 then
				deco(model, {
					Name = "SnowDust",
					Size = Vector3.new(len * 0.6, 0.25, width * 0.7),
					CFrame = tilted * CFrame.new(len * 0.62, 0.38, 0),
					Color = WHITE,
					Material = Enum.Material.Snow,
				})
			end
			if rng:NextInteger(1, 2) == 1 then
				local d = rng:NextNumber(1.5, 2.3) * S
				local o = ball(ornaments, "Ornament", (tilted * CFrame.new(len * 0.92, -0.5 - d / 2, 0)).Position, d, pick(ORNAMENT_COLORS))
				o.Reflectance = 0.25
				if rng:NextInteger(1, 6) == 1 then
					o.Material = Enum.Material.Neon
				end
			end
			if rng:NextInteger(1, 3) == 1 then
				lightN = lightN + 1
				addLight(lights, (tilted * CFrame.new(len * 0.8, 0.55, 0)).Position, lightN % 5 == 0)
			end
		end
	end

	-- fio dourado em espiral
	local beads = 110
	for k = 0, beads do
		local f = k / beads
		local y = baseY + f * foliageH * 0.95
		local rad = R * 0.95 * (1 - f) + 1.4
		local a = f * 5 * math.pi * 2
		local b = ball(
			ornaments,
			"Tinsel",
			Vector3.new(center.X + math.cos(a) * rad, y, center.Z + math.sin(a) * rad),
			0.8,
			GOLD,
			Enum.Material.Metal
		)
		b.Reflectance = 0.2
	end

	-- estrela no topo
	local starPos = center + Vector3.new(0, h - 1, 0)
	local star = ball(model, "Star", starPos, 2.6, Color3.fromRGB(255, 225, 90), Enum.Material.Neon)
	local function bar(len, rot)
		deco(model, {
			Name = "StarRay",
			Size = Vector3.new(len, 0.7, 0.7),
			CFrame = CFrame.new(starPos) * rot,
			Color = Color3.fromRGB(255, 225, 90),
			Material = Enum.Material.Neon,
		})
	end
	bar(7, CFrame.Angles(0, 0, 0))
	bar(7, CFrame.Angles(0, 0, math.pi / 2))
	bar(7, CFrame.Angles(0, math.pi / 2, 0))
	bar(5, CFrame.Angles(0, 0, math.pi / 4))
	bar(5, CFrame.Angles(0, 0, -math.pi / 4))
	bar(5, CFrame.Angles(math.pi / 4, math.pi / 2, 0))
	bar(5, CFrame.Angles(-math.pi / 4, math.pi / 2, 0))

	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 220, 150)
	glow.Range = 40
	glow.Brightness = 2
	glow.Shadows = false
	glow.Parent = star

	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkles.Color = ColorSequence.new(Color3.fromRGB(255, 230, 140))
	sparkles.LightEmission = 1
	sparkles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 0) })
	sparkles.Lifetime = NumberRange.new(1, 2)
	sparkles.Rate = 6
	sparkles.Speed = NumberRange.new(1, 3)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Parent = star

	model.Parent = parent
	return R
end

local function buildPresents(parent, center, R)
	for i = 1, 14 do
		local w = rng:NextNumber(2.2, 5)
		local ph = rng:NextNumber(2, 4.5)
		local d = rng:NextNumber(2.2, 5)
		local a = rng:NextNumber(0, math.pi * 2)
		local dist = R + rng:NextNumber(0.5, 7)
		local pos = Vector3.new(center.X + math.cos(a) * dist, center.Y + ph / 2, center.Z + math.sin(a) * dist)
		local cf = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0)

		local m = Instance.new("Model")
		m.Name = "Present" .. i
		local boxColor = pick(PRESENT_COLORS)
		local ribbonColor = (boxColor == PRESENT_COLORS[5]) and RED or GOLD

		local props = { Size = Vector3.new(w, ph, d), CFrame = cf, Color = boxColor, Name = "Box" }
		local box
		if CONFIG.SolidPresents then
			box = mk(m, props)
		else
			box = deco(m, props)
		end
		m.PrimaryPart = box

		deco(m, {
			Name = "RibbonX",
			Size = Vector3.new(w + 0.15, ph + 0.15, 0.6),
			CFrame = cf,
			Color = ribbonColor,
		})
		deco(m, {
			Name = "RibbonZ",
			Size = Vector3.new(0.6, ph + 0.3, d + 0.15),
			CFrame = cf,
			Color = ribbonColor,
		})
		local bow = deco(m, {
			Name = "Bow",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.1, 1.1, 1.1),
			CFrame = cf * CFrame.new(0, ph / 2 + 0.3, 0),
			Color = ribbonColor,
		})
		bow.Reflectance = 0.1
		m.Parent = parent
	end
end

----------------------------------------------------------------------
-- GUIRLANDAS
----------------------------------------------------------------------
local function swag(parent, a, b, sag, segs, lightCount)
	local function point(t)
		return a:Lerp(b, t) - Vector3.new(0, sag * 4 * t * (1 - t), 0)
	end
	local prev = a
	for i = 1, segs do
		local p = point(i / segs)
		local len = (p - prev).Magnitude
		deco(parent, {
			Name = "Garland",
			Size = Vector3.new(0.9, 0.9, len + 0.1),
			CFrame = CFrame.new(prev:Lerp(p, 0.5), p),
			Color = (i % 2 == 0) and LIGHT_GREEN or DARK_GREEN,
			Material = Enum.Material.Grass,
		})
		prev = p
	end
	for k = 1, lightCount do
		local pos = point(k / (lightCount + 1)) - Vector3.new(0, 0.7, 0)
		addLight(parent, pos, false)
	end
	-- laço vermelho no ponto de fixação
	for _, end_ in ipairs({ a, b }) do
		ball(parent, "BowKnot", end_ + Vector3.new(-0.7, 0, 0), 1.4, RED)
		ball(parent, "BowKnot", end_ + Vector3.new(0.7, 0, 0), 1.4, RED)
		ball(parent, "BowKnot", end_, 1.0, GOLD, Enum.Material.Metal)
	end
end

local function buildGarlands(parent)
	local y = H.FloorY + 34
	local x0 = H.CenterX - H.HalfX + 2
	local x1 = H.CenterX + H.HalfX - 2
	local count = math.max(1, math.floor((x1 - x0) / 15.5 + 0.5))
	local len = (x1 - x0) / count
	for _, z in ipairs({ H.CenterZ - H.HalfZ + 1.8, H.CenterZ + H.HalfZ - 1.8 }) do
		for i = 0, count - 1 do
			local a = Vector3.new(x0 + i * len, y, z)
			local b = Vector3.new(x0 + (i + 1) * len, y, z)
			swag(parent, a, b, 3.5, 10, 5)
		end
	end
end

----------------------------------------------------------------------
-- COROAS DE NATAL NAS PAREDES
----------------------------------------------------------------------
local function buildWreath(parent, pos, sg)
	-- sg = +1 se o lado do hall é +Z, -1 se é -Z
	local m = Instance.new("Model")
	m.Name = "Wreath"
	for i = 1, 14 do
		local a = (i / 14) * math.pi * 2
		ball(
			m,
			"Leaf",
			pos + Vector3.new(math.cos(a) * 3.2, math.sin(a) * 3.2, 0),
			1.8,
			(i % 2 == 0) and LIGHT_GREEN or DARK_GREEN,
			Enum.Material.Grass
		)
	end
	for i = 1, 5 do
		local a = rng:NextNumber(0, math.pi * 2)
		ball(m, "Berry", pos + Vector3.new(math.cos(a) * 3.2, math.sin(a) * 3.2, sg * 0.6), 0.7, RED)
	end
	-- laço embaixo
	ball(m, "Bow", pos + Vector3.new(-0.9, -3.3, sg * 0.5), 1.6, RED)
	ball(m, "Bow", pos + Vector3.new(0.9, -3.3, sg * 0.5), 1.6, RED)
	ball(m, "BowCenter", pos + Vector3.new(0, -3.3, sg * 0.7), 1.1, GOLD, Enum.Material.Metal)
	-- luzinhas
	for i = 1, 5 do
		local a = (i / 5) * math.pi * 2
		addLight(m, pos + Vector3.new(math.cos(a) * 3.2, math.sin(a) * 3.2, sg * 1.0), false)
	end
	m.Parent = parent
end

local function buildWreaths(parent)
	local y = H.FloorY + 14
	local x = H.CenterX - H.HalfX + 14
	local sides = {
		{ z = H.CenterZ - H.HalfZ + 1.8, sg = 1 },
		{ z = H.CenterZ + H.HalfZ - 1.8, sg = -1 },
	}
	while x <= H.CenterX + H.HalfX - 14 do
		for _, w in ipairs(sides) do
			local pos = Vector3.new(x, y, w.z)
			if not isReserved(pos.X, pos.Z, 4) and countBlockers(CFrame.new(pos), Vector3.new(7.5, 8.5, 2.6)) == 0 then
				buildWreath(parent, pos, w.sg)
			end
		end
		x = x + 18
	end
end

----------------------------------------------------------------------
-- BENGALAS DOCES
----------------------------------------------------------------------
local function candyCane(parent, base, yaw, h)
	local cf = CFrame.new(base) * CFrame.Angles(0, yaw, 0)
	local m = Instance.new("Model")
	m.Name = "CandyCane"
	local segs = 8
	local seg = h / segs
	for i = 1, segs do
		deco(m, {
			Name = "Stem",
			Size = Vector3.new(0.9, seg + 0.02, 0.9),
			CFrame = cf * CFrame.new(0, (i - 0.5) * seg, 0),
			Color = (i % 2 == 1) and RED or WHITE,
		})
	end
	local prev = Vector3.new(0, h, 0)
	for k = 1, 7 do
		local a = math.pi - (k / 7) * math.pi
		local pt = Vector3.new(1.6 + 1.6 * math.cos(a), h + 1.6 * math.sin(a), 0)
		local len = (pt - prev).Magnitude
		deco(m, {
			Name = "Hook",
			Size = Vector3.new(0.9, 0.9, len + 0.05),
			CFrame = cf * CFrame.new((prev + pt) / 2, pt),
			Color = (k % 2 == 1) and WHITE or RED,
		})
		prev = pt
	end
	m.Parent = parent
end

local function buildCandyCanes(parent)
	local x = H.CenterX - H.HalfX + 10
	local flip = false
	while x <= H.CenterX + H.HalfX - 10 do
		local z = flip and (H.CenterZ + H.HalfZ - 3.5) or (H.CenterZ - H.HalfZ + 3.5)
		local y = floorAt(x, z)
		if not isReserved(x, z, 2) and countBlockers(CFrame.new(x + 1.5, y + 6, z), Vector3.new(5, 10, 3)) == 0 then
			candyCane(parent, Vector3.new(x, y, z), flip and math.pi or 0, 9)
		end
		flip = not flip
		x = x + 14
	end
end

----------------------------------------------------------------------
-- BONECOS DE NEVE
----------------------------------------------------------------------
local function snowman(parent, pos, yaw)
	local m = Instance.new("Model")
	m.Name = "Snowman"
	local base = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
	local function b(name, offset, d, color, material)
		local p = deco(m, {
			Name = name,
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(d, d, d),
			CFrame = base * CFrame.new(offset),
			Color = color,
			Material = material or Enum.Material.SmoothPlastic,
		})
		return p
	end
	b("Body", Vector3.new(0, 2.5, 0), 5, WHITE, Enum.Material.Snow)
	b("Middle", Vector3.new(0, 6.3, 0), 3.6, WHITE, Enum.Material.Snow)
	b("Head", Vector3.new(0, 9.0, 0), 2.6, WHITE, Enum.Material.Snow)
	-- olhos e botões
	b("Eye", Vector3.new(-0.5, 9.3, -1.2), 0.35, Color3.fromRGB(15, 15, 15))
	b("Eye", Vector3.new(0.5, 9.3, -1.2), 0.35, Color3.fromRGB(15, 15, 15))
	for i = 1, 3 do
		b("Button", Vector3.new(0, 4.8 + i * 0.7, -1.7 + (i == 2 and 0.1 or 0)), 0.5, Color3.fromRGB(15, 15, 15))
	end
	-- nariz de cenoura
	deco(m, {
		Name = "Nose",
		Size = Vector3.new(0.4, 0.4, 1.4),
		CFrame = base * CFrame.new(0, 9.0, -1.9),
		Color = Color3.fromRGB(255, 130, 30),
	})
	-- cachecol
	deco(m, {
		Name = "Scarf",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.8, 3.0, 3.0),
		CFrame = base * CFrame.new(0, 7.8, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color = RED,
	})
	deco(m, {
		Name = "ScarfEnd",
		Size = Vector3.new(0.7, 2.2, 0.4),
		CFrame = base * CFrame.new(0.9, 6.6, -1.5) * CFrame.Angles(0, 0, math.rad(-10)),
		Color = RED,
	})
	-- chapéu
	deco(m, {
		Name = "HatBrim",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 3.4, 3.4),
		CFrame = base * CFrame.new(0, 10.2, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(20, 20, 20),
	})
	deco(m, {
		Name = "HatTop",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.8, 2.2, 2.2),
		CFrame = base * CFrame.new(0, 11.2, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(20, 20, 20),
	})
	-- braços de galho
	for _, side in ipairs({ -1, 1 }) do
		deco(m, {
			Name = "Arm",
			Size = Vector3.new(3.2, 0.3, 0.3),
			CFrame = base * CFrame.new(side * 2.8, 7.2, 0) * CFrame.Angles(0, 0, side * math.rad(25)),
			Color = BROWN,
			Material = Enum.Material.Wood,
		})
	end
	m.Parent = parent
end

local function buildSnowmen(parent, lookAt)
	local anchor = Vector2.new(spawnPos.X, spawnPos.Z)
	for i = 1, 2 do
		local spot, n = findSpot(6, 6, 11, anchor)
		if spot and n == 0 then
			snowman(parent, spot, faceYaw(spot, lookAt) + rng:NextNumber(-0.4, 0.4))
			reserve(spot.X, spot.Z, 4)
		end
	end
end

----------------------------------------------------------------------
-- FAIXA "FELIZ NATAL!"
----------------------------------------------------------------------
local function buildBanner(parent)
	local z = H.CenterZ - H.HalfZ + 1.6
	local y = H.FloorY + 22
	for _, off in ipairs({ 0, -20, 20, -40, 40 }) do
		local pos = Vector3.new(H.CenterX + off, y, z)
		if not isReserved(pos.X, pos.Z, 11) and countBlockers(CFrame.new(pos), Vector3.new(24, 5, 2.4)) == 0 then
			local board = deco(parent, {
				Name = "Banner",
				Size = Vector3.new(22, 4, 0.6),
				Position = pos,
				Color = Color3.fromRGB(120, 15, 25),
			})
			local gui = Instance.new("SurfaceGui")
			gui.Face = Enum.NormalId.Back
			gui.PixelsPerStud = 50
			gui.Parent = board
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.Text = CONFIG.BannerText
			label.TextScaled = true
			label.Font = Enum.Font.GothamBold
			label.TextColor3 = GOLD
			label.Parent = gui
			-- cordinhas
			for _, sx in ipairs({ -10, 10 }) do
				deco(parent, {
					Name = "BannerRope",
					Size = Vector3.new(0.25, 3, 0.25),
					Position = pos + Vector3.new(sx, 3.5, 0),
					Color = GOLD,
				})
			end
			return
		end
	end
end

----------------------------------------------------------------------
-- CASINHA DE BISCOITO (GINGERBREAD)
----------------------------------------------------------------------
local function gingerbreadHouse(parent, pos, yaw)
	local m = Instance.new("Model")
	m.Name = "GingerbreadHouse"
	local base = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
	local BISCUIT = Color3.fromRGB(176, 108, 50)
	local DARKB = Color3.fromRGB(110, 62, 30)
	local wallH = 7

	local function part(name, size, cf, color, material, solid, shape)
		local props = { Name = name, Size = size, CFrame = cf, Color = color, Material = material or Enum.Material.SmoothPlastic }
		if shape then
			props.Shape = shape
		end
		if solid then
			return mk(m, props)
		end
		return deco(m, props)
	end

	-- base de neve e paredes
	part("SnowBase", Vector3.new(11.6, 0.8, 11.6), base * CFrame.new(0, 0.4, 0), WHITE, Enum.Material.Snow, false)
	part("Walls", Vector3.new(10, wallH, 10), base * CFrame.new(0, wallH / 2, 0), BISCUIT, nil, true)

	-- empenas (triângulo em degraus) para fechar a frente e o fundo
	for k = 1, 4 do
		local w = 10 * (1 - (k - 0.5) / 4) * 0.9
		part("Gable", Vector3.new(w, 1, 10), base * CFrame.new(0, wallH + k - 0.5, 0), BISCUIT, nil, false)
	end

	-- telhado
	local rise, half = 4, 5
	local theta = math.atan(rise / half)
	local slabLen = math.sqrt(rise * rise + half * half) + 1.2
	for _, side in ipairs({ -1, 1 }) do
		local slab = base * CFrame.new(side * half / 2, wallH + rise / 2 + 0.4, 0) * CFrame.Angles(0, 0, -side * theta)
		part("Roof", Vector3.new(slabLen, 0.7, 12.6), slab, DARKB, nil, false)
		part("RoofSnow", Vector3.new(slabLen * 0.82, 0.35, 11.6), slab * CFrame.new(0, 0.5, 0), WHITE, Enum.Material.Snow, false)
		-- glacê pingando no beiral
		part("Icing", Vector3.new(0.5, 0.5, 12.6), slab * CFrame.new(side * (slabLen / 2 - 0.25), 0.1, 0), WHITE, nil, false)
		for z = -6, 6, 1.5 do
			ball(m, "Drip", (slab * CFrame.new(side * (slabLen / 2 - 0.2), -0.45, z)).Position, 0.9, WHITE)
		end
		-- balas de goma no telhado
		for _ = 1, 12 do
			local u = rng:NextNumber(-slabLen * 0.33, slabLen * 0.33)
			local v = rng:NextNumber(-5, 5)
			local col = (rng:NextInteger(1, 4) == 1) and WHITE or pick(ORNAMENT_COLORS)
			ball(m, "Gumdrop", (slab * CFrame.new(u, 0.95, v)).Position, 0.8, col)
		end
	end

	-- porta
	part("DoorFrame", Vector3.new(3.4, 4.9, 0.2), base * CFrame.new(0, 2.45, -5.05), WHITE, nil, false)
	part("Door", Vector3.new(2.6, 4.4, 0.3), base * CFrame.new(0, 2.2, -5.2), DARKB, Enum.Material.Wood, false)
	ball(m, "Knob", (base * CFrame.new(0.8, 2.2, -5.45)).Position, 0.4, GOLD, Enum.Material.Metal)

	-- janelas acesas
	for _, sx in ipairs({ -3.3, 3.3 }) do
		part("WindowFrame", Vector3.new(2.8, 2.8, 0.2), base * CFrame.new(sx, 4.2, -5.05), WHITE, nil, false)
		local glass = part("Window", Vector3.new(2.2, 2.2, 0.2), base * CFrame.new(sx, 4.2, -5.2), Color3.fromRGB(255, 210, 120), Enum.Material.Neon, false)
		part("BarH", Vector3.new(2.4, 0.25, 0.2), base * CFrame.new(sx, 4.2, -5.32), WHITE, nil, false)
		part("BarV", Vector3.new(0.25, 2.4, 0.2), base * CFrame.new(sx, 4.2, -5.32), WHITE, nil, false)
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 200, 110)
		l.Range = 16
		l.Brightness = 1.5
		l.Shadows = false
		l.Parent = glass
	end

	-- chaminé com fumaça
	local chimney = part("Chimney", Vector3.new(1.8, 3.8, 1.8), base * CFrame.new(2.4, 10.4, 2.5), Color3.fromRGB(150, 65, 48), Enum.Material.Brick, false)
	part("ChimneySnow", Vector3.new(2.2, 0.4, 2.2), base * CFrame.new(2.4, 12.5, 2.5), WHITE, Enum.Material.Snow, false)
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(200, 200, 205))
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 3.5) })
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	smoke.Lifetime = NumberRange.new(3, 4)
	smoke.Rate = 5
	smoke.Speed = NumberRange.new(2, 3)
	smoke.EmissionDirection = Enum.NormalId.Top
	smoke.Parent = chimney

	-- bengalas nos cantos da frente
	for _, sx in ipairs({ -6.3, 6.3 }) do
		candyCane(m, (base * CFrame.new(sx, 0, -6.3)).Position, yaw, 5)
	end
	m.Parent = parent
end

local function buildHouse(parent)
	local spot, n = findSpot(14, 14, 13, Vector2.new(H.CenterX - 40, H.CenterZ))
	if spot and n == 0 then
		gingerbreadHouse(parent, spot, faceYaw(spot, Vector3.new(H.CenterX, 0, H.CenterZ)))
		reserve(spot.X, spot.Z, 9)
	else
		table.insert(report, "Sem espaço livre para a casinha de biscoito (ela foi pulada).")
	end
end

----------------------------------------------------------------------
-- LAREIRA COM MEIAS
----------------------------------------------------------------------
local function placeFireplace(parent, x, wallZ, sg)
	local m = Instance.new("Model")
	m.Name = "Fireplace"
	local base = CFrame.new(x, H.FloorY, wallZ) * (sg == 1 and CFrame.new() or CFrame.Angles(0, math.pi, 0))
	local BRICK = Color3.fromRGB(150, 65, 48)
	local WOOD = Color3.fromRGB(80, 50, 30)

	local function part(name, size, off, color, material, solid, rot, shape)
		local props = {
			Name = name,
			Size = size,
			CFrame = base * CFrame.new(off) * (rot or CFrame.new()),
			Color = color,
			Material = material or Enum.Material.SmoothPlastic,
		}
		if shape then
			props.Shape = shape
		end
		if solid then
			return mk(m, props)
		end
		return deco(m, props)
	end
	local function at(px, py, pz)
		return (base * CFrame.new(px, py, pz)).Position
	end

	part("Hearth", Vector3.new(14, 0.6, 5.2), Vector3.new(0, 0.3, 2.6), Color3.fromRGB(90, 90, 96), Enum.Material.Slate, true)
	part("Body", Vector3.new(12, 9, 3.4), Vector3.new(0, 4.5, 1.7), BRICK, Enum.Material.Brick, true)
	part("Breast", Vector3.new(8, 9, 2), Vector3.new(0, 14, 1.0), BRICK, Enum.Material.Brick, true)
	part("Firebox", Vector3.new(6, 5, 0.3), Vector3.new(0, 3.1, 3.5), Color3.fromRGB(12, 10, 10), nil, false)
	part("Lintel", Vector3.new(7.6, 0.8, 0.5), Vector3.new(0, 5.9, 3.55), Color3.fromRGB(190, 190, 195), Enum.Material.Slate, false)
	for _, sx in ipairs({ -3.4, 3.4 }) do
		part("Jamb", Vector3.new(0.8, 5.6, 0.5), Vector3.new(sx, 3.1, 3.55), Color3.fromRGB(190, 190, 195), Enum.Material.Slate, false)
	end

	-- toras e fogo
	part("Log", Vector3.new(4.6, 0.9, 0.9), Vector3.new(0, 1.05, 3.9), BROWN, Enum.Material.Wood, false, nil, Enum.PartType.Cylinder)
	part("Log", Vector3.new(3, 0.9, 0.9), Vector3.new(0, 1.9, 3.9), BROWN, Enum.Material.Wood, false, CFrame.Angles(0, math.pi / 2, 0), Enum.PartType.Cylinder)
	local flame = part("FireSource", Vector3.new(2, 0.5, 1), Vector3.new(0, 1.7, 3.9), WHITE, nil, false)
	flame.Transparency = 1
	local fire = Instance.new("Fire")
	fire.Size = 6
	fire.Heat = 8
	fire.Color = Color3.fromRGB(255, 150, 40)
	fire.SecondaryColor = Color3.fromRGB(220, 40, 20)
	fire.Parent = flame
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 150, 60)
	glow.Range = 30
	glow.Brightness = 2.5
	glow.Shadows = false
	glow.Parent = flame

	-- prateleira e enfeites
	part("Mantel", Vector3.new(14.4, 0.9, 4.8), Vector3.new(0, 9.45, 2.4), WOOD, Enum.Material.Wood, true)
	part("MantelGarland", Vector3.new(13.6, 0.7, 1.0), Vector3.new(0, 10.25, 2.8), LIGHT_GREEN, Enum.Material.Grass, false)
	for lx = -6, 6, 1.5 do
		addLight(m, at(lx, 10.7, 3.0), false)
	end
	for _, cx in ipairs({ -6.3, 6.3 }) do
		part("Candle", Vector3.new(1.8, 0.7, 0.7), Vector3.new(cx, 10.9, 1.6), WHITE, nil, false, CFrame.Angles(0, 0, math.pi / 2), Enum.PartType.Cylinder)
		local fl = ball(m, "Flame", at(cx, 11.95, 1.6), 0.45, Color3.fromRGB(255, 180, 60), Enum.Material.Neon)
		local cl = Instance.new("PointLight")
		cl.Color = Color3.fromRGB(255, 180, 90)
		cl.Range = 12
		cl.Brightness = 1
		cl.Shadows = false
		cl.Parent = fl
	end

	-- meias penduradas
	local sockColors = { RED, Color3.fromRGB(30, 130, 70), RED, Color3.fromRGB(30, 130, 70) }
	for i, sx in ipairs({ -4.5, -1.5, 1.5, 4.5 }) do
		local c = sockColors[i]
		part("Stocking", Vector3.new(1.2, 2.6, 0.7), Vector3.new(sx, 7.7, 5.15), c, Enum.Material.Fabric, false)
		part("StockingFoot", Vector3.new(1.9, 0.9, 0.7), Vector3.new(sx + 0.4, 6.55, 5.15), c, Enum.Material.Fabric, false)
		part("StockingCuff", Vector3.new(1.5, 0.6, 0.8), Vector3.new(sx, 8.85, 5.15), WHITE, Enum.Material.Fabric, false)
	end

	m.Parent = parent
	-- coroa em cima da lareira
	buildWreath(parent, Vector3.new(x, H.FloorY + 14.2, wallZ + sg * 3.0), sg)
end

local function buildFireplace(parent)
	local walls = {
		{ z = H.CenterZ - H.HalfZ, sg = 1 },
		{ z = H.CenterZ + H.HalfZ, sg = -1 },
	}
	for _, dx in ipairs({ 0, -22, 22, -40, 40, -50, 50 }) do
		for _, w in ipairs(walls) do
			local x = H.CenterX + dx
			local cz = w.z + w.sg * 3.2
			if not isReserved(x, cz, 7) and countBlockers(CFrame.new(x, H.FloorY + 9.5, cz), Vector3.new(14.5, 18, 6.4)) == 0 then
				placeFireplace(parent, x, w.z, w.sg)
				reserve(x, cz, 8)
				return
			end
		end
	end
	table.insert(report, "Sem parede livre para a lareira (ela foi pulada).")
end

----------------------------------------------------------------------
-- QUEBRA-NOZES
----------------------------------------------------------------------
local function nutcracker(parent, pos, yaw)
	local m = Instance.new("Model")
	m.Name = "Nutcracker"
	local base = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
	local SKIN = Color3.fromRGB(240, 200, 165)
	local BLACK = Color3.fromRGB(18, 18, 20)
	local BLUE = Color3.fromRGB(25, 45, 110)

	local function part(name, size, off, color, shape, rot, material)
		local props = {
			Name = name,
			Size = size,
			CFrame = base * CFrame.new(off) * (rot or CFrame.new()),
			Color = color,
			Material = material or Enum.Material.SmoothPlastic,
		}
		if shape then
			props.Shape = shape
		end
		return deco(m, props)
	end

	part("Plinth", Vector3.new(4.6, 0.8, 4.6), Vector3.new(0, 0.4, 0), Color3.fromRGB(60, 40, 25), nil, nil, Enum.Material.Wood)
	for _, sx in ipairs({ -0.8, 0.8 }) do
		part("Leg", Vector3.new(1.4, 3.4, 1.5), Vector3.new(sx, 2.5, 0), BLUE)
		part("Boot", Vector3.new(1.5, 0.9, 2.0), Vector3.new(sx, 1.25, -0.2), BLACK)
	end
	part("Body", Vector3.new(3.4, 4.2, 2.2), Vector3.new(0, 6.3, 0), RED, nil, nil, Enum.Material.Fabric)
	part("Belt", Vector3.new(3.5, 0.6, 2.3), Vector3.new(0, 4.5, 0), BLACK)
	part("Buckle", Vector3.new(0.9, 0.6, 0.2), Vector3.new(0, 4.5, -1.2), GOLD, nil, nil, Enum.Material.Metal)
	for _, sx in ipairs({ -0.95, 0.95 }) do
		part("Trim", Vector3.new(0.4, 3.4, 0.2), Vector3.new(sx, 6.6, -1.15), GOLD, nil, nil, Enum.Material.Metal)
	end
	for i = 1, 3 do
		ball(m, "Button", (base * CFrame.new(0, 5.2 + i * 0.7, -1.25)).Position, 0.45, GOLD, Enum.Material.Metal)
	end
	for _, sx in ipairs({ -2.3, 2.3 }) do
		part("Arm", Vector3.new(1.0, 3.6, 1.1), Vector3.new(sx, 6.5, 0), RED, nil, nil, Enum.Material.Fabric)
		ball(m, "Hand", (base * CFrame.new(sx, 4.5, 0)).Position, 1.1, WHITE)
		part("Epaulet", Vector3.new(1.3, 0.35, 1.5), Vector3.new(sx, 8.5, 0), GOLD, nil, nil, Enum.Material.Metal)
	end
	-- cabeça
	part("Head", Vector3.new(2.6, 2.6, 2.4), Vector3.new(0, 9.9, 0), SKIN)
	part("Nose", Vector3.new(0.5, 0.5, 0.4), Vector3.new(0, 9.8, -1.3), Color3.fromRGB(220, 160, 130))
	for _, sx in ipairs({ -0.6, 0.6 }) do
		part("Eye", Vector3.new(0.4, 0.4, 0.2), Vector3.new(sx, 10.4, -1.22), BLACK)
	end
	part("Mouth", Vector3.new(2.0, 0.55, 0.25), Vector3.new(0, 9.1, -1.22), Color3.fromRGB(60, 20, 20))
	part("Beard", Vector3.new(2.5, 1.1, 0.5), Vector3.new(0, 8.5, -1.05), WHITE, nil, nil, Enum.Material.Fabric)
	-- chapéu alto
	part("Hat", Vector3.new(2.8, 3.0, 3.0), Vector3.new(0, 12.6, 0), BLACK, Enum.PartType.Cylinder, CFrame.Angles(0, 0, math.pi / 2))
	part("HatBand", Vector3.new(0.5, 3.15, 3.15), Vector3.new(0, 11.5, 0), GOLD, Enum.PartType.Cylinder, CFrame.Angles(0, 0, math.pi / 2), Enum.Material.Metal)
	ball(m, "Plume", (base * CFrame.new(0, 14.4, 0)).Position, 1.0, WHITE)
	-- bastão
	part("Staff", Vector3.new(0.35, 9, 0.35), Vector3.new(3.1, 5, -0.7), Color3.fromRGB(110, 70, 40), nil, nil, Enum.Material.Wood)
	ball(m, "StaffTip", (base * CFrame.new(3.1, 9.7, -0.7)).Position, 0.9, GOLD, Enum.Material.Metal)
	m.Parent = parent
end

local function buildNutcrackers(parent, treeCenter, R)
	for _, side in ipairs({ -1, 1 }) do
		local anchor = Vector2.new(treeCenter.X + side * (R + 13), treeCenter.Z)
		local spot, n = findSpot(6, 6, 15, anchor)
		if spot and n == 0 then
			nutcracker(parent, spot, faceYaw(spot, treeCenter))
			reserve(spot.X, spot.Z, 4)
		end
	end
end

----------------------------------------------------------------------
-- CHAPÉUS DE PAPAI NOEL (NPCs e jogadores)
----------------------------------------------------------------------
local function santaHat(head, owner)
	local s = 1.15 * math.min(head.Size.X, head.Size.Z)
	local top = head.CFrame * CFrame.new(0, head.Size.Y / 2, 0)
	local m = Instance.new("Model")
	m.Name = "XmasHat"
	local pieces = {}

	local function piece(shape, size, offset, color)
		local p = Instance.new("Part")
		p.Name = "HatPart"
		p.Shape = shape
		p.Size = size
		p.Material = Enum.Material.Fabric
		p.Color = color
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.Anchored = false
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		local cf = top * CFrame.new(offset)
		if shape == Enum.PartType.Cylinder then
			cf = cf * CFrame.Angles(0, 0, math.pi / 2)
		end
		p.CFrame = cf
		p.Parent = m
		table.insert(pieces, p)
	end

	piece(Enum.PartType.Cylinder, Vector3.new(0.32 * s, 1.3 * s, 1.3 * s), Vector3.new(0, 0.06 * s, 0), WHITE)
	local diam = { 1.05, 0.82, 0.6, 0.38 }
	for k = 1, 4 do
		piece(
			Enum.PartType.Cylinder,
			Vector3.new(0.26 * s, diam[k] * s, diam[k] * s),
			Vector3.new((k - 1) * 0.06 * s, (0.22 + 0.22 * (k - 1)) * s, 0),
			RED
		)
	end
	piece(Enum.PartType.Ball, Vector3.new(0.34 * s, 0.34 * s, 0.34 * s), Vector3.new(0.2 * s, 1.1 * s, 0), WHITE)

	m.Parent = owner
	for _, p in ipairs(pieces) do
		local w = Instance.new("WeldConstraint")
		w.Part0 = head
		w.Part1 = p
		w.Parent = p
	end
end

local function buildNpcHats()
	local npcs = lobby and lobby:FindFirstChild("NPCs")
	if not npcs then
		return
	end
	for _, npc in ipairs(npcs:GetChildren()) do
		local old = npc:FindFirstChild("XmasHat")
		if old then
			old:Destroy()
		end
		if npc:IsA("Model") then
			local head = npc:FindFirstChild("Head", true)
			if head and head:IsA("BasePart") and head.Size.Y < 4 then
				santaHat(head, npc)
			end
		end
	end
end

local function buildPlayerHats()
	if not IS_RUNTIME then
		return
	end
	local function onCharacter(char)
		local head = char:WaitForChild("Head", 10)
		if head and head:IsA("BasePart") and not char:FindFirstChild("XmasHat") then
			santaHat(head, char)
		end
	end
	local function onPlayer(plr)
		plr.CharacterAdded:Connect(onCharacter)
		if plr.Character then
			task.spawn(onCharacter, plr.Character)
		end
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		onPlayer(plr)
	end
	Players.PlayerAdded:Connect(onPlayer)
end

----------------------------------------------------------------------
-- MÚSICA (opcional)
----------------------------------------------------------------------
local function buildMusic()
	if CONFIG.MusicId and CONFIG.MusicId ~= "" then
		local snd = Instance.new("Sound")
		snd.Name = "XmasMusic"
		snd.SoundId = CONFIG.MusicId
		snd.Looped = true
		snd.Volume = CONFIG.MusicVolume
		snd.Playing = true
		snd.Parent = root
	end
end

----------------------------------------------------------------------
-- NEVE
----------------------------------------------------------------------
local function buildSnow(parent)
	local part = deco(parent, {
		Name = "SnowEmitter",
		Size = Vector3.new(H.HalfX * 2 - 4, 1, H.HalfZ * 2 - 4),
		Position = Vector3.new(H.CenterX, H.FloorY + 40, H.CenterZ),
		Transparency = 1,
	})
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
	e.LightEmission = 0.3
	e.Size = NumberSequence.new(0.55)
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.1, 0.1),
		NumberSequenceKeypoint.new(0.85, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = NumberRange.new(7, 9)
	e.Rate = 60
	e.Speed = NumberRange.new(4, 6)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-40, 40)
	e.SpreadAngle = Vector2.new(15, 15)
	e.Shape = Enum.ParticleEmitterShape.Box
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Parent = part
end

----------------------------------------------------------------------
-- ANIMAÇÃO DAS LUZES
----------------------------------------------------------------------
local ANIMATOR_SOURCE = [==[
local folder = script.Parent
local lights = {}
for _, d in ipairs(folder:GetDescendants()) do
	if d:IsA("BasePart") and d:GetAttribute("XmasGroup") ~= nil then
		table.insert(lights, d)
	end
end
local phase = 0
while true do
	phase = (phase + 1) % 3
	for _, p in ipairs(lights) do
		local on = p:GetAttribute("XmasGroup") ~= phase
		local base = p:GetAttribute("XmasColor")
		p.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
		p.Color = on and base or base:Lerp(Color3.new(0, 0, 0), 0.7)
		local pl = p:FindFirstChildOfClass("PointLight")
		if pl then
			pl.Enabled = on
		end
	end
	task.wait(0.7)
end
]==]

local function startBlinking(folder)
	if IS_RUNTIME then
		-- Em jogo: roda direto (Script não pode escrever .Source)
		task.spawn(function()
			local lights = {}
			for _, d in ipairs(folder:GetDescendants()) do
				if d:IsA("BasePart") and d:GetAttribute("XmasGroup") ~= nil then
					table.insert(lights, d)
				end
			end
			local phase = 0
			while folder.Parent do
				phase = (phase + 1) % 3
				for _, p in ipairs(lights) do
					if p.Parent then
						local on = p:GetAttribute("XmasGroup") ~= phase
						local base = p:GetAttribute("XmasColor")
						p.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
						p.Color = on and base or base:Lerp(Color3.new(0, 0, 0), 0.7)
						local pl = p:FindFirstChildOfClass("PointLight")
						if pl then
							pl.Enabled = on
						end
					end
				end
				task.wait(0.7)
			end
		end)
	else
		-- No Studio (edit): cria um Script dentro da pasta que pisca quando der Play
		local ok = pcall(function()
			local s = Instance.new("Script")
			s.Name = "XmasLightsAnimator"
			s.Source = ANIMATOR_SOURCE
			s.Parent = folder
		end)
		if not ok then
			warn("[ChristmasLobby] Não consegui criar o script de luzes piscando (as luzes ficam fixas).")
		end
	end
end

----------------------------------------------------------------------
-- CONSTRUÇÃO
----------------------------------------------------------------------
-- Árvore: tenta tamanho cheio, depois menores, até achar espaço livre
local treeFolder = sub("Tree")
local treeCenter, treeScale
if CONFIG.TreePosition then
	treeCenter, treeScale = CONFIG.TreePosition, 1
else
	local anchor = Vector2.new(H.CenterX, H.CenterZ)
	local bestSpot, bestN, bestS
	for _, S in ipairs({ 1, 0.85, 0.7 }) do
		local R = CONFIG.TreeRadius * S
		local spot, n = findSpot(R * 2 + 2, R * 2 + 2, CONFIG.TreeHeight * S, anchor)
		if spot and (not bestN or n < bestN) then
			bestSpot, bestN, bestS = spot, n, S
		end
		if n == 0 then
			break
		end
	end
	treeCenter, treeScale = bestSpot, bestS
	if bestN and bestN > 0 then
		table.insert(report, "A árvore ficou num lugar com " .. bestN .. " objeto(s) no caminho. Mova o modelo ChristmasTree (PivotTo) ou defina CONFIG.TreePosition.")
	end
end

local R = buildTree(treeFolder, treeCenter, treeScale)
reserve(treeCenter.X, treeCenter.Z, R + 9)
buildPresents(sub("Presents"), treeCenter, R)

if CONFIG.Fireplace then
	buildFireplace(sub("Fireplace"))
end
if CONFIG.GingerbreadHouse then
	buildHouse(sub("Gingerbread"))
end
if CONFIG.Nutcrackers then
	buildNutcrackers(sub("Nutcrackers"), treeCenter, R)
end

if CONFIG.Garlands then
	buildGarlands(sub("Garlands"))
end
if CONFIG.Wreaths then
	buildWreaths(sub("Wreaths"))
end
if CONFIG.CandyCanes then
	buildCandyCanes(sub("CandyCanes"))
end
if CONFIG.Snowmen then
	buildSnowmen(sub("Snowmen"), treeCenter)
end
if CONFIG.Banner then
	buildBanner(sub("Banner"))
end
if CONFIG.Snow then
	buildSnow(sub("Effects"))
end

if CONFIG.ChangeLighting then
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "XmasBloom"
	bloom.Intensity = 0.35
	bloom.Size = 20
	bloom.Threshold = 0.95
	bloom.Parent = Lighting

	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "XmasColorCorrection"
	cc.TintColor = Color3.fromRGB(255, 244, 238)
	cc.Saturation = 0.08
	cc.Contrast = 0.04
	cc.Parent = Lighting
end

if CONFIG.LightBlink then
	startBlinking(root)
end

if CONFIG.NpcHats then
	buildNpcHats()
end
if CONFIG.PlayerHats then
	buildPlayerHats()
end
buildMusic()

pcall(function()
	game:GetService("ChangeHistoryService"):SetWaypoint("Christmas Lobby")
end)

print(string.format(
	"[ChristmasLobby] Pronto! Árvore em (%.0f, %.0f, %.0f), escala %.2f. Decoração em %s",
	treeCenter.X,
	treeCenter.Y,
	treeCenter.Z,
	treeScale,
	root:GetFullName()
))
for _, line in ipairs(report) do
	warn("[ChristmasLobby] " .. line)
end
