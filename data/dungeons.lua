local M={}
M.order={"crypt","caverns","sewers","woods"}
M.biomes={
 crypt={enemy="crypt_guardian",hazard="falling_stone",health=0,attack=0},
 caverns={enemy="cave_crawler",hazard="rockslide",health=3,attack=0},
 sewers={enemy="sewer_abomination",hazard="toxic_pool",health=5,attack=1},
 woods={enemy="woodland_horror",hazard="thorn_snare",health=1,attack=2}
}
return M
