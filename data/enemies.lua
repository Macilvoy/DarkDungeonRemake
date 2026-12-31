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
local humanoid={"head","torso","left_arm","right_arm","left_leg","right_leg"}
local quadruped={"head","torso","front_left_leg","front_right_leg","rear_left_leg","rear_right_leg"}
local profiles={
 crypt_guardian={parts=humanoid,head_fatal=false,arm_power=.35,leg_dodge=.08},
 restless_dead={parts=humanoid,head_fatal=false,arm_power=.2,leg_dodge=.04},
 cave_crawler={parts=quadruped,head_fatal=true,leg_power=.12,leg_dodge=.09},
 cave_bat={parts={"head","torso","left_wing","right_wing","left_leg","right_leg"},head_fatal=true,wing_power=.2,wing_dodge=.22,leg_dodge=.02},
 sewer_abomination={parts=humanoid,head_fatal=true,arm_power=.18,leg_dodge=.05},
 plague_rat={parts=quadruped,head_fatal=true,leg_power=.08,leg_dodge=.12},
 woodland_horror={parts=humanoid,head_fatal=false,arm_power=.25,leg_dodge=.05},
 thorn_beast={parts=quadruped,head_fatal=true,leg_power=.15,leg_dodge=.08},
 boss_crypt={parts=humanoid,head_fatal=false,arm_power=.3,leg_dodge=.05},
 boss_caverns={parts={"head","torso","front_left_leg","front_right_leg","rear_left_leg","rear_right_leg","middle_left_leg","middle_right_leg"},head_fatal=true,leg_power=.07,leg_dodge=.06},
 boss_sewers={parts=humanoid,head_fatal=true,arm_power=.2,leg_dodge=.04},
 boss_woods={parts={"head","torso","left_branch","right_branch","left_root","right_root"},head_fatal=false,arm_power=.3,leg_dodge=.08,leg_power=.1}
}
function M.anatomy(id) return profiles[id] or profiles.crypt_guardian end
function M.definition(id) return M.definitions[id] or M.definitions.crypt_guardian end
function M.intent(enemy)
 local p=M.definition(enemy.id).pattern
 return p[((enemy.turn or 0)%#p)+1]
end
return M
