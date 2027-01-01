-- CI-only deterministic profile. The normal game never requires this module.
-- Injected into a temporary checkout by visual-smoke.yml.
local M={}
function M.create()
    local p=require("services.profile_service").create()
    local gen=require("systems.character_generator")
    local rng=require("systems.random").new(12345)
    local hero=gen.generate(rng,"visual_hero","knight","initial")
    hero.name="Visual Test";hero.negative_quirks={};hero.injuries={};hero.afflictions={}
    hero.survival.hunger=25
    p.initial_selection_completed=true
    p.company.roster={hero};p.company.selected_character_id=hero.id
    p.company.economy_initialized=true;p.company.gold=100;p.company.rank_index=1
    p.company.inventory={ration=3,torch=3,bandage=2,healing_salve=2}
    p.company.dungeon_offers={{id=1,biome="crypt",rank=1,objective="find_exit"}}
    p.rng_state=rng.get_state()
    assert(require("services.expedition_service").start(p,hero.id,1,{ration=2,torch=2,bandage=1,healing_salve=1}))
    p.expedition.layout={rank=1,nodes={a={next="b"},b={kind="empty",next="c"},c={kind="combat",enemy_id="crypt_guardian",extra_enemy_id="restless_dead",next="d"},d={kind="junction",left="e",right="f"},e={kind="chest"},f={kind="exit"}}}
    p.expedition.node="a";p.expedition.torch=100
    assert(require("services.save_service").save(p))
    return p
end
return M
