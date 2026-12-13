-- MeshLibrary (ponte) — as magias (Kit) pedem script.Parent.MeshLibrary; a biblioteca de verdade fica em
-- ReplicatedStorage.Shared.MeshLibrary (malhas do Blender: blender/build_arsenal.py). Sem as malhas
-- importadas, MeshLibrary.VFX devolve nil e cada efeito usa a versão feita com peças simples.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
return require(ReplicatedStorage.Shared.MeshLibrary)
