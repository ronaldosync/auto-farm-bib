-- LocalScript: coloque em ReplicatedFirst (não em StarterPlayerScripts)
-- Isso faz ele rodar bem cedo, antes do ícone de carregamento padrão do Roblox aparecer
--
-- A tela é "auto-reparável": se ela for removida de PlayerGui por qualquer motivo
-- (outro script, troca de personagem, etc.) ela é reconstruída sozinha, e só some
-- de vez quando _G.TelaCarregamento.Fechar() é chamado ou o player sai do jogo.
--
-- A AutoTroca roda em paralelo, usando firesignal para interagir com o Celular
-- diretamente — não depende de input do jogador, então a tela em cima não interfere.

local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")

ReplicatedFirst:RemoveDefaultLoadingScreen()

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ============================================================
-- TELA DE CARREGAMENTO
-- ============================================================

local progressoAtual = 0
local barraCompleta = false
local fechadaDeProposito = false

local gui, barraPreenchimento, porcentagem, brilho, logo

local function construirTela()
	local antiga = playerGui:FindFirstChild("TelaCarregamento")
	if antiga then
		antiga:Destroy()
	end

	local novoGui = Instance.new("ScreenGui")
	novoGui.Name = "TelaCarregamento"
	novoGui.IgnoreGuiInset = true
	novoGui.ResetOnSpawn = false
	novoGui.DisplayOrder = 2147483647
	novoGui.ScreenInsets = Enum.ScreenInsets.None
	novoGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local fundo = Instance.new("Frame")
	fundo.Size = UDim2.fromScale(1, 1)
	fundo.BackgroundColor3 = Color3.new(0, 0, 0)
	fundo.BorderSizePixel = 0
	fundo.Active = true
	fundo.Parent = novoGui

	local novaLogo = Instance.new("Frame")
	novaLogo.AnchorPoint = Vector2.new(0.5, 0.5)
	novaLogo.Position = UDim2.fromScale(0.5, 0.43)
	novaLogo.Size = UDim2.fromScale(0.28, 0.28)
	novaLogo.SizeConstraint = Enum.SizeConstraint.RelativeYY
	novaLogo.BackgroundTransparency = 1
	novaLogo.Parent = fundo

	local BASE = 440
	local ESPESSURA = 52

	local pontos = {
		{106, 178}, {39, 112}, {113, 38}, {220, 144}, {402, 328}, {332, 403},
		{220, 298}, {113, 403}, {39, 328}, {220, 144}, {332, 38}, {402, 112},
		{336, 178},
	}

	for i = 1, #pontos - 1 do
		local a = Vector2.new(pontos[i][1], pontos[i][2])
		local b = Vector2.new(pontos[i + 1][1], pontos[i + 1][2])
		local direcao = (b - a).Unit
		if i > 1 then
			a -= direcao * (ESPESSURA / 2)
		end
		if i < #pontos - 1 then
			b += direcao * (ESPESSURA / 2)
		end
		local meio = (a + b) / 2
		local linha = Instance.new("Frame")
		linha.AnchorPoint = Vector2.new(0.5, 0.5)
		linha.Position = UDim2.fromScale(meio.X / BASE, meio.Y / BASE)
		linha.Size = UDim2.fromScale((b - a).Magnitude / BASE, ESPESSURA / BASE)
		linha.Rotation = math.deg(math.atan2(direcao.Y, direcao.X))
		linha.BackgroundColor3 = Color3.new(1, 1, 1)
		linha.BorderSizePixel = 0
		linha.Parent = novaLogo
	end

	local texto = Instance.new("TextLabel")
	texto.AnchorPoint = Vector2.new(0.5, 0)
	texto.Position = UDim2.fromScale(0.5, 0.62)
	texto.Size = UDim2.fromScale(0.9, 0.06)
	texto.BackgroundTransparency = 1
	texto.Font = Enum.Font.GothamBold
	texto.Text = "Auto Farm - Ilha Bela Roleplay"
	texto.TextColor3 = Color3.new(1, 1, 1)
	texto.TextScaled = true
	texto.Parent = fundo

	local limite = Instance.new("UITextSizeConstraint")
	limite.MaxTextSize = 36
	limite.Parent = texto

	local barraFundo = Instance.new("Frame")
	barraFundo.ClipsDescendants = true
	barraFundo.AnchorPoint = Vector2.new(0.5, 0)
	barraFundo.Position = UDim2.fromScale(0.5, 0.7)
	barraFundo.Size = UDim2.fromScale(0.5, 0.016)
	barraFundo.BackgroundColor3 = Color3.fromRGB(22, 22, 22)
	barraFundo.BorderSizePixel = 0
	barraFundo.Parent = fundo

	local cantoFundo = Instance.new("UICorner")
	cantoFundo.CornerRadius = UDim.new(1, 0)
	cantoFundo.Parent = barraFundo

	local borda = Instance.new("UIStroke")
	borda.Color = Color3.new(1, 1, 1)
	borda.Transparency = 0.85
	borda.Thickness = 1
	borda.Parent = barraFundo

	local novoPreenchimento = Instance.new("Frame")
	novoPreenchimento.Name = "Preenchimento"
	novoPreenchimento.Size = UDim2.fromScale(progressoAtual, 1)
	novoPreenchimento.BackgroundColor3 = Color3.new(1, 1, 1)
	novoPreenchimento.BorderSizePixel = 0
	novoPreenchimento.Parent = barraFundo

	local cantoPreenchimento = Instance.new("UICorner")
	cantoPreenchimento.CornerRadius = UDim.new(1, 0)
	cantoPreenchimento.Parent = novoPreenchimento

	local degradePreenchimento = Instance.new("UIGradient")
	degradePreenchimento.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(190, 190, 190)),
		ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1)),
	})
	degradePreenchimento.Parent = novoPreenchimento

	local novaPorcentagem = Instance.new("TextLabel")
	novaPorcentagem.AnchorPoint = Vector2.new(0.5, 0)
	novaPorcentagem.Position = UDim2.fromScale(0.5, 0.725)
	novaPorcentagem.Size = UDim2.fromScale(0.75, 0.05)
	novaPorcentagem.BackgroundTransparency = 1
	novaPorcentagem.Font = Enum.Font.GothamMedium
	novaPorcentagem.Text = barraCompleta
		and "Aguardando autorização de um administrador para prosseguir"
		or string.format("Carregando... %d%%", math.floor(progressoAtual * 100 + 0.5))
	novaPorcentagem.TextColor3 = Color3.fromRGB(190, 190, 190)
	novaPorcentagem.TextTransparency = 0.1
	novaPorcentagem.TextXAlignment = Enum.TextXAlignment.Center
	novaPorcentagem.TextYAlignment = Enum.TextYAlignment.Top
	novaPorcentagem.TextWrapped = true
	novaPorcentagem.TextScaled = true
	novaPorcentagem.Parent = fundo

	local limitePorcentagem = Instance.new("UITextSizeConstraint")
	limitePorcentagem.MaxTextSize = 16
	limitePorcentagem.Parent = novaPorcentagem

	local novoBrilho = Instance.new("Frame")
	novoBrilho.AnchorPoint = Vector2.new(0.5, 0.5)
	novoBrilho.Position = UDim2.fromScale(-0.3, 0.5)
	novoBrilho.Size = UDim2.fromScale(0.25, 2)
	novoBrilho.BackgroundColor3 = Color3.new(1, 1, 1)
	novoBrilho.BorderSizePixel = 0
	novoBrilho.ZIndex = 2
	novoBrilho.Parent = barraFundo

	local degradeBrilho = Instance.new("UIGradient")
	degradeBrilho.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	degradeBrilho.Parent = novoBrilho

	novoGui.Parent = playerGui

	return novoGui, novoPreenchimento, novaPorcentagem, novoBrilho, novaLogo
