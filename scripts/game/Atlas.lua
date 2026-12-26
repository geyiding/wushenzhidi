-- Coordinates in metres. Routes, cover, landing and pickup sites are authored per location.
local A={
 {name='金沙遗迹',icon='sun',loot='太阳神像',boss='铸日巨像',mode='keys',
  brief='寻齐三把秘钥，唤醒铸日巨像',hint='靠近金色秘钥，冲刺躲开轰炸',story='神像底座刻着一张反向星图，第一站是冰原。'},
 {name='风蚀列车',icon='dial',loot='黄铜罗盘',mode='convoy',
  brief='追击押运机，夺取移动货仓',hint='押运机沿铁轨往返，跟紧它',story='罗盘总指向西方。那里埋着第一批失踪者的船。'},
 {name='霜裂冰原',icon='void',loot='虚空棱镜',boss='极夜守望者',mode='cold',
  brief='在两座热井内蓄能，击破守卫',hint='穿越蓝色寒雾会积寒，出雾回暖',story='冰层里封着求救声。信号来自一片会说话的森林。'},
 {name='极夜驿站',icon='radio',loot='求救频匣',mode='escort',
  brief='护送勘探车抵达北方信标',hint='留在蓝圈内，勘探车才会行驶',story='频匣中最后一声呼叫，竟是七十年前的逐光号。'},
 {name='菌光深林',icon='seed',loot='回声种子',mode='trail',
  brief='自由寻访五片菌林，收集发光孢子',hint='点雷达查看地图，紫光引向密藏',story='种子记得铸神之火。原来神像都来自同一座钢厂。'},
 {name='蜂巢盆地',icon='ambercore',loot='蜂后琥珀',mode='hive',
  brief='摧毁三处会孵化守卫的巢柱',hint='接近巢柱自动射击，摧毁后停止孵化',story='琥珀裹着一张旧船员证，背面画着断环。'},
 {name='熔芯钢厂',icon='forge',loot='熔星锤',mode='vent',boss='熔炉督军',
  brief='靠近双阀施放脉冲，击败督军',hint='进入金圈按脉冲泄压，避开熔池',story='工厂订单的签名是「神」。发信地在断环正中。'},
 {name='倒计时深井',icon='ember',loot='余烬核心',mode='rush',
  brief='夺取核心，限时穿越熔井撤离',hint='取芯后限时 72 秒，无法传送',story='核心仍跳动着。熔井曾是给救生舱供能的心脏。'},
 {name='归航中枢',icon='star',loot='引航星印',mode='final',boss='伪神 · 永恒航标',
  brief='摧毁伪神，半血时拆除屏障机',hint='屏障开启时先攻击两侧的信号机',story='「神」只是拒绝关机的航标。天边出现了归来的船灯。'},
 {name='漂流电台',icon='ticket',loot='末班船票',mode='link',
  brief='连接中央电台，清空两侧干扰',hint='守住金圈上传，圈内有敌人会中断',story='失踪名单里最后一个名字消失了。全员到齐。'}
}
local routes=require('game.Routes')
require('game.Forest').describe(A[5])
A.logs={
 {'考古队的笔记','石像的影子每天都会偏西一格。','把影子最短的五天连起来，','正好是运送救生舱的旧航线。'},
 {'列车货单','装货十二箱，卸货十一箱。','少的那箱自己爬下了列车。','它在沙地上留下两行小脚印。'},
 {'热井值班表','工程师每天轮班给冰下的船供暖。','最后一页只画了一盏灯，','旁边写着，别把它关掉。'},
 {'勘探车的黑匣子','巡逻七十年，未收到一次召回。','今日发现另一名穿白衣的猎人。','任务更新，带他去看那盏灯。'},
 {'植物学家手记','不要在孢子旁边说秘密。','清晨我穿过树林时，整座山谷','都在用母亲的声音喊我的名字。'},
 {'蜂后样本记录','船员证上的人早已离开。','蜜蜂仍替他守着这间小屋，','每年春天把花粉堆满他的床。'},
 {'废弃的铸模','为节省金属，救援队熔了船锚。','订单上每一尊金色神像，','都是一艘决定不再停靠的船。'},
 {'最后的炉工','炉工把降温说明抄在手套里。','背面还有一行更小的字。','如果来不及，扔下核心，回家。'},
 {'航标运行日志','原始指令，风暴结束才可放行。','风暴在七十年前已停。','坏掉的传感器一直报告大风。'},
 {'候船室留言','我把最后一张票留在窗台。','如果你找到了它，就来营地吧。','那家商店还欠我们一顿晚饭。'}
}
A.worlds={'科沃斯','伊瑟尔','弥生','烬海','断环'}
A.items={'古航海镜','冰晶腕甲','幽兰孢瓶','锻星徽记','零号芯片'}
A.images={'sand','ice','grove','lava','orbit'}
for i,m in ipairs(A) do
 m.region=(i+1)//2;m.world=A.worlds[m.region];m.floor=i==1 and 'amber' or 'ground'..i
 if i~=5 then routes(m,i) end
 m.id=i;m.cache=m.secrets[1];m.art='objects/'..m.icon..'.png'
 m.maskKey=i==5 and 'forestMask' or 'survey'..i
 m.timeKey=i==5 and 'forestBest' or 'routeBest'..i
end
return A
