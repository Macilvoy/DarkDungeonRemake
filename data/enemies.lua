local M={}
M.families={
 crypt={"crypt_guardian","restless_dead"},
 caverns={"cave_crawler","cave_bat"},
 sewers={"sewer_abomination","plague_rat"},
 woods={"woodland_horror","thorn_beast"}
}
M.definitions={
 crypt_guardian={armor=2,pattern={"strike","crush"}},
 restless_dead={armor=1,pattern={"strike","terror"}},
 cave_crawler={pattern={"strike","venom"}},
 cave_bat={dodge=.18,pattern={"strike","drain"}},
 sewer_abomination={pattern={"strike","venom"}},
 plague_rat={dodge=.12,pattern={"venom","strike"}},
 woodland_horror={pattern={"terror","strike"}},
 thorn_beast={armor=1,pattern={"strike","crush"}},
 boss_crypt={armor=3,pattern={"strike","crush","terror"}},
 boss_caverns={pattern={"venom","strike","crush"}},
 boss_sewers={armor=1,pattern={"venom","drain","crush"}},
 boss_woods={armor=2,pattern={"terror","crush","strike"}}
}
function M.definition(id) return M.definitions[id] or M.definitions.crypt_guardian end
function M.intent(enemy)
 local p=M.definition(enemy.id).pattern
 return p[((enemy.turn or 0)%#p)+1]
end
return M