end

gui, barraPreenchimento, porcentagem, brilho, logo = construirTela()

-- Silencia todo o som do resto do jogo enquanto a tela estiver visível
local volumesOriginais = {}
local conexaoNovoSom

local function silenciarJogo()
	for _, obj in ipairs(game:GetDescendants()) do
		if obj:IsA("Sound") and volumesOriginais[obj] == nil then
			volumesOriginais[obj] = obj.Volume
			obj.Volume = 0
		end
	end
	conexaoNovoSom = game.DescendantAdded:Connect(function(obj)
		if obj:IsA("Sound") then
			task.defer(function()
				if obj.Parent and volumesOriginais[obj] == nil then
					volumesOriginais[obj] = obj.Volume
					obj.Volume = 0
				end
			end)
		end
	end)
end

local function restaurarSomDoJogo()
	if conexaoNovoSom then
		conexaoNovoSom:Disconnect()
		conexaoNovoSom = nil
	end
	for obj, volume in pairs(volumesOriginais) do
		if obj and obj.Parent then
			obj.Volume = volume
		end
	end
	volumesOriginais = {}
end

silenciarJogo()

-- Esconde chat, inventário, placar, vida e outros elementos do Roblox
task.spawn(function()
	repeat
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
		end)
		task.wait(0.5)
	until ok
