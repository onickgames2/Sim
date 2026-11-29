--[[
	🎄 ChristmasLobby.lua — Versão de Natal do lobby (Forsaken)

	COMO USAR (escolha UMA das formas):
	  A) Studio, modo Edit: View > Command Bar, cole o script INTEIRO e dê Enter.
	     Tudo é criado de forma permanente no seu place (dá pra mover/apagar à mão).
	  B) Coloque como Script em ServerScriptService: a decoração é montada
	     toda vez que o jogo inicia.

	Rodar de novo apaga a decoração antiga (Map.Lobby.ChristmasDecor) e refaz tudo.

	O que cria:
	  - Árvore de Natal gigante (tiers, enfeites, luzes piscando, fio dourado, estrela)
	  - Presentes embaixo da árvore
	  - Guirlandas com luzinhas nas duas paredes compridas do hall
	  - Coroas de Natal nas paredes
	  - Bengalas doces, bonecos de neve perto do spawn
	  - Faixa "FELIZ NATAL!", neve caindo e brilho (bloom) no Lighting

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

	-- tiers de folhas
	local tiers = {}
	for i = 1, NT do
		local frac = (i - 1) / (NT - 1)
		local r = R * (1 - 0.86 * frac)
		local cy = center.Y + trunkH + (i - 0.5) * step
		tiers[i] = { r = r, cy = cy }
		deco(model, {
			Name = "Tier" .. i,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(thick, r * 2, r * 2),
			CFrame = CFrame.new(center.X, cy, center.Z) * CFrame.Angles(0, 0, math.pi / 2),
			Color = (i % 2 == 0) and LIGHT_GREEN or DARK_GREEN,
			Material = Enum.Material.Grass,
		})
	end

	local ornaments = Instance.new("Folder")
	ornaments.Name = "Ornaments"
	ornaments.Parent = model
	local lights = Instance.new("Folder")
	lights.Name = "Lights"
	lights.Parent = model

	for i, t in ipairs(tiers) do
		-- bolas penduradas na borda de baixo
		local count = math.floor(t.r * 1.1) + 3
		for _ = 1, count do
			local a = rng:NextNumber(0, math.pi * 2)
			local d = rng:NextNumber(1.5, 2.3) * S
			local col = pick(ORNAMENT_COLORS)
			local o = ball(
				ornaments,
				"Ornament",
				Vector3.new(center.X + math.cos(a) * t.r * 0.97, t.cy - thick / 2 + 0.2, center.Z + math.sin(a) * t.r * 0.97),
				d,
				col
			)
			o.Reflectance = 0.25
			if rng:NextInteger(1, 6) == 1 then
				o.Material = Enum.Material.Neon
			end
		end
		-- luzinhas na borda de cima
		for k = 1, 6 do
			local a = (k / 6) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
			addLight(
				lights,
				Vector3.new(center.X + math.cos(a) * t.r * 0.94, t.cy + thick / 2 - 0.4, center.Z + math.sin(a) * t.r * 0.94),
				(k == 1 and i % 2 == 0)
			)
		end
	end

	-- fio dourado em espiral
	local beads = 90
	for k = 0, beads do
		local frac = k / beads
		local y = center.Y + trunkH + frac * foliageH * 0.95
		local idx = math.min(NT, math.floor(frac * NT) + 1)
		local rad = tiers[idx].r + 0.5
		local a = frac * 4.5 * math.pi * 2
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
local function buildWreath(parent, pos)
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
		ball(m, "Berry", pos + Vector3.new(math.cos(a) * 3.2, math.sin(a) * 3.2, -0.6), 0.7, RED)
	end
	-- laço embaixo
	ball(m, "Bow", pos + Vector3.new(-0.9, -3.3, -0.5), 1.6, RED)
	ball(m, "Bow", pos + Vector3.new(0.9, -3.3, -0.5), 1.6, RED)
	ball(m, "BowCenter", pos + Vector3.new(0, -3.3, -0.7), 1.1, GOLD, Enum.Material.Metal)
	-- luzinhas
	for i = 1, 5 do
		local a = (i / 5) * math.pi * 2
		addLight(m, pos + Vector3.new(math.cos(a) * 3.2, math.sin(a) * 3.2, -1.0), false)
	end
	m.Parent = parent
end

local function buildWreaths(parent)
	local y = H.FloorY + 14
	local x = H.CenterX - H.HalfX + 14
	while x <= H.CenterX + H.HalfX - 14 do
		for _, z in ipairs({ H.CenterZ - H.HalfZ + 1.8, H.CenterZ + H.HalfZ - 1.8 }) do
			local pos = Vector3.new(x, y, z)
			if countBlockers(CFrame.new(pos), Vector3.new(7.5, 8.5, 2.6)) == 0 then
				buildWreath(parent, pos)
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

local function buildSnowmen(parent)
	local anchor = Vector2.new(spawnPos.X, spawnPos.Z)
	for i = 1, 2 do
		local spot, n = findSpot(6, 6, 11, anchor)
		if spot and n == 0 then
			snowman(parent, spot, rng:NextNumber(-0.6, 0.6) + (i == 1 and math.pi / 2 or -math.pi / 2))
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
		if countBlockers(CFrame.new(pos), Vector3.new(24, 5, 2.4)) == 0 then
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
local report = {}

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
	buildSnowmen(sub("Snowmen"))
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
