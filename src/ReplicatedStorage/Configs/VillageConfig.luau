--!strict
-- VillageConfig — construções da vila modeladas no Blender (blender/vila_build.py → assets/Vila/*.fbx).
-- Cada construção importada é um Model com MeshParts "<Prefixo>__<Material>" (com textura) e peças
-- marcadoras "<Prefixo>__FX_<Efeito>" que o cliente (Controllers/VillageFX) troca por efeitos.

return {
	-- efeitos visuais (só no cliente)
	FX = {
		Fumaca = {
			Texture = "rbxasset://textures/particles/smoke_main.dds",
			Color = Color3.fromRGB(150, 146, 142),
			Rate = 3,
			Lifetime = NumberRange.new(5, 7),
			Speed = NumberRange.new(2, 3.2),
			Spread = 12,
			Wind = Vector3.new(1.4, 0.4, 0.6), -- aceleração (vento leve)
			SizeStart = 1.6,
			SizeEnd = 7,
			TransparencyStart = 0.35,
		},
		Luz = {
			Color = Color3.fromRGB(255, 190, 110),
			Range = 18,
			Brightness = 1.6,
			GlassColor = Color3.fromRGB(255, 196, 110), -- vidro do lampião (MeshPart "__Luz", Neon)
		},
		Fogo = { -- fogo da forja ("__FX_Fogo")
			Texture = "rbxasset://textures/particles/fire_main.dds",
			ColorStart = Color3.fromRGB(255, 200, 90),
			ColorEnd = Color3.fromRGB(230, 70, 20),
			Rate = 22,
			Lifetime = NumberRange.new(0.5, 0.9),
			Speed = NumberRange.new(1.5, 3),
			Spread = 25,
			SizeStart = 1.4,
			SizeEnd = 0.3,
			Brilho = 0.6, -- LightEmission
			LightColor = Color3.fromRGB(255, 140, 60),
			LightRange = 16,
			LightBrightness = 2.2,
			Flicker = 0.35, -- variação do brilho da luz (0–1)
			FlickerHz = 9,
		},
		Brasa = { -- carvão em brasa da forja (MeshPart "__Brasa", Neon)
			Color = Color3.fromRGB(255, 110, 40),
		},
		Runa = { -- runas da torre do mago ("__Runa" = Neon pulsando; "__FX_Runa" = luz azul pulsando)
			Color = Color3.fromRGB(120, 210, 255), -- no pico do pulso
			ColorDim = Color3.fromRGB(40, 110, 190), -- no vale do pulso
			PulseHz = 0.35, -- pulsos por segundo
			LightColor = Color3.fromRGB(110, 190, 255),
			LightRange = 9,
			LightBrightness = 0.7,
			LightMin = 0.35, -- fração do brilho no vale
		},
	},
}