end)

local function definirProgresso(valor)
	progressoAtual = math.clamp(valor, 0, 1)
	TweenService:Create(
		barraPreenchimento,
		TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = UDim2.fromScale(progressoAtual, 1) }
	):Play()
	if not barraCompleta then
		porcentagem.Text = string.format("Carregando... %d%%", math.floor(progressoAtual * 100 + 0.5))
	end
	if progressoAtual >= 1 then
		barraCompleta = true
	end
end

local function fechar()
	fechadaDeProposito = true
	restaurarSomDoJogo()
	if gui then
		gui:Destroy()
	end
end

_G.TelaCarregamento = {
	DefinirProgresso = definirProgresso,
	Fechar = fechar,
}

-- Vigia: reconstrói a tela se for removida
task.spawn(function()
	while player.Parent do
		task.wait(1)
		if not fechadaDeProposito and (not gui or not gui.Parent) then
			gui, barraPreenchimento, porcentagem, brilho, logo = construirTela()
		end
	end
end)

-- Reticências animadas
task.spawn(function()
	while player.Parent and not fechadaDeProposito do
		if barraCompleta and porcentagem and porcentagem.Parent then
			local base = "Aguardando autorização de um administrador para prosseguir"
			local pontos = 0
			while player.Parent and not fechadaDeProposito and barraCompleta and porcentagem.Parent do
				porcentagem.Text = base .. string.rep(".", pontos)
				pontos = (pontos + 1) % 4
				task.wait(0.5)
			end
		end
		task.wait(0.2)
	end
end)

-- Giro da logo
task.spawn(function()
	while player.Parent and not fechadaDeProposito do
		if logo and logo.Parent then
			local giro = TweenService:Create(
				logo,
				TweenInfo.new(0.8, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut),
				{ Rotation = logo.Rotation + 360 }
			)
			giro:Play()
			giro.Completed:Wait()
			task.wait(1.2)
		else
			task.wait(0.2)
		end
	end
end)

-- Brilho da barra
task.spawn(function()
	while player.Parent and not fechadaDeProposito do
		if barraCompleta and brilho and brilho.Parent then
			task.wait(math.random(15, 35) / 10)
			brilho.Position = UDim2.fromScale(-0.3, 0.5)
			TweenService:Create(
				brilho,
				TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
				{ Position = UDim2.fromScale(1.3, 0.5) }
			):Play()
		else
			task.wait(0.2)
		end
	end
end)

-- Exemplo: avança sozinha até 100% em 3s (apague se for controlar manualmente)
task.spawn(function()
	local inicio = os.clock()
	local duracao = 3
	while os.clock() - inicio < duracao do
		definirProgresso((os.clock() - inicio) / duracao)
		task.wait(0.03)
	end
	definirProgresso(1)
end)

-- ============================================================
-- AUTO TROCA (roda em paralelo, independente da tela)
-- ============================================================

local ID_PERMITIDO = 7740012966

local env = getgenv()
env.AutoTrocaVez = (env.AutoTrocaVez or 0) + 1
local minhaVez = env.AutoTrocaVez
local function ativo() return env.AutoTrocaVez == minhaVez end

local function visivel(obj)
	while obj and obj ~= playerGui do
		if obj:IsA("GuiObject") and not obj.Visible then return false end
		if obj:IsA("ScreenGui") and not obj.Enabled then return false end
		obj = obj.Parent
	end
	return obj == playerGui
end

local function achar(caminho)
	local obj = playerGui:FindFirstChild("Celular")
	for nome in string.gmatch(caminho, "[^%.]+") do
		obj = obj and obj:FindFirstChild(nome)
	end
	return obj
end

local function clicar(obj, todos)
	if not obj then return false end
	if not obj:IsA("GuiButton") then
		obj = obj:FindFirstChildWhichIsA("GuiButton", true)
		if not obj then return false end
	end
	local clicou = false
	for _, nome in ipairs({"Activated", "MouseButton1Click", "MouseButton1Down", "MouseButton1Up"}) do
		local sinal = obj[nome]
		if #getconnections(sinal) > 0 then
			firesignal(sinal)
			if not todos then return true end
			clicou = true
		end
	end
	if clicou then return true end
	warn("[AutoTroca] botão sem conexão:", obj:GetFullName())
	return false
