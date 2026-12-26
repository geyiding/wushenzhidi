-- Append-only numeric IDs are persisted in the two profile slots.
local R={}
R.levels={
 {name='普通',hp=1,damage=1,bonus=0,elite=5,reward=1},
 {name='危险',hp=1.38,damage=1.17,bonus=1,elite=3,reward=1.5},
 {name='噩梦',hp=1.85,damage=1.38,bonus=2,elite=2,reward=2.2}
}
R.conditions={
 {name='磁暴',detail='自然回盾速度减半',regen=.5},
 {name='狂潮',detail='敌人移动速度提高 18%',speed=1.18},
 {name='封锁',detail='初始警戒提高一级',heat=1}
}
R.contracts={
 {name='深区搜查',stat='opened',goal=3,pay=160,metal=2,detail='开启 3 处密藏'},
 {name='精英猎手',stat='eliteKills',goal=2,pay=210,metal=3,detail='击杀 2 个精英'},
 {name='应急响应',stat='resolved',goal=1,pay=180,metal=3,detail='完成 1 个现场事件'},
 {name='节约急救',stat='kills',goal=15,pay=210,metal=2,detail='击杀 15 敌且不用急救包',noMed=true},
 {name='满载而归',stat='value',goal=350,pay=190,metal=3,detail='带回估价 350 的秘宝'},
 {name='极限撤离',stat='heat',goal=5,pay=350,metal=5,detail='警戒升至 5 级后撤离'}
}
R.events={
 {id='pod',name='武装空投',color=0xffb148,detail='击破守卫，领取武器',wave={'gunner','shell'},loot='weapon'},
 {id='relay',name='救援信标',color=0x65e5ff,detail='在圈内累计守住 8 秒',wave={'drone','gunner','drone'},hold=8,loot='relic'},
 {id='hunt',name='巨兽踪迹',color=0xff8262,detail='猎杀异变首领，夺取双奖',wave={'brute'},wild=true,loot='both'},
 {id='dealer',name='流浪商人',color=0xffcb72,detail='用两件普通或精良秘宝换武器',trade=true},
 {id='hive',name='虫巢喷发',color=0xc9f26a,detail='清除两波虫群',brood=10,loot='relic'}
}
R.elites={
 {name='迅捷',speed=1.42,color=0xffbb64},
 {name='再生',heal=.033,color=0x64f5b7},
 {name='冰爆',frost=true,color=0x8fdfff},
 {name='铁壁',resist=.34,color=0xe1a6ff}
}
R.wildNames={'赤沙岩王','裂冰兽王','孢林母兽','余烬巨兽','星环守卫'}
R.heatStep=3
R.maxHeat=5
R.baseSlots=16
R.clueGoal=12
R.upgrades={
 {key='cargoLv',name='扩容',price={480,920,1450},metal=4},
 {key='locker',name='保险舱',price={1250},metal=8}
}
function R.offers(s,selected)
 local list={}
 for j=1,#R.contracts do
  local n=1+(j-1+s.jobsDone)%#R.contracts
  list[#list+1]=n
 end
 if R.contracts[selected] then
  for i,n in ipairs(list) do if n==selected then list[1],list[i]=list[i],list[1];break end end
 end
 return list
end
function R.capacity(s) return R.baseSlots+4*s.cargoLv end
function R.unlocked(s,id)
 local m=require('game.Atlas')[id]
 if s[m.icon]==0 then return 1 end
 return math.min(#R.levels,math.max(2,1+s['rank'..id]))
end
function R.progress(g)
 local q=R.contracts[g.contract]
 if not q then return 0,false end
 local n=math.min(g[q.stat] or 0,q.goal)
 return n,n>=q.goal and not(q.noMed and g.usedMed)
end
function R.clues(g)
 return g.resolved+(g.resolved>0 and g.rank-1 or 0)
end
function R.purchase(s,i)
 local u=R.upgrades[i];if not u then return false end
 local cost=u.price[s[u.key]+1]
 if not cost or s.coins<cost or s.metal<u.metal then return false end
 s.coins=s.coins-cost;s.metal=s.metal-u.metal;s[u.key]=s[u.key]+1
 return true
end
return R
