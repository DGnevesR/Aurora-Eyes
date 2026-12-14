--!strict
-- Imagens da interface (renderizadas no Blender: blender/build_ui.py + build_map.py, enviadas por
-- blender/pack_ui.py → Aurora_UI.fbx → Import 3D). Para trocar uma: renderizar de novo, importar e
-- copiar o id novo aqui. Slice = SliceCenter (9-slice) de cada moldura, em pixels da imagem.

local function id(n: number): string
	return "rbxassetid://" .. tostring(n)
end

return {
	Images = {
		Aba = id(113894711866579),
		AbaAtiva = id(80443950398073),
		Barra = id(100018719673222),
		Bussola = id(103100738247704), -- aro fiel à referência (14/12/2026); antigo: 84330283353736
		Cartao = id(98507439430569),
		Faixa = id(70622163135275),
		FaixaPequena = id(99107739525279),
		Fechar = id(139964316869544),
		Icones = id(80350099095383),
		Livro = id(124432179176420),
		Mapa = id(75967473250467),
		Moldura = id(75726950653422),
		Pergaminho = id(102810133837030),
		Placa = id(87818050131096),
		Retrato = id(135539373934112),
		Runas = id(95823972621865),
		Slot = id(103534393944701),
		Tecla = id(84474720744950),
		TeclaAtiva = id(93220736434378),
	},
	Slice = {
		Moldura = Rect.new(84, 84, 428, 428),
		Pergaminho = Rect.new(110, 110, 402, 402),
		Cartao = Rect.new(26, 26, 486, 102),
		Aba = Rect.new(18, 18, 238, 46),
		AbaAtiva = Rect.new(18, 18, 238, 46),
		Tecla = Rect.new(16, 16, 48, 48),
		TeclaAtiva = Rect.new(16, 16, 48, 48),
		Barra = Rect.new(22, 20, 436, 44),
		Placa = Rect.new(22, 22, 170, 42),
	},
	-- Mapa.png cobre o terreno inteiro da Ilha Celeste (norte = topo da imagem, -Z do mundo).
	Map = {
		MinX = -1620,
		MaxX = 1644,
		MinZ = -1080,
		MaxZ = 1248,
		Pixels = Vector2.new(1024, 730),
		ZoomStuds = 360, -- largura do mundo mostrada no minimapa
	},
}