end

local function conviteDaConta()
	local alvo = Players:GetPlayerByUserId(ID_PERMITIDO)
	local convite = achar("ConviteTroca")
	if not alvo or not convite then return false end

	local usuario, exibicao = alvo.Name:lower(), alvo.DisplayName:lower()
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= alvo then
			if p.DisplayName:lower() == usuario then return false end
			if p.DisplayName:lower() == exibicao then exibicao = nil end
		end
	end

	for _, d in ipairs(convite:GetDescendants()) do
		if d:IsA("TextLabel") then
			local texto = d.ContentText:lower()
			for palavra in texto:gmatch("[%w_]+") do
				if palavra == usuario then return true end
			end
			if exibicao and (" " .. texto .. " "):find("%f[^%s%z]" .. exibicao:gsub("%p", "%%%0") .. "%f[%s%z%p]") then
				return true
			end
		end
	end
	return false
end

local function adicionarDinheiro(bens, abas)
	if not clicar(abas:FindFirstChild("Dinheiro"), true) then return false end
	task.wait(1)

	local saldo, caixa, tudo = 0, nil, nil
	for _, d in ipairs(bens:GetDescendants()) do
		if d:IsA("GuiObject") and not d:IsDescendantOf(abas) and visivel(d) then
			local texto = ""
			if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
				texto = d.ContentText:lower()
			end
			local valor = texto:match("r%$%s*([%d%.,]+)")
			if valor then
				valor = valor:gsub(",%d%d$", ""):gsub("%D", "")
				saldo = math.max(saldo, tonumber(valor) or 0)
			end
			if d:IsA("TextBox") then caixa = d end
			if d:IsA("GuiButton") then
				local rotulo = d.Name:lower() .. " " .. texto
				if rotulo:find("tudo") or rotulo:find("max") then tudo = d end
			end
		end
	end

	if tudo then
		clicar(tudo)
	elseif caixa and saldo > 0 then
		caixa.Text = string.format("%.0f", saldo)
	else
		return false
	end
	task.wait(0.3)

	if not clicar(achar("Troca.Bens.Dinheiro.Definir")) then
		warn("[AutoTroca] não consegui clicar em Definir")
		return false
	end
	task.wait(0.5)
	return true
end

local function adicionarTudo()
	local bens = achar("Troca.Bens")
	local abas = bens and bens:FindFirstChild("Abas")
	if not abas then return false end

	for _, nomeAba in ipairs({"Itens", "Casas", "Carros", "Fac"}) do
		if not ativo() then return false end
		clicar(abas:FindFirstChild(nomeAba), true)
		task.wait(1)

		local lista = {}
		for _, d in ipairs(bens:GetDescendants()) do
			if d:IsA("GuiButton") and not d:IsDescendantOf(abas)
				and d:FindFirstAncestorWhichIsA("ScrollingFrame") and visivel(d) then
				table.insert(lista, d)
			end
		end

		for _, item in ipairs(lista) do
			if not ativo() then return false end
			if item.Parent then
				clicar(item)
				task.wait(0.05)
			end
		end
	end

	if not adicionarDinheiro(bens, abas) then
		warn("[AutoTroca] não consegui adicionar o dinheiro; seguindo sem ele")
	end
	return true
end

-- Loop principal da AutoTroca — roda em paralelo com a tela de carregamento
task.spawn(function()
	local celular = playerGui:WaitForChild("Celular", 60)
	if not celular then
		warn("[AutoTroca] Celular não encontrado")
		return
	end

	while ativo() and player.Parent do
		local aceitar = achar("ConviteTroca.Aceitar")
		if aceitar and visivel(aceitar) and not conviteDaConta() then
			clicar(achar("ConviteTroca.Recusar"))
			task.wait(1)
		elseif aceitar and visivel(aceitar) then
			clicar(aceitar)
			local final
			local limite = os.clock() + 3
			repeat
				task.wait(0.05)
				final = achar("Troca.Rodape.Aceitar")
			until (final and visivel(final)) or os.clock() > limite
			if final and visivel(final) and adicionarTudo() then
				clicar(final)
				task.wait(2)
			end
		end
		task.wait(0.1)
	end
end)   
