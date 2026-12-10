--!strict
-- EnemyConfig — VAZIO de propósito. Os mobs e bosses serão aprovados depois
-- (ver docs: "Ideias de mobs e bosses"). Formato esperado de cada entrada:
--
--   Lobo_Musgo = {
--       DisplayName = "Lobo-Musgo",
--       Region = "BosqueSussurros",
--       MaxHealth = 120,
--       Defense = 5,
--       Resistances = { Fogo = -0.5, Natureza = 0.5 }, -- negativo = fraqueza (+50% dano)
--       XPReward = 25,
--       Drops = {},
--   },

local EnemyConfig = {} :: { [string]: any }

return EnemyConfig
